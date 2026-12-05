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

            // Every drill is adaptive: twelve items, starting at step 1 and
            // moving one step per answer. The form itself carries no level.
            let drill = TestEngine.drill(store: store, subtest: sub, progress: StudyProgress())
            expect(drill.isAdaptive, "\(sub.abbr) drill is not adaptive")
            expect(drill.sections.count == 1, "\(sub.abbr) drill has \(drill.sections.count) sections")
            let planned = min(12, pool.count)
            expect(drill.sections.first?.plannedCount == planned,
                   "\(sub.abbr) drill plans \(drill.sections.first?.plannedCount ?? -1) items, expected \(planned)")
            let drillSession = TestSession(form: drill)
            expect(drillSession.level == DifficultyScale.start,
                   "\(sub.abbr) drill starts at level \(drillSession.level)")
            let easiestBand = pool.map(\.difficulty).min() ?? 1
            expect(drillSession.question?.difficulty == easiestBand,
                   "\(sub.abbr) drill opens with band \(drillSession.question?.difficulty ?? -1), expected \(easiestBand)")
            var drillIDs = Set<String>()
            var drillServed = 0
            while let question = drillSession.question, drillServed < planned {
                expect(drillIDs.insert(question.id).inserted,
                       "\(sub.abbr) drill repeats \(question.id)")
                expect((1...DifficultyScale.levels).contains(DifficultyScale.level(for: question)),
                       "\(sub.abbr) drill item is outside the hidden scale")
                drillSession.answer(question.answer)
                drillSession.next()
                drillServed += 1
            }
            expect(drillServed == planned, "\(sub.abbr) drill served \(drillServed) items")
            expect(drillIDs.count == planned, "\(sub.abbr) drill has \(drillIDs.count) unique ids")
            expect(drillSession.level == min(Double(1 + planned), DifficultyScale.top),
                   "\(sub.abbr) perfect drill ended at level \(drillSession.level)")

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

        // A drill follows the same one-step rule as a test: a right answer
        // lifts the level and a wrong one lowers it.
        let drillDown = TestSession(form: TestEngine.drill(store: store, subtest: .ar,
                                                           progress: StudyProgress()))
        if let question = drillDown.question {
            drillDown.answer(question.answer)
            expect(drillDown.level == DifficultyScale.start + DifficultyScale.step,
                   "drill right answer left level at \(drillDown.level)")
            drillDown.answer((question.answer + 1) % 4)
            expect(drillDown.level == DifficultyScale.start,
                   "drill wrong answer left level at \(drillDown.level)")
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

        // Every item has one stable position on the hidden ladder, and the
        // bands stay ordered.
        for (sub, pool) in store.bank {
            for question in pool {
                let level = DifficultyScale.level(for: question)
                expect((1...DifficultyScale.levels).contains(level),
                       "\(question.id) level \(level) is outside 1...\(DifficultyScale.levels)")
            }
            let bandOne = pool.filter { $0.difficulty == 1 }.map { DifficultyScale.level(for: $0) }
            let bandFour = pool.filter { $0.difficulty == 4 }.map { DifficultyScale.level(for: $0) }
            if let easy = bandOne.max(), let hard = bandFour.min() {
                expect(hard > easy, "\(sub.abbr) levels do not separate band 1 from band 4")
            }
        }

        // Adaptive staircase: start at 1, add one for a correct answer,
        // subtract one for a miss, with no hold and a floor of 1.
        let adaptive = TestSession(form: TestEngine.fullForm(store: store, progress: StudyProgress()))
        expect(adaptive.level == DifficultyScale.start,
               "adaptive test starts at level \(adaptive.level)")
        for _ in 0..<5 {
            guard let question = adaptive.question else { break }
            adaptive.answer(question.answer)
            adaptive.next()
        }
        let climbed = DifficultyScale.start + 5 * DifficultyScale.step
        expect(abs(adaptive.level - climbed) < 0.001,
               "five correct answers reached level \(adaptive.level)")
        if let question = adaptive.question {
            adaptive.answer((question.answer + 1) % 4)
            expect(abs(adaptive.level - (climbed - DifficultyScale.step)) < 0.001,
                   "a miss dropped to level \(adaptive.level)")
            adaptive.next()
        }
        if let question = adaptive.question {
            adaptive.answer((question.answer + 1) % 4)
            expect(abs(adaptive.level - (climbed - 2 * DifficultyScale.step)) < 0.001,
                   "a second miss kept dropping to level \(adaptive.level)")
            adaptive.next()
        }
        if let question = adaptive.question {
            adaptive.answer(question.answer)
            expect(abs(adaptive.level - (climbed - DifficultyScale.step)) < 0.001,
                   "a correct answer left the level at \(adaptive.level)")
        }

        // Each subtest is a fresh start: after answering part of the first
        // section, advancing resets the hidden level to 1.
        let resetSession = TestSession(form: TestEngine.fullForm(store: store, progress: StudyProgress()))
        for _ in 0..<5 {
            guard let question = resetSession.question else { break }
            resetSession.answer(question.answer)
            resetSession.next()
        }
        expect(resetSession.level == DifficultyScale.start + 5 * DifficultyScale.step,
               "first section reached level \(resetSession.level)")
        resetSession.advanceSection()
        expect(resetSession.level == DifficultyScale.start,
               "second subtest did not start at level 1")
        expect(resetSession.question?.difficulty == 1,
               "second subtest opened with band \(resetSession.question?.difficulty ?? -1)")

        // Every subtest in the full form resets, not only the second.
        let everySection = TestSession(form: form)
        for index in form.sections.indices {
            if index > 0 { everySection.advanceSection() }
            expect(everySection.level == DifficultyScale.start,
                   "subtest \(index + 1) started at level \(everySection.level)")
        }

        // Answering out of grid order must apply the steps in the order the
        // questions were answered, not the order they were served.
        let jumpSession = TestSession(form: form)
        jumpSession.go(to: 1)
        if let question = jumpSession.question {
            jumpSession.answer((question.answer + 1) % 4)
        }
        jumpSession.go(to: 0)
        if let question = jumpSession.question {
            jumpSession.answer(question.answer)
        }
        expect(jumpSession.level == DifficultyScale.start + DifficultyScale.step,
               "out-of-order answers left level \(jumpSession.level)")

        // The AFQT test is adaptive too, and its first subtest starts at 1.
        let afqtForm = TestEngine.afqtForm(store: store, progress: StudyProgress())
        expect(afqtForm.isAdaptive, "AFQT form is not adaptive")
        expect(afqtForm.sections.count == 4, "AFQT form has \(afqtForm.sections.count) sections")
        let afqtSession = TestSession(form: afqtForm)
        expect(afqtSession.level == DifficultyScale.start,
               "AFQT starts at level \(afqtSession.level)")
        if let question = afqtSession.question {
            afqtSession.answer(question.answer)
            expect(afqtSession.level == DifficultyScale.start + DifficultyScale.step,
                   "AFQT correct answer left level at \(afqtSession.level)")
        }

        // A perfect run has to keep moving up and reach the top of the ladder.
        let lastPlanned = form.sections.last?.plannedCount ?? 0
        expect(perfectSession.level == min(Double(1 + lastPlanned), DifficultyScale.top),
               "perfect run ended at level \(perfectSession.level)")
        expect(perfectSession.served.flatMap { $0 }.allSatisfy {
            (1...DifficultyScale.levels).contains(DifficultyScale.level(for: $0))
        }, "a served test item sits outside the hidden scale")
        let perfectLevels = perfectSession.served.flatMap { $0 }.map { DifficultyScale.level(for: $0) }
        expect((perfectLevels.max() ?? 0) > (perfectLevels.min() ?? 0),
               "perfect run never moved up the ladder")

        // A weak run has to stay at the floor.
        let weakSession = TestSession(form: TestEngine.fullForm(store: store, progress: StudyProgress()))
        expect(weakSession.question?.difficulty == 1,
               "level 1 served band \(weakSession.question?.difficulty ?? -1)")
        var weakAnswered = 0
        while let question = weakSession.question, weakAnswered < 135 {
            weakSession.answer((question.answer + 1) % 4)
            weakAnswered += 1
            weakSession.next()
        }
        expect(abs(weakSession.level - DifficultyScale.floor) < 0.001,
               "all-wrong run ended at level \(weakSession.level)")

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
            expect(adaptive.level == settled - 2 * DifficultyScale.step,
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
