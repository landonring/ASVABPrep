import Foundation

struct Profile: Codable, Equatable {
    var onboarded: Bool = false
    var branch: Branch = .army
    var stateCode: String = "CA"
    var targetDate: Date?
    var dailyGoalMinutes: Int = 30
}

struct StateInfo: Codable, Identifiable, Hashable {
    let code: String
    let name: String
    let program: String?
    let benefit: String?
    let educationURL: String?
    let notes: String?

    var id: String { code }

    var hasProgram: Bool { program != nil }
}

struct StatesFile: Codable {
    let fiscalYear: String
    let sourceURL: String
    let asOf: String
    let states: [StateInfo]
}

struct ScoreSnapshot: Codable, Hashable {
    var standard: [String: Int]
    var percentCorrect: [String: Int]
    var correct: [String: Int]
    var total: [String: Int]
    var seconds: [String: Int]
}

struct Attempt: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var date: Date = Date()
    /// "full", "afqt" or "drill"
    var kind: String
    var title: String
    var afqt: Int
    var category: String
    var snapshot: ScoreSnapshot
    var missed: [String]
}

struct StudyProgress: Codable {
    var completedLessons: Set<String> = []
    var lessonCorrect: [String: Int] = [:]
    var attempts: [Attempt] = []
    var missedCounts: [String: Int] = [:]

    var bestAFQT: Int {
        attempts.map(\.afqt).max() ?? 0
    }

    var latest: Attempt? { attempts.first }

    mutating func record(attempt: Attempt) {
        attempts.insert(attempt, at: 0)
        if attempts.count > 40 { attempts.removeLast(attempts.count - 40) }
        for id in attempt.missed {
            missedCounts[id, default: 0] += 1
        }
    }
}

enum TestKind: String, Codable {
    case full, afqt, drill

    var title: String {
        switch self {
        case .full: return "Full Practice ASVAB"
        case .afqt: return "AFQT Focus Test"
        case .drill: return "Subtest Drill"
        }
    }
}
