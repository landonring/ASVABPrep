import Foundation

/// Headless content and scoring validation, used by `ASVABPrep --self-check`.
enum SelfCheck {
    static func run() -> Int32 {
        let store = ContentStore()
        var failures: [String] = []
        var expectationFailures: [String] = []
        var checks = 0

        func expect(_ condition: Bool, _ message: @autoclosure () -> String) {
            checks += 1
            if !condition { failures.append(message()) }
        }

        expect(store.subtests.count == 10, "expected 10 subtests, found \(store.subtests.count)")

        for info in store.subtests {
            guard let sub = Subtest(rawValue: info.id) else {
                failures.append("unknown subtest id \(info.id)")
                continue
            }
            let pool = store.bank[sub] ?? []
            expect(pool.count >= info.count,
                   "\(sub.abbr) bank has \(pool.count) items but the form needs \(info.count)")
            expect(info.count > 0 && info.minutes > 0, "\(sub.abbr) has no count or time limit")

            let lessons = store.lessons(for: sub)
            expect(lessons.count == 3, "\(sub.abbr) has \(lessons.count) lessons, expected 3")

            for lesson in lessons {
                expect(lesson.sections.count >= 5, "\(lesson.id) has \(lesson.sections.count) sections")
                expect(lesson.checkIds.count == 4, "\(lesson.id) has \(lesson.checkIds.count) check ids")
                let checks4 = store.checkQuestions(for: lesson)
                expect(checks4.count == 4, "\(lesson.id) resolves \(checks4.count) of 4 check questions")
                for question in checks4 {
                    expect(question.answer >= 0 && question.answer < question.choices.count,
                           "\(question.id) answer index out of range")
                    expect(question.explanation.count > 10, "\(question.id) has no explanation")
                    expect(question.lesson == lesson.id, "\(question.id) tagged to \(question.lesson), not \(lesson.id)")
                }
            }

            // Drills expose the full 1...100 scale. Every level produces a
            // full set, every item stays on the shifted ladder (bands 2...4),
            // and the sets get harder as the level rises.
            var levelMeans: [Double] = []
            var levelSets = Set<String>()
            var previousSet: Set<String>?
            for level in 1...DifficultyScale.drillLevels {
                let drill = TestEngine.drill(store: store, subtest: sub, level: level,
                                             progress: StudyProgress())
                let served = drill.sections.first?.questions ?? []
                expect(served.count == min(12, pool.count),
                       "\(sub.abbr) level \(level) drill served \(served.count) items, expected \(min(12, pool.count))")
                expect(Set(served.map(\.id)).count == served.count,
                       "\(sub.abbr) level \(level) drill repeats an item")
                expect(served.allSatisfy { $0.difficulty >= 2 },
                       "\(sub.abbr) level \(level) drill reached below the shifted ladder")
                expect(served.allSatisfy {
                    (1...DifficultyScale.drillLevels).contains(DifficultyScale.drillLevel(for: $0))
                }, "\(sub.abbr) level \(level) drill has an item outside the 1...100 scale")
                let ids = Set(served.map(\.id))
                if let previousSet {
                    expect(ids != previousSet, "\(sub.abbr) level \(level) repeats level \(level - 1)")
                }
                previousSet = ids
                let mean = Double(served.map(\.difficulty).reduce(0, +)) / Double(max(served.count, 1))
                levelMeans.append(mean)
                levelSets.insert(served.map(\.id).sorted().joined(separator: ","))
            }
            // The three band thirds must not go backwards, and the whole scale
            // has to climb.
            expect(levelMeans[33] >= levelMeans[0], "\(sub.abbr) level 34 is easier than level 1")
            expect(levelMeans[66] >= levelMeans[33], "\(sub.abbr) level 67 is easier than level 34")
            expect(levelMeans[99] >= levelMeans[66], "\(sub.abbr) level 100 is easier than level 67")
            expect(levelMeans[99] > levelMeans[0], "\(sub.abbr) has no difficulty ramp from level 1 to 100")
            expect(levelSets.count >= 50,
                   "\(sub.abbr) has only \(levelSets.count) different sets across 100 levels")
            let easiest = TestEngine.drill(store: store, subtest: sub, level: 1,
                                           progress: StudyProgress()).sections.first?.questions ?? []
            let hardest = TestEngine.drill(store: store, subtest: sub, level: 100,
                                           progress: StudyProgress()).sections.first?.questions ?? []
            expect(easiest.contains { $0.difficulty == 2 }, "\(sub.abbr) level 1 has no band-2 item")
            expect(hardest.contains { $0.difficulty == 4 }, "\(sub.abbr) level 100 has no band-4 item")

            for question in pool {
                expect(question.options?.count == 4 || question.isVisual,
                       "\(question.id) does not have four options")
                expect(question.answer >= 0 && question.answer < 4,
                       "\(question.id) answer index out of range")
                expect(question.explanation.count > 10, "\(question.id) has no explanation")
                expect(store.lessons[question.lesson] != nil,
                       "\(question.id) points at missing lesson \(question.lesson)")
                if question.lesson.hasPrefix("wk") {
                    expect(question.target != nil, "\(question.id) is Word Knowledge with no word to underline")
                    if let target = question.target {
                        expect(question.prompt.range(of: target, options: .caseInsensitive) != nil,
                               "\(question.id) target \(target) does not appear in the prompt")
                        expect(QuestionText.stem(question).runs.contains { $0.underlineStyle != nil },
                               "\(question.id) prompt has no underlined word")
                    }
                }
            }
        }

        // Every check id in every lesson must exist.
        for (_, lesson) in store.lessons {
            for id in lesson.checkIds where store.questions[id] == nil {
                failures.append("lesson \(lesson.id) references missing check \(id)")
            }
        }

        // Scoring must stay inside the reported range for any result pattern.
        let patterns: [(Int, Int)] = [(0, 15), (3, 15), (7, 15), (11, 15), (15, 15), (0, 10), (10, 10)]
        for (correct, total) in patterns {
            var scores: [Subtest: SubtestScore] = [:]
            for sub in Subtest.allCases {
                let count = sub == .pc ? total : 15
                scores[sub] = SubtestScore(subtest: sub, correct: min(correct, count), total: count,
                                           seconds: 60, averageDifficulty: 2)
            }
            let afqt = Scoring.afqtPercentile(scores)
            expect(afqt >= 1 && afqt <= 99, "AFQT \(afqt) out of range for \(correct)/\(total)")
            for branch in Branch.allCases {
                let lines = Scoring.lineScores(branch: branch, scores: scores)
                expect(!lines.isEmpty, "\(branch.shortName) produced no line scores")
                for line in lines {
                    if let value = line.value {
                        expect(value >= 0, "\(branch.shortName) \(line.name) went negative: \(value)")
                    }
                }
            }
        }

        // A perfect run must beat a blank one.
        var perfect: [Subtest: SubtestScore] = [:]
        var blank: [Subtest: SubtestScore] = [:]
        for sub in Subtest.allCases {
            perfect[sub] = SubtestScore(subtest: sub, correct: 15, total: 15, seconds: 60, averageDifficulty: 2)
            blank[sub] = SubtestScore(subtest: sub, correct: 0, total: 15, seconds: 60, averageDifficulty: 2)
        }
        expect(Scoring.afqtPercentile(perfect) > Scoring.afqtPercentile(blank),
               "perfect score does not beat a blank one")

        // Build a full form, walk it on a perfect run, and score it.
        let form = TestEngine.fullForm(store: store, progress: StudyProgress())
        expect(form.questionCount == 135, "full form has \(form.questionCount) items, expected 135")
        expect(form.sections.count == 10, "full form has \(form.sections.count) sections")
        expect(form.isAdaptive, "full form is not adaptive")
        let perfectSession = TestSession(form: form)
        var answered = 0
        while let question = perfectSession.question, answered < 135 {
            perfectSession.answer(question.answer)
            answered += 1
            perfectSession.next()
        }
        let report = perfectSession.finish()
        expect(report.totalQuestions == 135, "perfect full run scored \(report.totalQuestions) questions")
        expect(report.totalCorrect == 135, "perfect full run scored \(report.totalCorrect) correct")

        // Every item needs a stable position on both scales, and the bands
        // must stay ordered on the 200-level test scale.
        for (sub, pool) in store.bank {
            for question in pool {
                let drill = DifficultyScale.drillLevel(for: question)
                let test = DifficultyScale.testLevel(for: question)
                expect((1...DifficultyScale.drillLevels).contains(drill),
                       "\(question.id) drill level \(drill) is outside 1...100")
                expect((1...DifficultyScale.testLevels).contains(test),
                       "\(question.id) test level \(test) is outside 1...200")
            }
            let bandOne = pool.filter { $0.difficulty == 1 }.map { DifficultyScale.testLevel(for: $0) }
            let bandFour = pool.filter { $0.difficulty == 4 }.map { DifficultyScale.testLevel(for: $0) }
            if let easy = bandOne.max(), let hard = bandFour.min() {
                expect(hard > easy, "\(sub.abbr) test levels do not separate band 1 from band 4")
            }
        }

        // Adaptive staircase: correct answers climb two levels, a miss drops
        // two and holds there until the next correct answer.
        let adaptive = TestSession(form: TestEngine.fullForm(store: store, progress: StudyProgress()))
        expect(adaptive.level == DifficultyScale.testStart,
               "adaptive test starts at level \(adaptive.level)")
        for _ in 0..<5 {
            guard let question = adaptive.question else { break }
            adaptive.answer(question.answer)
            adaptive.next()
        }
        let climbed = DifficultyScale.testStart + 5 * DifficultyScale.testStep
        expect(abs(adaptive.level - climbed) < 0.001,
               "five correct answers reached level \(adaptive.level)")
        if let question = adaptive.question { adaptive.answer((question.answer + 1) % 4) }
        let dropped = climbed - DifficultyScale.testStep
        expect(abs(adaptive.level - dropped) < 0.001,
               "a miss dropped to level \(adaptive.level)")
        adaptive.next()
        if let question = adaptive.question { adaptive.answer((question.answer + 1) % 4) }
        expect(abs(adaptive.level - dropped) < 0.001,
               "a second miss kept dropping to level \(adaptive.level)")
        adaptive.next()
        if let question = adaptive.question { adaptive.answer(question.answer) }
        expect(abs(adaptive.level - climbed) < 0.001,
               "a correct answer left the level at \(adaptive.level)")

        // A perfect run has to reach the top of the 200-level scale, not stop
        // after a handful of items, and it has to serve the top band.
        expect(abs(perfectSession.level - Double(DifficultyScale.testTop)) < 0.001,
               "perfect run ended at level \(perfectSession.level)")
        expect(perfectSession.served.flatMap { $0 }.contains { $0.difficulty == 4 },
               "perfect run never served a band-4 item")
        expect(perfectSession.served.flatMap { $0 }.allSatisfy {
            (1...DifficultyScale.testLevels).contains(DifficultyScale.testLevel(for: $0))
        }, "a served test item sits outside the 1...200 scale")

        // A weak run has to reach the floor, and the floor has to serve band-1
        // items. Starting at 100 with a hold could never leave 99.
        let weakSession = TestSession(form: TestEngine.fullForm(store: store, progress: StudyProgress()))
        expect(weakSession.question?.difficulty == 1,
               "level 1 served band \(weakSession.question?.difficulty ?? -1)")
        var weakAnswered = 0
        while let question = weakSession.question, weakAnswered < 135 {
            weakSession.answer((question.answer + 1) % 4)
            weakAnswered += 1
            weakSession.next()
        }
        expect(abs(weakSession.level - Double(DifficultyScale.testFloor)) < 0.001,
               "all-wrong run ended at level \(weakSession.level)")
        expect(weakSession.served.flatMap { $0 }.contains { $0.difficulty == 1 },
               "all-wrong run never served a band-1 item")

        // Once a section has used its top items, the header has to know it and
        // say the hardest ones are left rather than pretending the target held.
        let noteSession = TestSession(form: TestEngine.fullForm(store: store, progress: StudyProgress()))
        for _ in 0..<135 {
            guard let question = noteSession.question else { break }
            noteSession.answer(question.answer)
            noteSession.next()
        }
        var sawHardestLeft = false
        for _ in 0..<12 {
            if noteSession.isBelowTarget && !noteSession.hasHarderLeft {
                sawHardestLeft = true
                break
            }
            guard let question = noteSession.question else { break }
            noteSession.answer(question.answer)
            noteSession.next()
        }
        expect(sawHardestLeft, "the hardest-left note never became reachable")

        // Harder served items must raise the estimate, not lower it.
        let easier = SubtestScore(subtest: .ar, correct: 10, total: 15, seconds: 60, averageDifficulty: 2)
        let harder = SubtestScore(subtest: .ar, correct: 10, total: 15, seconds: 60, averageDifficulty: 3.5)
        expect(harder.standard > easier.standard,
               "harder items did not raise the standard score (\(harder.standard) vs \(easier.standard))")
        let blankEasy = SubtestScore(subtest: .ar, correct: 0, total: 15, seconds: 60, averageDifficulty: 1)
        let blankHard = SubtestScore(subtest: .ar, correct: 0, total: 15, seconds: 60, averageDifficulty: 4)
        expect(blankHard.standard == blankEasy.standard,
               "a blank hard test scored \(blankHard.standard) against a blank easy one at \(blankEasy.standard)")

        // Correcting a mistaken answer has to lift the level back, since the
        // full test lets you change a selection before submitting.
        if let question = adaptive.question {
            let settled = adaptive.level
            adaptive.answer((question.answer + 1) % 4)
            expect(adaptive.level == settled - DifficultyScale.testStep,
                   "changing a right answer to a miss left level \(adaptive.level)")
            adaptive.answer(question.answer)
            expect(adaptive.level == settled, "correcting a miss left level \(adaptive.level), expected \(settled)")
        }
        expect(report.afqt >= 1 && report.afqt <= 99, "simulated form AFQT out of range")
        expect(report.scores.count == 10, "simulated form scored \(report.scores.count) subtests")

        // State data.
        expect(store.states.states.count >= 50, "only \(store.states.states.count) states loaded")
        expect(Set(store.states.states.map(\.code)).count == store.states.states.count,
               "duplicate state codes")

        // Assembling Objects needs one asymmetric piece per item, and all four
        // answer pictures must actually differ. A mirrored square or a rotated
        // rhombus is the same drawing, which would put two identical choices on
        // screen and mark one of them wrong.
        let symmetricShapes: Set<String> = ["square", "circle"]
        for question in store.bank[.ao] ?? [] {
            guard let figure = question.figure else {
                expectationFailures.append("\(question.id) has no figure")
                continue
            }
            expect(figure.pieces.count == 2, "\(question.id) does not have two pieces")
            expect(figure.pieces.contains { !symmetricShapes.contains($0.shape) },
                   "\(question.id) uses only symmetric pieces, so its distractors are ambiguous")
            let variants = AOVariants.options(for: figure)
            expect(variants.count == 4, "\(question.id) generated \(variants.count) answer pictures")
            expect(Set(variants.map { AOVariants.signature($0) }).count == variants.count,
                   "\(question.id) has two identical answer pictures")
        }

        // No single answer position may dominate a bank, or the test is guessable.
        for (sub, pool) in store.bank where pool.count >= 8 {
            for index in 0..<4 {
                let share = Double(pool.filter { $0.answer == index }.count) / Double(pool.count)
                expect(share <= 0.4, "\(sub.abbr) puts \(Int(share * 100))% of answers at position \(index)")
            }
        }

        // Published composites: Navy GT is VE + AR, Coast Guard ET is MK + EI + GS.
        var known: [Subtest: SubtestScore] = [:]
        for sub in Subtest.allCases {
            known[sub] = SubtestScore(subtest: sub, correct: 10, total: 15, seconds: 60, averageDifficulty: 2)
        }
        let ve = Scoring.verbalExpression(known)
        let navyGT = Scoring.lineScores(branch: .navy, scores: known).first { $0.name == "GT" }?.value
        expect(navyGT == ve + (known[.ar]?.standard ?? 0), "Navy GT is not VE + AR: \(navyGT ?? -1)")
        let et = Scoring.lineScores(branch: .coastGuard, scores: known).first { $0.name == "ET" }?.value
        let etRaw = (known[.mk]?.standard ?? 0) + (known[.ei]?.standard ?? 0) + (known[.gs]?.standard ?? 0)
        expect(et == etRaw, "Coast Guard ET is not MK + EI + GS: \(et ?? -1)")

        // Every lesson must teach in plain English and carry a diagram.
        let visualKinds: Set<String> = ["fraction", "percentBar", "numberLine", "rightTriangle", "circle",
                                        "lever", "pulley", "gear", "circuit", "incline", "hydraulic", "wave",
                                        "atom", "cell", "scale", "areaGrid", "angles", "balance"]
        for lesson in store.lessons.values {
            expect((lesson.plainEnglish?.count ?? 0) >= 60, "\(lesson.id) has no plain-English explanation")
            expect(!(lesson.analogy ?? "").isEmpty, "\(lesson.id) has no analogy")
            expect(lesson.visual != nil, "\(lesson.id) has no diagram")
            if let kind = lesson.visual?.kind {
                expect(visualKinds.contains(kind), "\(lesson.id) uses unknown diagram kind \(kind)")
            }
            expect((lesson.commonMistakes?.count ?? 0) >= 2, "\(lesson.id) lists fewer than two common mistakes")
        }

        // The job catalogue must load and use only composites the app can compute.
        let allowedComposites: [String: Set<String>] = [
            "army": ["GT"],
            "navy": ["GT", "EL", "BEE", "ENG", "MEC", "MEC2", "NUC", "OPS", "HM", "ADM"],
            "airForce": ["M", "A", "G", "E"],
            "spaceForce": ["M", "A", "G", "E"],
            "marines": ["GT", "MM", "EL", "CL"],
            "coastGuard": ["BM/ME", "ET", "CS", "OCS"]
        ]
        expect(store.jobs.jobs.count >= 60, "only \(store.jobs.jobs.count) jobs loaded")
        var jobIDs = Set<String>()
        for job in store.jobs.jobs {
            expect(jobIDs.insert(job.id).inserted, "duplicate job id \(job.id)")
            expect(!job.requirementText.isEmpty, "\(job.id) has no requirement text")
            expect(job.sourceURL.hasPrefix("http"), "\(job.id) has no source link")
            let allowed = allowedComposites[job.branch]
            expect(allowed != nil, "\(job.id) uses unknown branch \(job.branch)")
            for requirement in job.requirements {
                expect(allowed?.contains(requirement.composite) ?? false,
                       "\(job.id) uses \(requirement.composite), which the app cannot compute for \(job.branch)")
                expect(requirement.minimum > 0, "\(job.id) has a non-positive minimum")
            }
        }
        for branch in Branch.allCases {
            let jobs = JobMatcher.catalog(for: branch, in: store.jobs)
            expect(!jobs.isEmpty, "\(branch.shortName) has no jobs to show")
        }

        // The personalised class must build and point only at real lessons.
        let plan = Planner.make(progress: StudyProgress(), content: store, branch: .army)
        expect(plan.tasks.count >= 3, "planner produced \(plan.tasks.count) tasks")
        expect(plan.tasks.allSatisfy { $0.lessonID == nil || store.lessons[$0.lessonID!] != nil },
               "planner referenced a missing lesson")
        expect(plan.totalMinutes > 0, "planner produced a zero-minute class")

        // A perfect run must qualify for at least one Army job.
        var perfectScores: [Subtest: SubtestScore] = [:]
        for sub in Subtest.allCases {
            perfectScores[sub] = SubtestScore(subtest: sub, correct: 15, total: 15, seconds: 60, averageDifficulty: 2)
        }
        let armyMatches = JobMatcher.matches(branch: .army, scores: perfectScores, file: store.jobs)
        expect(armyMatches.contains { $0.status == .qualified }, "no Army job qualified on a perfect run")
        let emptyScores = Dictionary(uniqueKeysWithValues: Subtest.allCases.map { sub in
            (sub, SubtestScore(subtest: sub, correct: 0, total: 15, seconds: 60, averageDifficulty: 2))
        })
        let blankMatches = JobMatcher.matches(branch: .army, scores: emptyScores, file: store.jobs)
        let perfectCount = armyMatches.filter { $0.status == .qualified }.count
        let blankCount = blankMatches.filter { $0.status == .qualified }.count
        expect(perfectCount > blankCount, "perfect and blank scores qualify the same number of jobs")

        // Each branch repaints the app, so the palette has to stay distinct and
        // legible against the dark surface.
        func luminance(_ c: (r: Double, g: Double, b: Double)) -> Double {
            func channel(_ v: Double) -> Double { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
            return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b)
        }
        let surface = (r: 0.043, g: 0.055, b: 0.086)
        let branchColours = Branch.allCases.map { ($0, $0.accentRGB) }
        expect(Set(branchColours.map { "\($0.1.r)/\($0.1.g)/\($0.1.b)" }).count == Branch.allCases.count,
               "two branches share an accent colour")
        for (branch, colour) in branchColours {
            let contrast = (luminance(colour) + 0.05) / (luminance(surface) + 0.05)
            expect(contrast >= 3,
                   "\(branch.shortName) accent contrast is \(String(format: "%.2f", contrast)):1, below 3:1")
        }

        let totalItems = store.bank.values.reduce(0) { $0 + $1.count }
        let totalLessons = store.lessons.count
        print("ASVABPrep self-check")
        print("  subtests: \(store.subtests.count)")
        print("  lessons: \(totalLessons)")
        print("  practice items: \(totalItems)")
        print("  states: \(store.states.states.count)")
        print("  jobs: \(store.jobs.jobs.count)")
        print("  simulated AFQT: \(report.afqt) (category \(report.category))")
        print("  assertions: \(checks)")

        if failures.isEmpty && expectationFailures.isEmpty {
            print("  result: PASS")
            return 0
        }
        print("  result: FAIL")
        for failure in failures + expectationFailures {
            print("  - \(failure)")
        }
        return 1
    }
}
