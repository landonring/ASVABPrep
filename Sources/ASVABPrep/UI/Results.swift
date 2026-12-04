import SwiftUI

struct ResultsView: View {
    @ObservedObject var store: Store
    let content: ContentStore
    let openLesson: (Lesson) -> Void
    let openJobs: () -> Void

    @State private var selectedID: UUID?
    @State private var showMissed = false

    private var attempts: [Attempt] { store.progress.attempts }
    private var attempt: Attempt? {
        if let selectedID, let match = attempts.first(where: { $0.id == selectedID }) { return match }
        return attempts.first
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                if attempts.isEmpty {
                    EmptyHint(icon: "chart.bar", title: "No results yet",
                              message: "Take the AFQT focus test or a full practice test and your breakdown lands here.")
                        .panel()
                } else if let attempt {
                    scoreHeader(attempt)
                    HStack(alignment: .top, spacing: 16) {
                        breakdown(attempt)
                        lineScores(attempt)
                    }
                    studyNext(attempt)
                    jobsSection(attempt)
                    missedReview(attempt)
                    history
                }
            }
            .padding(24)
        }
        .background(Theme.background)
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Results")
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.text)
                Text("Every score here is an estimate from a published scoring model, not an official ASVAB result.")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondary)
            }
            Spacer()
            if let attempt, selectedID != nil {
                Text(attempt.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.secondary)
            }
        }
    }

    private func scoreHeader(_ attempt: Attempt) -> some View {
        let branch = store.profile.branch
        let passed = attempt.afqt >= branch.minimumAFQT
        return HStack(spacing: 22) {
            VStack(alignment: .leading, spacing: 2) {
                Text("AFQT estimate")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(0.6)
                    .foregroundStyle(Theme.secondary)
                Text("\(attempt.afqt)")
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .foregroundStyle(passed ? Theme.success : Theme.text)
                Text("Category \(attempt.category)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.secondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(attempt.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Text(passed
                     ? "At or above the \(branch.shortName) minimum of \(branch.minimumAFQT)."
                     : "\(branch.minimumAFQT - attempt.afqt) points below the \(branch.shortName) minimum of \(branch.minimumAFQT).")
                    .font(.system(size: 11.5))
                    .foregroundStyle(passed ? Theme.success : Theme.warning)
                HStack(spacing: 16) {
                    InfoRow(label: "Correct", value: totalCorrect(attempt), tint: Theme.text)
                    InfoRow(label: "Time", value: timeString(attempt), tint: Theme.text)
                    InfoRow(label: "Missed", value: "\(attempt.missed.count)", tint: Theme.text)
                }
                .frame(maxWidth: 330)
            }

            Spacer(minLength: 0)

            ProgressRing(value: min(Double(attempt.afqt) / Double(max(branch.minimumAFQT, 1)), 1),
                         size: 92, lineWidth: 8,
                         tint: passed ? Theme.success : Theme.accent,
                         caption: "of target")
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private func breakdown(_ attempt: Attempt) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            SectionHeading(title: "Subtest breakdown", subtitle: "Correct answers and estimated standard scores")
            ForEach(content.subtests) { info in
                let key = info.id
                let correct = attempt.snapshot.correct[key] ?? 0
                let total = attempt.snapshot.total[key] ?? info.count
                let percent = attempt.snapshot.percentCorrect[key] ?? 0
                let standard = attempt.snapshot.standard[key] ?? 50
                HStack(spacing: 10) {
                    SubtestChip(info: info, tint: info.afqt ? Theme.gold : Theme.accent)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(info.name)
                                .font(.system(size: 11.5))
                                .foregroundStyle(Theme.text.opacity(0.9))
                            if info.afqt {
                                Text("AFQT")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundStyle(Theme.gold)
                            }
                            Spacer()
                            Text("\(correct)/\(total)")
                                .font(.system(size: 10.5, design: .rounded))
                                .foregroundStyle(Theme.secondary)
                        }
                        ProgressBar(value: Double(percent) / 100,
                                    tint: percent >= 60 ? Theme.success : (percent >= 40 ? Theme.warning : Theme.danger),
                                    height: 4)
                    }
                    Text("\(standard)")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.secondary)
                        .frame(width: 26, alignment: .trailing)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private func lineScores(_ attempt: Attempt) -> some View {
        let branch = store.profile.branch
        var scores: [Subtest: SubtestScore] = [:]
        for info in content.subtests {
            guard let sub = Subtest(rawValue: info.id) else { continue }
            let total = attempt.snapshot.total[info.id] ?? info.count
            let correct = attempt.snapshot.correct[info.id] ?? 0
            scores[sub] = SubtestScore(subtest: sub, correct: correct, total: total,
                                       seconds: attempt.snapshot.seconds[info.id] ?? 0,
                                       averageDifficulty: 2)
        }
        let lines = Scoring.lineScores(branch: branch, scores: scores)
        return VStack(alignment: .leading, spacing: 9) {
            SectionHeading(title: "\(branch.shortName) line scores", subtitle: "Computed from your standard scores")
            ForEach(lines) { line in
                HStack(spacing: 8) {
                    Text(line.name)
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 44, alignment: .leading)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(line.detail)
                            .font(.system(size: 10.5))
                            .foregroundStyle(Theme.text.opacity(0.85))
                            .lineLimit(1)
                        if let note = line.note {
                            Text(note)
                                .font(.system(size: 9))
                                .foregroundStyle(Theme.secondary.opacity(0.8))
                                .lineLimit(2)
                        }
                    }
                    Spacer(minLength: 4)
                    if let minimum = line.minimum {
                        Text("min \(minimum)")
                            .font(.system(size: 9, design: .rounded))
                            .foregroundStyle(Theme.secondary)
                    }
                    Text(line.display)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(line.meetsMinimum == false ? Theme.warning : Theme.text)
                        .frame(width: 34, alignment: .trailing)
                }
            }
            SourceNote(text: "Composite formulas from officialasvab.com and the 1997 score scale report. Army and Marine composites are reported on a mean-100, SD-20 scale; Navy and Coast Guard values are raw sums; Air Force MAGE values are percentiles.")
        }
        .padding(16)
        .frame(width: 400, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private func studyNext(_ attempt: Attempt) -> some View {
        let weak = content.subtests
            .map { info -> (SubtestInfo, Int) in
                let total = max(attempt.snapshot.total[info.id] ?? info.count, 1)
                let correct = attempt.snapshot.correct[info.id] ?? 0
                return (info, Int(Double(correct) / Double(total) * 100))
            }
            .sorted { $0.1 < $1.1 }
            .prefix(3)

        return VStack(alignment: .leading, spacing: 10) {
            SectionHeading(title: "What to study next", subtitle: "Your three weakest subtests, with the lessons that cover them")
            HStack(alignment: .top, spacing: 12) {
                ForEach(Array(weak.enumerated()), id: \.offset) { _, item in
                    let info = item.0
                    let percent = item.1
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(spacing: 8) {
                            SubtestChip(info: info)
                            Text("\(percent)%")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(percent >= 60 ? Theme.success : Theme.warning)
                        }
                        if let sub = Subtest(rawValue: info.id) {
                            ForEach(content.lessons(for: sub)) { lesson in
                                Button {
                                    openLesson(lesson)
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(lesson.title)
                                            .font(.system(size: 10.5))
                                            .foregroundStyle(Theme.text.opacity(0.85))
                                            .lineLimit(1)
                                        Image(systemName: "arrow.up.right")
                                            .font(.system(size: 7, weight: .bold))
                                            .foregroundStyle(Theme.accent)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.panelRaised.opacity(0.5)))
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private func jobsSection(_ attempt: Attempt) -> some View {
        let matches = JobMatcher.matches(branch: store.profile.branch,
                                         scores: attempt.scores(content: content),
                                         file: content.jobs)
        let qualified = matches.filter { $0.status == .qualified }
        let close = matches.filter {
            if case .close = $0.status { return true }
            return false
        }
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeading(title: "\(store.profile.branch.shortName) jobs you qualify for",
                               subtitle: "\(qualified.count) of \(matches.count) published jobs, from this attempt's line scores")
                Spacer()
                Button("See all jobs") { openJobs() }
                    .buttonStyle(SecondaryButtonStyle())
            }
            if qualified.isEmpty {
                Text("Nothing qualified yet. You are closest to \(close.count) job\(close.count == 1 ? "" : "s"); the class above raises the line scores that unlock them.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(qualified.prefix(5)) { match in
                    JobRow(match: match, compact: true)
                }
            }
            SourceNote(text: "A qualifying score is a floor, not an offer. Requirements change and a recruiter confirms every job.")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private func missedReview(_ attempt: Attempt) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeading(title: "Review missed questions", subtitle: "\(attempt.missed.count) items to look over")
                Spacer()
                Button(showMissed ? "Hide" : "Show") { showMissed.toggle() }
                    .buttonStyle(SecondaryButtonStyle())
            }
            if showMissed {
                if attempt.missed.isEmpty {
                    Text("Nothing missed on this attempt.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.secondary)
                } else {
                    VStack(spacing: 10) {
                        ForEach(attempt.missed, id: \.self) { id in
                            if let question = content.questions[id] {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(QuestionText.stem(question))
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundStyle(Theme.text)
                                        .fixedSize(horizontal: false, vertical: true)
                                    if let options = question.options {
                                        Text("Correct answer: \(options[question.answer])")
                                            .font(.system(size: 11))
                                            .foregroundStyle(Theme.success)
                                    } else {
                                        Text("Correct answer: the assembly without a mirrored piece or gap.")
                                            .font(.system(size: 11))
                                            .foregroundStyle(Theme.success)
                                    }
                                    Text(question.explanation)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(Theme.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(11)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Theme.panelRaised.opacity(0.4)))
                            }
                        }
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeading(title: "Attempt history", subtitle: "Newest first")
            ForEach(attempts) { item in
                Button {
                    selectedID = item.id
                } label: {
                    HStack(spacing: 12) {
                        Text("\(item.afqt)")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.text)
                            .frame(width: 32, alignment: .leading)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.title)
                                .font(.system(size: 11.5))
                                .foregroundStyle(Theme.text)
                            Text(item.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.system(size: 9.5))
                                .foregroundStyle(Theme.secondary)
                        }
                        Spacer()
                        Text("Category \(item.category)")
                            .font(.system(size: 10))
                            .foregroundStyle(Theme.secondary)
                        Text(totalCorrect(item))
                            .font(.system(size: 10, design: .rounded))
                            .foregroundStyle(Theme.secondary)
                        if attempt?.id == item.id {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    .padding(9)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(attempt?.id == item.id ? Theme.panelRaised : Theme.panel)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private func totalCorrect(_ attempt: Attempt) -> String {
        let correct = attempt.snapshot.correct.values.reduce(0, +)
        let total = attempt.snapshot.total.values.reduce(0, +)
        return "\(correct)/\(total)"
    }

    private func timeString(_ attempt: Attempt) -> String {
        let seconds = attempt.snapshot.seconds.values.reduce(0, +)
        let minutes = seconds / 60
        return minutes >= 60 ? "\(minutes / 60)h \(minutes % 60)m" : "\(minutes)m"
    }
}
