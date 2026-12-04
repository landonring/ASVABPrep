import Foundation

/// A published requirement for one line-score composite, e.g. Army GT 110.
struct JobRequirement: Codable, Hashable {
    /// Composite name as the app computes it: GT, EL, BEE, ENG, MEC, MEC2, NUC,
    /// OPS, HM, ADM, MM, CL, M, A, G, E, BM/ME, ET, CS, OCS.
    let composite: String
    let minimum: Int
}

struct Job: Codable, Identifiable, Hashable {
    let id: String
    /// Branch raw value: army, navy, airForce, marines, coastGuard, spaceForce.
    let branch: String
    let title: String
    let code: String?
    let category: String
    /// How the service states the requirement, in its own words.
    let requirementText: String
    /// Requirements the app can check against your estimated scores.
    let requirements: [JobRequirement]
    let sourceURL: String
    let note: String?
}

struct JobsFile: Codable {
    let asOf: String
    let note: String
    let jobs: [Job]
}

enum JobStatus: Hashable {
    case qualified
    case close(shortfall: Int)
    case notYet(shortfall: Int)
    case checkWithRecruiter

    var label: String {
        switch self {
        case .qualified: return "You qualify"
        case .close(let gap): return "\(gap) points away"
        case .notYet(let gap): return "\(gap) points short"
        case .checkWithRecruiter: return "Check with a recruiter"
        }
    }

    var rank: Int {
        switch self {
        case .qualified: return 0
        case .close: return 1
        case .notYet: return 2
        case .checkWithRecruiter: return 3
        }
    }
}

struct JobMatch: Identifiable {
    let job: Job
    let status: JobStatus
    /// Human-readable detail per requirement, e.g. "GT 98 / 110".
    let details: [(composite: String, have: Int, need: Int)]

    var id: String { job.id }
    var narrowestGap: Int? {
        details.map { max($0.need - $0.have, 0) }.min()
    }
}
