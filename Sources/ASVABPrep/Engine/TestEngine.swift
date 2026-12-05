import Foundation

struct TestSection: Identifiable {
    let subtest: Subtest
    /// The candidate pool for an adaptive section, which draws from it as the
    /// hidden level moves.
    let questions: [Question]
    /// Seconds allowed. Zero means untimed.
    let seconds: Int
    /// How many items an adaptive section serves. Nil for a fixed section.
    let adaptiveCount: Int?

    var id: String { subtest.rawValue }
    var isTimed: Bool { seconds > 0 }
    var isAdaptive: Bool { adaptiveCount != nil }
    /// Number of questions the section will contain, whether or not they are
    /// materialized yet. Adaptive sections fill in as you answer.
    var plannedCount: Int { adaptiveCount ?? questions.count }
}

struct TestForm {
    let kind: TestKind
    let title: String
    let sections: [TestSection]

    var questionCount: Int { sections.reduce(0) { $0 + $1.plannedCount } }
    var isAdaptive: Bool { sections.contains { $0.isAdaptive } }
}

enum TestEngine {
    /// Builds the full 135-item CAT-ASVAB practice form from the official
    /// counts. Each section carries the whole subtest bank as its pool; the
    /// session picks items at the current level as the test runs.
    static func fullForm(store: ContentStore, progress: StudyProgress) -> TestForm {
        let sections = store.subtests.compactMap { info -> TestSection? in
            guard let sub = Subtest(rawValue: info.id),
                  let pool = store.bank[sub], pool.count >= info.count else { return nil }
            return TestSection(subtest: sub, questions: pool.shuffled(),
                               seconds: info.minutes * 60, adaptiveCount: info.count)
        }
        return TestForm(kind: .full, title: "Full Practice ASVAB", sections: sections)
    }

    /// The four AFQT subtests only, untimed so you can work the reasoning out.
    static func afqtForm(store: ContentStore, progress: StudyProgress, timed: Bool = false) -> TestForm {
        let sections = store.subtests.filter(\.afqt).compactMap { info -> TestSection? in
            guard let sub = Subtest(rawValue: info.id),
                  let pool = store.bank[sub], !pool.isEmpty else { return nil }
            return TestSection(subtest: sub, questions: pool.shuffled(),
                               seconds: timed ? info.minutes * 60 : 0,
                               adaptiveCount: min(info.count, pool.count))
        }
        return TestForm(kind: .afqt, title: "AFQT Focus Test", sections: sections)
    }

    /// A 12-item adaptive drill for one subtest. Every drill starts at step 1
    /// and moves one step per answer; the level is managed by TestSession and
    /// never shown.
    static func drill(store: ContentStore, subtest: Subtest, count: Int = 12,
                      progress: StudyProgress) -> TestForm {
        let pool = (store.bank[subtest] ?? []).shuffled()
        let planned = min(count, pool.count)
        return TestForm(
            kind: .drill,
            title: store.name(subtest),
            sections: [TestSection(subtest: subtest, questions: pool, seconds: 0,
                                   adaptiveCount: planned)]
        )
    }
}

