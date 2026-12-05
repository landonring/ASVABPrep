import Foundation

/// A hidden difficulty ladder for every adaptive test and subtest drill.
///
/// Items keep their curated 1...4 band; a stable per-item offset spreads each
/// band across four or five steps. The number is never shown in the interface.
/// A run starts at 1, a correct answer adds one step, and a miss subtracts one.
/// Sixteen steps span all four bands across a twelve-item drill or a
/// ten-to-fifteen-item subtest.
enum DifficultyScale {
    static let levels = 16
    static let start: Double = 1
    static let step: Double = 1
    static let floor: Double = 1
    static let top: Double = 16

    /// Band 1 spans 1...3, band 2 spans 4...7, band 3 spans 8...11, and band 4
    /// spans 12...16.
    private static let bandStarts = [1, 4, 8, 12]
    private static let bandEnds = [3, 7, 11, 16]

    /// FNV-1a. Stable across launches and platforms, so an item's position in
    /// its band never changes under the user.
    static func hash(_ text: String) -> UInt64 {
        var value: UInt64 = 14_695_981_039_346_656_037
        for byte in text.utf8 {
            value ^= UInt64(byte)
            value = value &* 1_099_511_628_211
        }
        return value
    }

    /// The hidden step for a question. Band order is preserved: every band-1
    /// item sits below every band-2 item, and so on.
    static func level(for question: Question) -> Int {
        let band = min(max(question.difficulty, 1), 4)
        let first = bandStarts[band - 1]
        let span = bandEnds[band - 1] - first + 1
        let offset = Int(hash(question.id) % UInt64(span))
        return min(max(first + offset, 1), levels)
    }
}
