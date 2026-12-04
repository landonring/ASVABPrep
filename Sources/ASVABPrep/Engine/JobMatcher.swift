import Foundation

/// Matches your estimated line scores against the published job requirements
/// for your branch. Requirements the app cannot compute are reported as
/// "check with a recruiter" instead of being guessed.
enum JobMatcher {
    static func catalog(for branch: Branch, in file: JobsFile) -> [Job] {
        let key: String
        switch branch {
        case .army, .armyGuard: key = "army"
        case .airForce, .airGuard: key = "airForce"
        default: key = branch.rawValue
        }
        return file.jobs.filter { $0.branch == key }
    }

    static func matches(branch: Branch, scores: [Subtest: SubtestScore], file: JobsFile) -> [JobMatch] {
        let lines = Scoring.lineScores(branch: branch, scores: scores)
        var values: [String: Int] = [:]
        for line in lines {
            if let value = line.value { values[line.name] = value }
        }

        return catalog(for: branch, in: file).map { job in
            guard !job.requirements.isEmpty else {
                return JobMatch(job: job, status: .checkWithRecruiter, details: [])
            }
            var details: [(composite: String, have: Int, need: Int)] = []
            var worstGap = Int.min
            var unknown = false
            for requirement in job.requirements {
                guard let have = values[requirement.composite] else {
                    unknown = true
                    continue
                }
                details.append((requirement.composite, have, requirement.minimum))
                worstGap = max(worstGap, requirement.minimum - have)
            }
            guard !unknown, !details.isEmpty, worstGap != Int.min else {
                return JobMatch(job: job, status: .checkWithRecruiter, details: details)
            }
            let status: JobStatus
            if worstGap <= 0 {
                status = .qualified
            } else if worstGap <= 10 {
                status = .close(shortfall: worstGap)
            } else {
                status = .notYet(shortfall: worstGap)
            }
            return JobMatch(job: job, status: status, details: details)
        }
        .sorted { lhs, rhs in
            if lhs.status.rank != rhs.status.rank { return lhs.status.rank < rhs.status.rank }
            let lhsGap = lhs.narrowestGap ?? 999
            let rhsGap = rhs.narrowestGap ?? 999
            if lhsGap != rhsGap { return lhsGap < rhsGap }
            return lhs.job.title < rhs.job.title
        }
    }
}
