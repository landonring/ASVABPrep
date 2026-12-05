import Foundation

/// The app exposes a fine-grained difficulty scale instead of three buttons.
/// Items keep their curated 1...4 band; a stable per-item offset spreads each
/// band across the scale so the level can move in small steps.
enum DifficultyScale {
    /// Levels offered by a subtest drill.
    static let drillLevels = 100
    /// Levels the adaptive full test can reach.
    static let testLevels = 200
    /// The full test opens at the bottom so the whole scale is reachable.
    static let testStart = 1.0
    /// A step and a half per answer. A perfect 135-question run reaches the
    /// top, and the badge moves through most of the 200 positions instead of
    /// only the odd ones.
    static let testStep = 1.5

    static let drillFloor = 1
    static let drillTop = drillLevels
    static let testFloor = 1
    static let testTop = testLevels

    /// FNV-1a. Stable across launches and platforms, so an item's level and a
    /// drill's item rotation never change under the user.
    static func hash(_ text: String) -> UInt64 {
        var value: UInt64 = 14_695_981_039_346_656_037
        for byte in text.utf8 {
            value ^= UInt64(byte)
            value = value &* 1_099_511_628_211
        }
        return value
    }

    /// A stable position inside the item's band, 0...1.
    private static func offset(_ id: String) -> Double {
        Double(hash(id) % 10_000) / 10_000.0
    }

    /// A small seedable generator for the four rotating drill items. It keeps
    /// a given level's set stable from one launch to the next.
    struct SeededGenerator: RandomNumberGenerator {
        private var state: UInt64

        init(seed: UInt64) { state = seed }

        mutating func next() -> UInt64 {
            state = state &+ 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    /// Bands 2...4 on a 1...100 scale. Drills keep the ladder shifted up, so
    /// band 1 (the old easy items) is not offered; level 1 is the old medium.
    static func drillLevel(for question: Question) -> Int {
        let band = min(max(question.difficulty, 2), 4)
        let position = (Double(band - 2) + offset(question.id)) / 3.0
        return min(max(1 + Int((position * Double(drillLevels - 1)).rounded()), drillFloor), drillTop)
    }

    /// All four bands on a 1...200 scale, so the floor can fall below the old
    /// medium band when a run goes badly.
    static func testLevel(for question: Question) -> Int {
        let band = min(max(question.difficulty, 1), 4)
        let position = (Double(band - 1) + offset(question.id)) / 4.0
        return min(max(1 + Int((position * Double(testLevels - 1)).rounded()), testFloor), testTop)
    }

    /// A five-step word for the drill slider. The number is the real control;
    /// the word just makes a position easier to read at a glance.
    static func drillLabel(_ level: Int) -> String {
        switch level {
        case 1...20: return "Foundational"
        case 21...40: return "Developing"
        case 41...60: return "Proficient"
        case 61...80: return "Advanced"
        default: return "Expert"
        }
    }
}