/// A live attempt. Owns answers, flags, the per-section clock and the hidden
/// adaptive level that decides which difficulty the next item has.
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
    /// Each section starts at 1 and keeps its own hidden level. A subtest is a
    /// fresh start even in the middle of a full test.
    private var sectionLevels: [Double]
    /// The order questions were first answered in each section. The grid can
    /// answer out of served order; replaying this order keeps the one-step rule
    /// faithful to what the user actually did.
    private var answerOrder: [[String]]
    var level: Double {
        sectionLevels.indices.contains(sectionIndex) ? sectionLevels[sectionIndex] : DifficultyScale.start
    }

    /// Questions materialized so far, one list per section. Fixed sections are
    /// filled at init; adaptive sections grow as the test is worked.
    @Published private(set) var served: [[Question]]

    private var lastTick = Date()
    private var sectionElapsed: [String: Int] = [:]

    init(form: TestForm) {
        self.form = form
        self.served = form.sections.map { $0.isAdaptive ? [] : $0.questions }
        self.sectionLevels = Array(repeating: DifficultyScale.start, count: form.sections.count)
        self.answerOrder = Array(repeating: [], count: form.sections.count)
        remaining = form.sections.first?.seconds ?? 0
        materialize(section: 0, through: 0)
    }

    var section: TestSection { form.sections[min(sectionIndex, form.sections.count - 1)] }
    /// Planned size of the current section, including questions not yet drawn.
    var sectionCount: Int { form.sections.isEmpty ? 0 : section.plannedCount }
    var question: Question? { servedQuestion(at: questionIndex) }

    func servedQuestion(at index: Int) -> Question? {
        guard served.indices.contains(sectionIndex) else { return nil }
        let list = served[sectionIndex]
        return list.indices.contains(index) ? list[index] : nil
    }

    var isLastSection: Bool { sectionIndex >= form.sections.count - 1 }
    var sectionTimeUp: Bool { section.isTimed && remaining <= 0 }

    var answeredCount: Int {
        guard served.indices.contains(sectionIndex) else { return 0 }
        return served[sectionIndex].filter { answers[$0.id] != nil }.count
    }
    var totalAnswered: Int { answers.count }

    func answer(_ index: Int) {
        guard let question else { return }
        if answers[question.id] == nil {
            answerOrder[sectionIndex].append(question.id)
        }
        answers[question.id] = index
        guard section.isAdaptive else { return }
        // Answers can be changed before submit, so replay the section in the
        // order it was answered. Correcting a miss lifts the level back;
        // changing a right answer to a wrong one lowers it.
        recomputeLevel()
    }

    private func recomputeLevel() {
        guard served.indices.contains(sectionIndex) else { return }
        var byID: [String: Question] = [:]
        for question in served[sectionIndex] { byID[question.id] = question }
        var newLevel = DifficultyScale.start
        for id in answerOrder[sectionIndex] {
            guard let question = byID[id], let index = answers[id] else { continue }
            if question.isCorrect(index) {
                newLevel = min(newLevel + DifficultyScale.step, DifficultyScale.top)
            } else {
                newLevel = max(newLevel - DifficultyScale.step, DifficultyScale.floor)
            }
        }
        sectionLevels[sectionIndex] = newLevel
    }

    func toggleFlag() {
        guard let question else { return }
        if flagged.contains(question.id) { flagged.remove(question.id) } else { flagged.insert(question.id) }
    }

    func go(to index: Int) {
        let target = min(max(index, 0), max(sectionCount - 1, 0))
        materialize(section: sectionIndex, through: target)
        questionIndex = target
    }

    func next() {
        if questionIndex + 1 < sectionCount {
            materialize(section: sectionIndex, through: questionIndex + 1)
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
        sectionLevels[sectionIndex] = DifficultyScale.start
        answerOrder[sectionIndex] = []
        questionIndex = 0
        remaining = section.seconds
        sectionExpired = false
        lastTick = Date()
        materialize(section: sectionIndex, through: 0)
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

    // MARK: - Adaptive selection

    /// Draws questions until `target` is materialized, never past the section's
    /// planned size. The difficulty is chosen by the level at the moment of the
    /// draw.
    private func materialize(section index: Int, through target: Int) {
        guard form.sections.indices.contains(index), form.sections[index].isAdaptive else { return }
        let section = form.sections[index]
        guard section.plannedCount > 0 else { return }
        let last = min(target, section.plannedCount - 1)
        while served[index].count <= last && served[index].count < section.plannedCount {
            guard let next = nextAdaptiveQuestion(in: index) else { break }
            served[index].append(next)
        }
    }

    private func nextAdaptiveQuestion(in index: Int) -> Question? {
        let section = form.sections[index]
        let used = Set(served[index].map(\.id))
        let candidates = section.questions.filter { !used.contains($0.id) }
        guard !candidates.isEmpty else { return nil }
        // Find the item closest to this section's hidden step. Ties go to the harder
        // item, and the shuffle keeps two equally close items from always
        // appearing in the same order.
        let target = sectionLevels[index]
        return candidates.shuffled().min { a, b in
            let da = abs(Double(DifficultyScale.level(for: a)) - target)
            let db = abs(Double(DifficultyScale.level(for: b)) - target)
            if da != db { return da < db }
            return DifficultyScale.level(for: a) > DifficultyScale.level(for: b)
        }
    }

    func finish() -> ScoreReport {
        recordSectionTime()
        // Everything left unanswered still counts, so materialize the rest of
        // each adaptive section before scoring.
        for index in form.sections.indices where form.sections[index].isAdaptive {
            materialize(section: index, through: form.sections[index].plannedCount - 1)
        }

        var scores: [SubtestScore] = []
        var missed: [String] = []

        for (index, section) in form.sections.enumerated() {
            let questions = served.indices.contains(index) ? served[index] : section.questions
            var correct = 0
            var difficultyTotal = 0
            for question in questions {
                difficultyTotal += question.difficulty
                if answers[question.id] == question.answer {
                    correct += 1
                } else {
                    missed.append(question.id)
                }
            }
            let avgDifficulty = questions.isEmpty ? 2.0
                : Double(difficultyTotal) / Double(questions.count)
            scores.append(SubtestScore(
                subtest: section.subtest,
                correct: correct,
                total: questions.count,
                seconds: sectionElapsed[section.id] ?? 0,
                averageDifficulty: avgDifficulty
            ))
        }

        return Scoring.report(kind: form.kind, title: form.title, scores: scores,
                              missed: missed, seconds: max(Int(Date().timeIntervalSince(startedAt)), 1))
    }
}
