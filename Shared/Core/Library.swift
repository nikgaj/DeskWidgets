import Foundation

struct Quote { var text: String; var author: String; var source: String }
struct Word { var word: String; var kind: String; var meaning: String }

/// Built-in texts. Quotations are short lines from classic works, credited to the work they come from.
enum Library {
    static let quotes: [Quote] = [
        .init(text: "It is not that we have a short time to live, but that we waste a lot of it.", author: "Seneca", source: "On the Shortness of Life"),
        .init(text: "We suffer more often in imagination than in reality.", author: "Seneca", source: "Letters, 13"),
        .init(text: "The impediment to action advances action. What stands in the way becomes the way.", author: "Marcus Aurelius", source: "Meditations, V"),
        .init(text: "The soul becomes dyed with the colour of its thoughts.", author: "Marcus Aurelius", source: "Meditations, V"),
        .init(text: "It is not things that disturb people, but their judgements about things.", author: "Epictetus", source: "Enchiridion, 5"),
        .init(text: "The journey of a thousand miles begins beneath one's feet.", author: "Laozi", source: "Tao Te Ching, 64"),
        .init(text: "I went to the woods because I wished to live deliberately.", author: "Henry David Thoreau", source: "Walden"),
        .init(text: "Our life is frittered away by detail. Simplify, simplify.", author: "Henry David Thoreau", source: "Walden"),
        .init(text: "A foolish consistency is the hobgoblin of little minds.", author: "Ralph Waldo Emerson", source: "Self-Reliance"),
        .init(text: "Nothing great was ever achieved without enthusiasm.", author: "Ralph Waldo Emerson", source: "Circles"),
        .init(text: "I dwell in Possibility, a fairer House than Prose.", author: "Emily Dickinson", source: "Poem 466"),
        .init(text: "Hope is the thing with feathers that perches in the soul.", author: "Emily Dickinson", source: "Poem 314"),
        .init(text: "Our doubts are traitors, and make us lose the good we oft might win by fearing to attempt.", author: "William Shakespeare", source: "Measure for Measure"),
        .init(text: "Though she be but little, she is fierce.", author: "William Shakespeare", source: "A Midsummer Night's Dream"),
        .init(text: "How far that little candle throws his beams! So shines a good deed in a naughty world.", author: "William Shakespeare", source: "The Merchant of Venice"),
        .init(text: "I am no bird; and no net ensnares me: I am a free human being with an independent will.", author: "Charlotte Brontë", source: "Jane Eyre"),
        .init(text: "It is never too late to be wise.", author: "Daniel Defoe", source: "Robinson Crusoe"),
        .init(text: "There is no charm equal to tenderness of heart.", author: "Jane Austen", source: "Emma"),
        .init(text: "To see a World in a Grain of Sand, and a Heaven in a Wild Flower.", author: "William Blake", source: "Auguries of Innocence"),
        .init(text: "Tyger Tyger, burning bright, in the forests of the night.", author: "William Blake", source: "Songs of Experience"),
        .init(text: "I am large, I contain multitudes.", author: "Walt Whitman", source: "Song of Myself"),
        .init(text: "Tell me, O Muse, of the man of many turns.", author: "Homer", source: "The Odyssey"),
        .init(text: "Whatever you can lose, you should reckon of no account.", author: "Publilius Syrus", source: "Sentences"),
        .init(text: "All happy families are alike; each unhappy family is unhappy in its own way.", author: "Leo Tolstoy", source: "Anna Karenina"),
        .init(text: "The unexamined life is not worth living.", author: "Plato", source: "Apology"),
        .init(text: "I am not afraid of storms, for I am learning how to sail my ship.", author: "Louisa May Alcott", source: "Little Women"),
        .init(text: "Beware; for I am fearless, and therefore powerful.", author: "Mary Shelley", source: "Frankenstein"),
        .init(text: "It is a far, far better thing that I do, than I have ever done.", author: "Charles Dickens", source: "A Tale of Two Cities"),
    ]

    static let words: [Word] = [
        .init(word: "Petrichor", kind: "noun", meaning: "The smell of rain falling on dry ground."),
        .init(word: "Limerence", kind: "noun", meaning: "The state of being infatuated with another person."),
        .init(word: "Sonder", kind: "noun", meaning: "The realisation that every passer-by has a life as vivid as your own."),
        .init(word: "Apricity", kind: "noun", meaning: "The warmth of the sun in winter."),
        .init(word: "Susurrus", kind: "noun", meaning: "A whispering or rustling sound."),
        .init(word: "Halcyon", kind: "adjective", meaning: "Calm, peaceful and happy, as of a time past."),
        .init(word: "Ephemeral", kind: "adjective", meaning: "Lasting for a very short time."),
        .init(word: "Sanguine", kind: "adjective", meaning: "Hopeful, especially in a hard situation."),
        .init(word: "Defenestrate", kind: "verb", meaning: "To throw someone or something out of a window."),
        .init(word: "Vellichor", kind: "noun", meaning: "The wistfulness of second-hand bookshops."),
        .init(word: "Crepuscular", kind: "adjective", meaning: "Of, or active at, twilight."),
        .init(word: "Eunoia", kind: "noun", meaning: "Goodwill; a well-disposed mind."),
        .init(word: "Quixotic", kind: "adjective", meaning: "Idealistic to an impractical degree."),
        .init(word: "Lagom", kind: "adverb", meaning: "Swedish: not too much, not too little."),
        .init(word: "Numinous", kind: "adjective", meaning: "Having a mysterious, awe-inspiring quality."),
        .init(word: "Pellucid", kind: "adjective", meaning: "Perfectly clear; easy to understand."),
        .init(word: "Komorebi", kind: "noun", meaning: "Japanese: sunlight filtering through leaves."),
        .init(word: "Gossamer", kind: "noun", meaning: "Fine cobweb drifting in the air; anything as light."),
        .init(word: "Lucubrate", kind: "verb", meaning: "To study or write late into the night."),
        .init(word: "Insouciant", kind: "adjective", meaning: "Free from worry; casually unconcerned."),
        .init(word: "Hiraeth", kind: "noun", meaning: "Welsh: longing for a home you cannot return to."),
        .init(word: "Mellifluous", kind: "adjective", meaning: "Pleasantly smooth and musical to hear."),
        .init(word: "Perspicacious", kind: "adjective", meaning: "Quick to notice and understand things."),
        .init(word: "Serendipity", kind: "noun", meaning: "The finding of good things by chance."),
        .init(word: "Tessellate", kind: "verb", meaning: "To cover a surface with repeating shapes, leaving no gaps."),
        .init(word: "Ineffable", kind: "adjective", meaning: "Too great to be put into words."),
        .init(word: "Nefarious", kind: "adjective", meaning: "Wicked or criminal."),
        .init(word: "Palimpsest", kind: "noun", meaning: "A manuscript written over an earlier, scraped-off text."),
        .init(word: "Zephyr", kind: "noun", meaning: "A soft, gentle breeze."),
        .init(word: "Sisyphean", kind: "adjective", meaning: "Endless and futile, as of a task."),
        .init(word: "Aubade", kind: "noun", meaning: "A poem or song about dawn."),
    ]

    static func dayNumber(_ date: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: Date(timeIntervalSince1970: 0), to: calendar.startOfDay(for: date)).day ?? 0
    }
    static func pick<T>(_ list: [T], on date: Date) -> T { list[((dayNumber(date) % list.count) + list.count) % list.count] }
}
