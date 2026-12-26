import Foundation
import IOKit.ps

struct BatteryInfo: Codable, Equatable {
    var percent: Int
    var charging: Bool
    var pluggedIn: Bool
    var minutesLeft: Int?   // to empty on battery, to full when charging

    /// nil when the Mac has no internal battery.
    static func read() -> BatteryInfo? {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        for source in list {
            guard let d = IOPSGetPowerSourceDescription(blob, source)?.takeUnretainedValue() as? [String: Any],
                  d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let now = d[kIOPSCurrentCapacityKey] as? Int, let max = d[kIOPSMaxCapacityKey] as? Int, max > 0 else { continue }
            let charging = d[kIOPSIsChargingKey] as? Bool ?? false
            let plugged = d[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue
            let mins = d[charging ? kIOPSTimeToFullChargeKey : kIOPSTimeToEmptyKey] as? Int
            return BatteryInfo(percent: now * 100 / max, charging: charging, pluggedIn: plugged,
                               minutesLeft: (charging || !plugged) ? mins.flatMap { $0 > 0 ? $0 : nil } : nil)
        }
        return nil
    }
}

struct StorageInfo: Codable, Equatable {
    var name: String
    var total: Int64
    var available: Int64
    var used: Int64 { max(0, total - available) }
    var fraction: Double { total > 0 ? Double(used) / Double(total) : 0 }

    static func read() -> StorageInfo? {
        let keys: Set<URLResourceKey> = [.volumeNameKey, .volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey]
        guard let v = try? URL(filePath: "/").resourceValues(forKeys: keys), let total = v.volumeTotalCapacity else { return nil }
        let important = v.volumeAvailableCapacityForImportantUsage ?? 0
        return StorageInfo(name: v.volumeName ?? "Startup disk", total: Int64(total),
                           available: important > 0 ? important : Int64(v.volumeAvailableCapacity ?? 0))
    }
}

struct SystemSnapshot: Codable, Equatable {
    var cpu: Double?          // 0…1 averaged over the sample
    var memoryUsed: UInt64
    var memoryTotal: UInt64
    var bootTime: Date?
    var thermal: Int
    var cores: Int
    var chip: String
    var model: String
    var osVersion: String
    var lowPower: Bool

    var memoryFraction: Double { memoryTotal > 0 ? Double(memoryUsed) / Double(memoryTotal) : 0 }
    var thermalText: String { ["Nominal", "Fair", "Serious", "Critical"][safe: thermal] ?? "Unknown" }

    private static func ticks() -> (busy: Double, total: Double)? {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.stride / MemoryLayout<integer_t>.stride)
        let r = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard r == KERN_SUCCESS else { return nil }
        let t = info.cpu_ticks
        let busy = Double(t.0) + Double(t.1) + Double(t.3)
        return (busy, busy + Double(t.2))
    }

    /// Same definition as Activity Monitor's "Memory Used": app + wired + compressed.
    private static func usedMemory() -> UInt64 {
        var vm = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.stride / MemoryLayout<integer_t>.stride)
        let r = withUnsafeMutablePointer(to: &vm) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard r == KERN_SUCCESS else { return 0 }
        let app = UInt64(vm.internal_page_count) - min(UInt64(vm.internal_page_count), UInt64(vm.purgeable_count))
        return (app + UInt64(vm.wire_count) + UInt64(vm.compressor_page_count)) * UInt64(vm_kernel_page_size)
    }

    private static func sysctlString(_ name: String) -> String {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return "" }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return "" }
        return String(cString: buffer)
    }

    static func read(sample: Duration = .milliseconds(700)) async -> SystemSnapshot {
        let a = ticks()
        try? await Task.sleep(for: sample)
        let b = ticks()
        var cpu: Double?
        if let a, let b, b.total > a.total { cpu = (b.busy - a.busy) / (b.total - a.total) }
        var boot = timeval(); var size = MemoryLayout<timeval>.size
        let hasBoot = sysctlbyname("kern.boottime", &boot, &size, nil, 0) == 0
        let p = ProcessInfo.processInfo, v = p.operatingSystemVersion
        return SystemSnapshot(cpu: cpu, memoryUsed: usedMemory(), memoryTotal: p.physicalMemory,
                              bootTime: hasBoot ? Date(timeIntervalSince1970: Double(boot.tv_sec)) : nil,
                              thermal: p.thermalState.rawValue, cores: p.processorCount,
                              chip: sysctlString("machdep.cpu.brand_string"), model: sysctlString("hw.model"),
                              osVersion: "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)", lowPower: p.isLowPowerModeEnabled)
    }
}
