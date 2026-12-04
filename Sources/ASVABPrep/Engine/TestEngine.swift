import Foundation

struct TestSection: Identifiable {
    let subtest: Subtest
    let questions: [Question]
    /// Seconds allowed. Zero means untimed.
    let seconds: Int

    var id: String { subtest.rawValue }
    var isTimed: Bool { seconds > 0 }
}

struct TestForm {
    let kind: TestKind
    let title: String
    let sections: [TestSection]

    var questionCount: Int { sections.reduce(0) { $0 + $1.questions.count } }
}

enum TestEngine {
    /// Builds the full 135-item CAT-ASVAB practice form from the official counts.
    static func fullForm(store: ContentStore, progress: StudyProgress) -> TestForm {
        let sections = store.subtests.compactMap { info -> TestSection? in
            guard let sub = Subtest(rawValue: info.id),
                  let pool = store.bank[sub], !pool.isEmpty else { return nil }
            let selected = pick(from: pool, count: info.count, progress: progress)
            return TestSection(subtest: sub, questions: selected, seconds: info.minutes * 60)
        }
        return TestForm(kind: .full, title: "Full Practice ASVAB", sections: sections)
    }

    /// The four AFQT subtests only, untimed so you can work the reasoning out.
    static func afqtForm(store: ContentStore, progress: StudyProgress, timed: Bool = false) -> TestForm {
        let sections = store.subtests.filter(\.afqt).compactMap { info -> TestSection? in
            guard let sub = Subtest(rawValue: info.id),
                  let pool = store.bank[sub], !pool.isEmpty else { return nil }
            let selected = pick(from: pool, count: info.count, progress: progress)
            return TestSection(subtest: sub, questions: selected, seconds: timed ? info.minutes * 60 : 0)
        }
        return TestForm(kind: .afqt, title: "AFQT Focus Test", sections: sections)
    }

    static func drill(store: ContentStore, subtest: Subtest, count: Int = 12, progress: StudyProgress) -> TestForm {
        let pool = store.bank[subtest] ?? []
        let selected = pick(from: pool, count: min(count, pool.count), progress: progress)
        return TestForm(kind: .drill, title: "\(store.name(subtest)) Drill",
                        sections: [TestSection(subtest: subtest, questions: selected, seconds: 0)])
    }

    /// Prefers items you have missed, then fills randomly so repeats stay low.
    private static func pick(from pool: [Question], count: Int, progress: StudyProgress) -> [Question] {
        guard count < pool.count else { return pool.shuffled() }
        let missed = pool.filter { progress.missedCounts[$0.id] != nil }.shuffled()
        let rest = pool.filter { progress.missedCounts[$0.id] == nil }.shuffled()
        return Array((missed + rest).prefix(count))
    }
}

/// A live attempt. Owns answers, flags and the per-section clock.
final class TestSession: ObservableObject, Identifiable {
    let id = UUID()
    let form: TestForm
    let startedAt = Date()

    @Published private(set) var sectionIndex = 0
    @Published private(set) var questionIndex = 0
    @Published var answers: [String: Int] = [:]
    @Published var flagged: Set<String> = []
    @Published private(set) var remaining: Int = 0
    @Published private(set) var elapsed: Int = 0
    @Published private(set) var isPaused = false
    /// Set when the clock runs out on a timed section so the runner can move on.
    @Published var sectionExpired = false

    private var lastTick = Date()
    private var sectionElapsed: [String: Int] = [:]

    init(form: TestForm) {
        self.form = form
        remaining = form.sections.first?.seconds ?? 0
    }

    var section: TestSection { form.sections[min(sectionIndex, form.sections.count - 1)] }
    var question: Question? {
        guard questionIndex < section.questions.count else { return nil }
        return section.questions[questionIndex]
    }
    var isLastSection: Bool { sectionIndex >= form.sections.count - 1 }
    var sectionTimeUp: Bool { section.isTimed && remaining <= 0 }

    var answeredCount: Int { section.questions.filter { answers[$0.id] != nil }.count }
    var totalAnswered: Int { answers.count }

    func answer(_ index: Int) {
        guard let question else { return }
        answers[question.id] = index
    }

    func toggleFlag() {
        guard let question else { return }
        if flagged.contains(question.id) { flagged.remove(question.id) } else { flagged.insert(question.id) }
    }

    func go(to index: Int) {
        questionIndex = min(max(index, 0), max(section.questions.count - 1, 0))
    }

    func next() {
        if questionIndex + 1 < section.questions.count {
            questionIndex += 1
        } else if !isLastSection {
            advanceSection()
        }
    }

    func previous() {
        if questionIndex > 0 { questionIndex -= 1 }
    }

    func advanceSection() {
        recordSectionTime()
        guard !isLastSection else { return }
        sectionIndex += 1
        questionIndex = 0
        remaining = section.seconds
        sectionExpired = false
        lastTick = Date()
    }

    /// Called by the runner's timer. Counts real elapsed time and the countdown.
    func tick() {
        guard !isPaused else { lastTick = Date(); return }
        let now = Date()
        let delta = Int(now.timeIntervalSince(lastTick))
        guard delta >= 1 else { return }
        lastTick = now
        elapsed += delta
        guard section.isTimed else { return }
        remaining = max(remaining - delta, 0)
        if remaining == 0 { sectionExpired = true }
    }

    /// Stops the clock for a break. Nothing else about the attempt changes.
    func togglePause() {
        isPaused.toggle()
        lastTick = Date()
    }

    private func recordSectionTime() {
        sectionElapsed[section.id] = section.seconds > 0 ? section.seconds - remaining : elapsedPerSectionEstimate()
    }

    private func elapsedPerSectionEstimate() -> Int {
        let untimed = form.sections.filter { !$0.isTimed }.count
        return untimed > 0 ? max(elapsed / max(untimed, 1), 0) : 0
    }

    func finish() -> ScoreReport {
        recordSectionTime()
        var scores: [SubtestScore] = []
        var missed: [String] = []

        for section in form.sections {
            var correct = 0
            var difficultyTotal = 0
            for question in section.questions {
                difficultyTotal += question.difficulty
                if answers[question.id] == question.answer {
                    correct += 1
                } else {
                    missed.append(question.id)
                }
            }
            let avgDifficulty = section.questions.isEmpty ? 2.0
                : Double(difficultyTotal) / Double(section.questions.count)
            scores.append(SubtestScore(
                subtest: section.subtest,
                correct: correct,
                total: section.questions.count,
                seconds: sectionElapsed[section.id] ?? 0,
                averageDifficulty: avgDifficulty
            ))
        }

        return Scoring.report(kind: form.kind, title: form.title, scores: scores,
                              missed: missed, seconds: max(Int(Date().timeIntervalSince(startedAt)), 1))
    }
}
