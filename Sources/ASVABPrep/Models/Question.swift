import Foundation

/// A single multiple-choice item. Assembling Objects items carry a `figure`
/// instead of text options; the four answer pictures are generated at runtime.
struct Question: Codable, Identifiable, Hashable {
    let id: String
    let lesson: String
    /// Curated difficulty band, 1 (easiest) through 4 (hardest). The fine
    /// 1...100 drill and 1...200 test scales are derived from it by
    /// `DifficultyScale`; the band itself still drives scoring.
    let difficulty: Int
    let check: Bool?
    let prompt: String
    /// The word under test in a Word Knowledge item, underlined when the prompt is shown.
    let target: String?
    let options: [String]?
    let answer: Int
    let explanation: String
    let figure: FigureSpec?

    var isCheck: Bool { check ?? false }

    var isVisual: Bool { figure != nil }

    /// Text choices for a normal item, or A–D placeholders for a figure item.
    var choices: [String] {
        if let options, options.count == 4 { return options }
        return ["A", "B", "C", "D"]
    }

    func isCorrect(_ selection: Int) -> Bool { selection == answer }
}

struct QuestionsFile: Codable {
    let subtest: String
    let questions: [Question]
}

// MARK: - Assembling Objects figures

/// Two pieces that must be joined, described compactly so the renderer can draw
/// the assembly and three plausible near-misses.
struct FigureSpec: Codable, Hashable {
    var pieces: [Piece]
    /// "sideBySide", "stacked", or "offset"
    var layout: String
    /// "edge" or "corner"
    var join: String?
}

struct Piece: Codable, Hashable {
    /// square, notchedSquare, triangle, wedge, circle, halfCircle, lShape, rhombus, arc
    var shape: String
    /// Relative size, 0.2–0.7
    var size: Double
    var rotation: Double?
    var mirrored: Bool?
}
