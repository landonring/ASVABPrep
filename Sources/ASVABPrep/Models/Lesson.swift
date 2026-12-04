import Foundation

struct LessonSection: Codable, Hashable {
    let heading: String
    let body: String
}

struct WorkedExample: Codable, Hashable {
    let prompt: String
    let steps: [String]
    let answer: String
}

/// A diagram drawn with SwiftUI paths, described in JSON so lessons stay data.
struct VisualSpec: Codable, Hashable {
    /// One of the kinds documented in docs/lesson-spec.md.
    var kind: String
    var title: String?
    var values: [Double]?
    var labels: [String]?

    func value(_ index: Int, default fallback: Double = 0) -> Double {
        guard let values, values.indices.contains(index) else { return fallback }
        return values[index]
    }

    func label(_ index: Int) -> String? {
        guard let labels, labels.indices.contains(index) else { return nil }
        return labels[index]
    }
}

struct Lesson: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let summary: String
    let minutes: Int
    let sections: [LessonSection]
    let keyFacts: [String]
    let formula: String?
    let example: WorkedExample
    let checkIds: [String]

    /// Two or three sentences in everyday language: what this lesson is really saying.
    let plainEnglish: String?
    /// One real-world comparison that makes the idea stick.
    let analogy: String?
    /// The diagram shown beside the plain-English explanation.
    let visual: VisualSpec?
    /// The specific errors this lesson is designed to prevent.
    let commonMistakes: [String]?

    var subtest: Subtest? {
        Subtest(rawValue: String(id.split(separator: "-").first ?? ""))
    }
}

struct LessonsFile: Codable {
    let subtest: String
    let lessons: [Lesson]
}
