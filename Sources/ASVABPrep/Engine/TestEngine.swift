import Foundation

/// The three drill levels. The ladder sits one band higher than the old
/// easy/medium/hard tags: Easy serves what used to be the medium bank, Medium
/// serves what used to be the hard bank, and Hard serves the new top band.
enum DrillTier: String, CaseIterable, Identifiable {
    case easy, medium, hard

    var id: String { rawValue }

    var title: String {
        switch self {
        case .easy: return "Easy"
        case .medium: return "Medium"
        case .hard: return "Hard"
        }
    }

    var band: Int {
        switch self {
        case .easy: return 2
        case .medium: return 3
        case .hard: return 4
        }
    }

    var detail: String {
        switch self {
        case .easy: return "One band below the old hard bank"
        case .medium: return "The old hard bank"
        case .hard: return "The new top band"
        }
    }
}

enum Difficulty {
    /// Lowest band served. The adaptive test floors here.
    static let first = 1
    /// Where the full test opens: medium, not the easiest band.
    static let start = 2
    /// Highest band in the bank.
    static let top = 4

    static func name(_ band: Int) -> String {
        switch band {
        case 1: return "Easy"
        case 2: return "Medium"
        case 3: return "Hard"
        default: return "Hardest"
        }
    }
}

struct TestSection: Identifiable {
    let subtest: Subtest
    /// The exact items for a drill or AFQT section; the candidate pool for an
    /// adaptive section, which draws from it as the level moves.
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
            let selected = pick(from: pool, count: info.count, progress: progress)
            return TestSection(subtest: sub, questions: selected,
                               seconds: timed ? info.minutes * 60 : 0, adaptiveCount: nil)
        }
        return TestForm(kind: .afqt, title: "AFQT Focus Test", sections: sections)
    }

    /// A drill from one difficulty band. The band is exclusive: an Easy set is
    /// all band 2, a Medium set all band 3, a Hard set all band 4.
    static func drill(store: ContentStore, subtest: Subtest, tier: DrillTier = .medium,
                      count: Int = 12, progress: StudyProgress) -> TestForm {
        let pool = store.bank[subtest] ?? []
        let band = pool.filter { $0.difficulty == tier.band }
        let selected = pick(from: band.isEmpty ? pool : band,
                            count: min(count, max(band.count, 1)), progress: progress)
        return TestForm(kind: .drill, title: "\(store.name(subtest)) · \(tier.title)",
                        sections: [TestSection(subtest: subtest, questions: selected,
                                               seconds: 0, adaptiveCount: nil)])
    }

    /// Prefers items you have missed, then fills randomly so repeats stay low.
    private static func pick(from pool: [Question], count: Int, progress: StudyProgress) -> [Question] {
        guard count < pool.count else { return pool.shuffled() }
        let missed = pool.filter { progress.missedCounts[$0.id] != nil }.shuffled()
        let rest = pool.filter { progress.missedCounts[$0.id] == nil }.shuffled()
        return Array((missed + rest).prefix(count))
    }
}

/// A live attempt. Owns answers, flags, the per-section clock and — on the full
/// test — the adaptive level that decides which band the next item comes from.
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
    /// Current adaptive level. Starts at medium and moves one band per answer.
    @Published private(set) var level = Difficulty.start
    /// True after a miss until the next correct answer, so a run of misses does
    /// not keep dropping the level.
    @Published private(set) var levelHeld = false

    /// Questions materialized so far, one list per section. Fixed sections are
    /// filled at init; adaptive sections grow as the test is worked.
    @Published private(set) var served: [[Question]]

    private var lastTick = Date()
    private var sectionElapsed: [String: Int] = [:]

    init(form: TestForm) {
        self.form = form
        self.served = form.sections.map { $0.isAdaptive ? [] : $0.questions }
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

    var levelName: String { Difficulty.name(level) }
    /// True when the section has used up the current band and is serving the
    /// hardest items that are left. The badge says the target; this says the
    /// question in front of you is below it.
    var isBelowTarget: Bool { form.isAdaptive && (question?.difficulty ?? level) < level }
    var isLastSection: Bool { sectionIndex >= form.sections.count - 1 }
    var sectionTimeUp: Bool { section.isTimed && remaining <= 0 }

    var answeredCount: Int {
        guard served.indices.contains(sectionIndex) else { return 0 }
        return served[sectionIndex].filter { answers[$0.id] != nil }.count
    }
    var totalAnswered: Int { answers.count }

    func answer(_ index: Int) {
        guard let question else { return }
        answers[question.id] = index
        guard section.isAdaptive else { return }
        // Answers can be changed before submit, so replay the whole run rather
        // than only counting the first tap. Correcting a miss lifts the level
        // back; changing a right answer to a wrong one lowers it.
        recomputeLevel()
    }

    private func recomputeLevel() {
        var newLevel = Difficulty.start
        var held = false
        for questions in served {
            for question in questions {
                guard let index = answers[question.id] else { continue }
                if question.isCorrect(index) {
                    newLevel = min(newLevel + 1, Difficulty.top)
                    held = false
                } else if !held {
                    newLevel = max(newLevel - 1, Difficulty.first)
                    held = true
                }
            }
        }
        level = newLevel
        levelHeld = held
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
    /// planned size. The band is chosen by the level at the moment of the draw.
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
        let band = min(max(level, Difficulty.first), Difficulty.top)
        if let exact = candidates.first(where: { $0.difficulty == band }) { return exact }
        // This section has used up that band. Take the hardest items left, so
        // the top level never quietly drops into the middle of the bank; the
        // question's own tag and the header note say when that happens.
        let ordered = candidates.shuffled().sorted { $0.difficulty < $1.difficulty }
        let count = ordered.count
        let lower = Int(Double(count) * Double(band - 1) / Double(Difficulty.top))
        let upper = max(lower + 1, Int(Double(count) * Double(band) / Double(Difficulty.top)))
        return Array(ordered[lower..<min(upper, count)]).randomElement()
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
