import Foundation

/// One step in the class the app builds for you.
struct PlanTask: Identifiable, Hashable {
    enum Kind: String {
        case lesson, drill, review

        var icon: String {
            switch self {
            case .lesson: return "book.closed"
            case .drill: return "target"
            case .review: return "arrow.uturn.backward"
            }
        }

        var label: String {
            switch self {
            case .lesson: return "LESSON"
            case .drill: return "DRILL"
            case .review: return "REVIEW"
            }
        }
    }

    let id: String
    let kind: Kind
    let title: String
    let reason: String
    let minutes: Int
    let subtest: Subtest
    let lessonID: String?
}

/// A short, ordered class generated from your last attempt and your lesson work.
struct StudyPlan {
    let headline: String
    let detail: String
    let focus: [Subtest]
    let tasks: [PlanTask]

    var totalMinutes: Int { tasks.reduce(0) { $0 + $1.minutes } }
    var isEmpty: Bool { tasks.isEmpty }
}

enum Planner {
    static func make(progress: StudyProgress, content: ContentStore, branch: Branch) -> StudyPlan {
        let latest = progress.attempts.first
        var percent: [Subtest: Double] = [:]
        if let latest {
            for info in content.subtests {
                guard let sub = Subtest(rawValue: info.id) else { continue }
                let total = max(latest.snapshot.total[info.id] ?? 0, 1)
                let correct = latest.snapshot.correct[info.id] ?? 0
                percent[sub] = Double(correct) / Double(total)
            }
        }

        // Weakest subtests first; without a test, start with the four AFQT subjects.
        let ranked: [Subtest]
        if percent.isEmpty {
            ranked = [.ar, .mk, .wk, .pc]
        } else {
            ranked = percent.sorted { lhs, rhs in
                if lhs.value == rhs.value { return lhs.key.countsForAFQT && !rhs.key.countsForAFQT }
                return lhs.value < rhs.value
            }.map(\.key)
        }
        let focus = Array(ranked.prefix(3))

        var tasks: [PlanTask] = []
        for sub in focus {
            let score = percent[sub].map { Int(($0 * 100).rounded()) }
            let lessons = content.lessons(for: sub)
            let pending = lessons.filter { !progress.completedLessons.contains($0.id) }
            let chosen = (pending.isEmpty ? lessons : pending).prefix(2)
            for lesson in chosen {
                let reason: String
                if let score {
                    reason = "You scored \(score)% on \(content.name(sub)). This lesson covers \(shorten(lesson.summary))."
                } else {
                    reason = "\(content.name(sub)) counts toward your AFQT. Start here to build the base."
                }
                tasks.append(PlanTask(
                    id: "lesson-\(lesson.id)",
                    kind: .lesson,
                    title: lesson.title,
                    reason: reason,
                    minutes: lesson.minutes,
                    subtest: sub,
                    lessonID: lesson.id
                ))
            }
        }

        if let weakest = focus.first {
            let score = percent[weakest].map { Int(($0 * 100).rounded()) } ?? 0
            tasks.append(PlanTask(
                id: "drill-\(weakest.rawValue)",
                kind: .drill,
                title: "\(content.name(weakest)) drill",
                reason: percent.isEmpty
                    ? "Twelve questions with instant feedback so the class starts from what you actually miss."
                    : "Your weakest subtest at \(score)%. Ten minutes of feedback beats rereading.",
                minutes: 10,
                subtest: weakest,
                lessonID: nil
            ))
        }

        let missed = progress.missedCounts.values.reduce(0, +)
        if missed > 0, let latest {
            tasks.append(PlanTask(
                id: "review-\(latest.id.uuidString)",
                kind: .review,
                title: "Review \(min(missed, latest.missed.count)) missed questions",
                reason: "These are the exact items you got wrong last time, with the explanation for each.",
                minutes: max(5, min(missed, latest.missed.count) * 2),
                subtest: focus.first ?? .ar,
                lessonID: nil
            ))
        }

        let minutes = tasks.reduce(0) { $0 + $1.minutes }
        let headline: String
        if percent.isEmpty {
            headline = "Your starting class"
        } else if let gap = latest.map({ max(branch.minimumAFQT - $0.afqt, 0) }), gap > 0 {
            headline = "Your class: \(gap) AFQT points to \(branch.shortName)"
        } else {
            headline = "Your class: keep the score and widen your job list"
        }
        let detail = "\(tasks.count) steps, about \(max(minutes, 10)) minutes. Built from \(percent.isEmpty ? "the AFQT subjects" : "your last attempt") and rebuilt whenever you take a test."

        return StudyPlan(headline: headline, detail: detail, focus: focus, tasks: tasks)
    }

    private static func shorten(_ text: String) -> String {
        if text.count <= 90 { return text }
        let cut = text.prefix(87)
        return cut.trimmingCharacters(in: .whitespacesAndNewlines) + "…"
    }
}
