# DeskWidgets

38 widgets for the macOS desktop and Notification Center, with 13 themes, plus an app that previews them live and holds their content. SwiftUI and WidgetKit, macOS 15 or later.

## Use

1. Open DeskWidgets. Pick a city under *Weather & units*. Allow Calendar, Reminders and notifications under *Calendar & reminders* if you want them.
2. Right-click the desktop, choose *Edit Widgets*, pick DeskWidgets, and drag widgets out.
3. Right-click a placed widget and choose *Edit* to set its theme, city, dial, timer length and so on.

| Group | Widgets |
|---|---|
| Time | Digital Clock, Analog Clock, World Clock, Word Clock, Dashboard |
| Calendar | Date, Month, Week, Up Next, Reminders |
| Weather & Sky | Weather, Hourly, Daily, Conditions, Air Quality, Wind, Sunrise & Sunset, Moon |
| Focus | Timer, Stopwatch, Pomodoro, Countdown, Time Progress |
| System | Battery, System Load, Storage, This Mac |
| Personal | To-Do, Note, Habits, Water, Counter, Quote, Word of the Day, Photo, Launcher, Dice & Coin, Exchange Rates |

Themes: System, Midnight, Paper, Aurora, Terminal, Sunset, Forest, Blueprint, Bauhaus, Sakura, Graphite, Synthwave, and one you colour yourself.

## Build

    brew install xcodegen        # only if you change project.yml
    xcodegen generate
    Scripts/install.sh           # Local build
    DW_TEAM=YOURTEAMID Scripts/install.sh Release   # team-signed build

Tests: `xcodebuild -project DeskWidgets.xcodeproj -scheme DeskWidgets -configuration Local test`. To also draw every widget to PNG, prefix it with `TEST_RUNNER_DW_RENDER_DIR=/some/folder`.

## Signing

The app and the widget extension are separate sandboxed processes and need one folder they can both open.

| | Local | Debug, Release |
|---|---|---|
| Signature | ad hoc, no certificate | Apple Development, your team in `DW_TEAM` |
| Shared folder | `~/Library/Application Support/DeskWidgets`, through a sandbox exception | App Group container `<team>.deskwidgets` |
| Catch | macOS may ask for permissions again after each rebuild | needs a valid certificate |

macOS refuses App Groups to apps without a team, which is why Local uses a plain folder. The two builds do not share data. A free Apple account is enough for Release, and there is no provisioning profile that could expire. If Xcode says the certificate is revoked, make a new one in *Xcode > Settings > Accounts > Manage Certificates*.

## Limits set by macOS

- Widgets get a limited number of refreshes a day. CPU, memory and battery are snapshots, at best about every 15 minutes, and show the time they were taken. Click that time to refresh.
- No second hand and no animation. The digital clock can show running seconds.
- No typing in widgets. Buttons and ticking work.
- Desktop widgets lose their colours while another window is active, unless you change that in *System Settings > Desktop & Dock*.
- The Launcher passes through DeskWidgets, because a widget may only open its own app.

## Data

Weather, air quality and city search: [Open-Meteo](https://open-meteo.com/) (CC BY 4.0, free for non-commercial use). Exchange rates: European Central Bank through [frankfurter.dev](https://frankfurter.dev/). Neither needs a key. They receive the coordinates of your chosen city and your currency codes. Sun times and moon phases are computed on the Mac. When offline, widgets show the last saved data with its time. Data that is too old (weather after 36 hours, air quality after 12, rates after 7 days) is not shown.

## License

Free and open source under the [MIT License](LICENSE). The data services above have their own terms: the free Open-Meteo API is for non-commercial use only.
