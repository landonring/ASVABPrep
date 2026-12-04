import Foundation

/// Stable identifiers for the ten ASVAB subtests.
enum Subtest: String, CaseIterable, Codable, Identifiable, Hashable {
    case gs, ar, wk, pc, mk, ei, ai, si, mc, ao

    var id: String { rawValue }

    var abbr: String { rawValue.uppercased() }

    /// The four subtests that produce the AFQT score.
    var countsForAFQT: Bool {
        switch self {
        case .ar, .wk, .pc, .mk: return true
        default: return false
        }
    }

    var displayName: String {
        Self.displayNames[self] ?? abbr
    }

    static let displayNames: [Subtest: String] = [
        .gs: "General Science",
        .ar: "Arithmetic Reasoning",
        .wk: "Word Knowledge",
        .pc: "Paragraph Comprehension",
        .mk: "Mathematics Knowledge",
        .ei: "Electronics Information",
        .ai: "Auto Information",
        .si: "Shop Information",
        .mc: "Mechanical Comprehension",
        .ao: "Assembling Objects"
    ]
}

/// Official CAT-ASVAB item counts and time limits, loaded from `subtests.json`.
struct SubtestInfo: Codable, Identifiable, Hashable {
    let id: String
    let abbr: String
    let name: String
    let blurb: String
    let count: Int
    let minutes: Int
    let afqt: Bool

    var subtest: Subtest { Subtest(rawValue: id) ?? .gs }
    var timeLimit: TimeInterval { TimeInterval(minutes * 60) }
}

struct SubtestsFile: Codable {
    let source: String
    let order: [String]
    let subtests: [SubtestInfo]
}
