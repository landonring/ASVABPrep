import Foundation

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

    /// A drill at one point on the 1...100 scale. Eight items come from the
    /// closest ranks and four rotate through the next ten, so each level draws
    /// its own mix while staying close to the target. Level 1 is the easiest
    /// end of the shifted ladder and level 100 the hardest.
    static func drill(store: ContentStore, subtest: Subtest, level: Int = 50,
                      count: Int = 12, progress: StudyProgress) -> TestForm {
        // Drills keep the shifted ladder: band 1 stays in the full test only.
        let pool = (store.bank[subtest] ?? []).filter { $0.difficulty >= 2 }
        let target = min(max(level, DifficultyScale.drillFloor), DifficultyScale.drillTop)
        var selected = drillSelection(pool: pool, target: target, count: count,
                                      seed: subtest.rawValue, salt: 0)
        // A shuffled tail can land on the same four items two levels running.
        // Rotate the salt until this level differs from its neighbour, so the
        // slider always changes what is on screen.
        if target > DifficultyScale.drillFloor {
            let previous = drillSelection(pool: pool, target: target - 1, count: count,
                                          seed: subtest.rawValue, salt: 0)
            var salt = 0
            while salt < 8 && Set(selected.map(\.id)) == Set(previous.map(\.id)) {
                salt += 1
                selected = drillSelection(pool: pool, target: target, count: count,
                                          seed: subtest.rawValue, salt: salt)
            }
        }
        // A level is a target, not a single band: the set spans the items
        // around it. Open on the items closest to the chosen level, then let
        // the set fan out. A missed item goes ahead at the same distance.
        let ordered = selected.sorted { a, b in
            let la = DifficultyScale.drillLevel(for: a)
            let lb = DifficultyScale.drillLevel(for: b)
            let da = abs(la - target)
            let db = abs(lb - target)
            if da != db { return da < db }
            if la != lb { return la < lb }
            let ma = progress.missedCounts[a.id] != nil
            let mb = progress.missedCounts[b.id] != nil
            if ma != mb { return ma }
            return a.id < b.id
        }
        return TestForm(kind: .drill, title: "\(store.name(subtest)) · Level \(target)",
                        sections: [TestSection(subtest: subtest, questions: ordered,
                                               seconds: 0, adaptiveCount: nil)])
    }

    /// The raw set for one level, before display ordering. Kept pure so the
    /// collision check above can ask for a neighbouring level without a form.
    private static func drillSelection(pool: [Question], target: Int, count: Int,
                                       seed: String, salt: Int) -> [Question] {
        let third = max(DifficultyScale.drillLevels / 3, 1)
        let targetBand = target <= third ? 2 : (target <= third * 2 ? 3 : 4)
        let ranked = pool.sorted { a, b in
            let da = abs(DifficultyScale.drillLevel(for: a) - target)
            let db = abs(DifficultyScale.drillLevel(for: b) - target)
            if da != db { return da < db }
            return a.id < b.id
        }
        let wanted = min(count, ranked.count)
        let core = Array(ranked.prefix(min(8, wanted)))
        // The tail keeps the level's band honest: no band-4 item at level 1
        // and no band-2 item at level 100.
        let tailPool = ranked.dropFirst(core.count).prefix(10).filter {
            $0.difficulty >= targetBand - 1 && $0.difficulty <= targetBand + 1
        }
        var tail = Array(tailPool)
        if tail.count < wanted - core.count {
            for question in ranked.dropFirst(core.count) where !tail.contains(question) {
                tail.append(question)
                if tail.count == wanted - core.count { break }
            }
        }
        var rng = DifficultyScale.SeededGenerator(
            seed: DifficultyScale.hash("\(seed)-drill-\(target)-\(salt)")
        )
        let rotating = Array(tail.shuffled(using: &rng).prefix(max(wanted - core.count, 0)))
        return core + rotating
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
/// test — the adaptive level that decides which difficulty the next item has.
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
    /// Current adaptive level on the 1...200 scale. Starts at 1 and moves a
    /// step and a half per answer, capped at both ends.
    @Published private(set) var level: Double = DifficultyScale.testStart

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

    /// True when the question in front of you sits below the target level. The
    /// badge says the target; this says the served item is below it.
    var isBelowTarget: Bool {
        guard form.isAdaptive, let question else { return false }
        return Double(DifficultyScale.testLevel(for: question)) < level
    }
    /// True when no unused item in this section sits above the current one, so
    /// "hardest left" is an honest thing to say.
    var hasHarderLeft: Bool {
        guard form.isAdaptive, let question else { return false }
        let current = DifficultyScale.testLevel(for: question)
        let used = Set(served[sectionIndex].map(\.id))
        return section.questions.contains {
            !used.contains($0.id) && DifficultyScale.testLevel(for: $0) > current
        }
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
        answers[question.id] = index
        guard section.isAdaptive else { return }
        // Answers can be changed before submit, so replay the whole run rather
        // than only counting the first tap. Correcting a miss lifts the level
        // back; changing a right answer to a wrong one lowers it.
        recomputeLevel()
    }

    private func recomputeLevel() {
        var newLevel = DifficultyScale.testStart
        var held = false
        for questions in served {
            for question in questions {
                guard let index = answers[question.id] else { continue }
                if question.isCorrect(index) {
                    newLevel = min(newLevel + DifficultyScale.testStep, Double(DifficultyScale.testTop))
                    held = false
                } else if !held {
                    newLevel = max(newLevel - DifficultyScale.testStep, Double(DifficultyScale.testFloor))
                    held = true
                }
            }
        }
        level = newLevel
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
        // Find the item closest to the current target. Ties go to the harder
        // item, and the shuffle keeps two equally close items from always
        // appearing in the same order.
        return candidates.shuffled().min { a, b in
            let da = abs(Double(DifficultyScale.testLevel(for: a)) - level)
            let db = abs(Double(DifficultyScale.testLevel(for: b)) - level)
            if da != db { return da < db }
            return DifficultyScale.testLevel(for: a) > DifficultyScale.testLevel(for: b)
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
