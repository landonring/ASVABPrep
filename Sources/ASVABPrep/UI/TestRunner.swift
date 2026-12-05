import SwiftUI

struct TestRunner: View {
    @ObservedObject var session: TestSession
    let onFinish: (ScoreReport) -> Void
    let onCancel: () -> Void

    @State private var showGrid = false
    @State private var confirmSubmit = false
    @State private var confirmQuit = false
    @State private var revealed = false

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var question: Question? { session.question }
    private var isDrill: Bool { session.form.kind == .drill }

    private var headerDetail: String {
        if isDrill { return "Untimed · answers reviewed at the end" }
        if session.form.isAdaptive { return "Adaptive · a correct answer raises the level, a miss lowers it" }
        if session.form.kind == .afqt { return "Untimed · answers reviewed at the end" }
        return "Official time limit for this subtest"
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Rectangle().fill(Theme.stroke).frame(height: 1)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    questionCard
                    if revealed, isDrill, let question {
                        feedback(question)
                    }
                }
                .padding(24)
                .frame(maxWidth: 820)
                .frame(maxWidth: .infinity)
            }
            .overlay {
                if session.isPaused { pausedPanel }
            }
            Rectangle().fill(Theme.stroke).frame(height: 1)
            footer
        }
        .frame(minWidth: 780, minHeight: 620)
        .background(Theme.background)
        .onReceive(ticker) { _ in session.tick() }
        .onChange(of: session.sectionIndex) { _, _ in
            revealed = false
        }
        .onChange(of: session.questionIndex) { _, _ in
            revealed = false
        }
        .onChange(of: session.sectionExpired) { _, expired in
            guard expired else { return }
            if session.isLastSection {
                finish()
            } else {
                session.advanceSection()
            }
        }
        .confirmationDialog("Submit this section?", isPresented: $confirmSubmit) {
            Button("Submit and continue") {
                if session.isLastSection {
                    finish()
                } else {
                    session.advanceSection()
                }
            }
            Button("Keep working", role: .cancel) {}
        } message: {
            Text(unansweredMessage)
        }
        .confirmationDialog("Leave the test?", isPresented: $confirmQuit) {
            Button("Leave without saving", role: .destructive) { onCancel() }
            Button("Keep working", role: .cancel) {}
        } message: {
            Text("Your answers on this attempt will be discarded.")
        }
    }

    private var pausedPanel: some View {
        VStack(spacing: 12) {
            Image(systemName: "pause.circle.fill")
                .font(.system(size: 34))
                .foregroundStyle(Theme.gold)
            Text("Paused")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.text)
            Text("The clock is stopped. Take the break, then resume where you left off.")
                .font(.system(size: 11))
                .foregroundStyle(Theme.secondary)
            Button("Resume") { session.togglePause() }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background.opacity(0.95))
    }

    private var unansweredMessage: String {
        let left = session.sectionCount - session.answeredCount
        if left == 0 { return "Every question in this section is answered." }
        return "\(left) question\(left == 1 ? "" : "s") in this section are unanswered."
    }

    private var header: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Button {
                    confirmQuit = true
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.secondary)
                        .padding(7)
                        .background(Circle().fill(Theme.panelRaised))
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(session.form.title)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.text)
                        if !isDrill {
                            Text("· \(session.sectionIndex + 1) of \(session.form.sections.count)")
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.secondary)
                        }
                    }
                    Text(headerDetail)
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.secondary)
                }

                Spacer()

                if session.section.isTimed {
                    HStack(spacing: 6) {
                        Image(systemName: "timer")
                            .font(.system(size: 11))
                        Text(clockString(session.remaining))
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                    }
                    .foregroundStyle(session.remaining <= 60 ? Theme.danger : Theme.text)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(session.remaining <= 60 ? Theme.danger.opacity(0.14) : Theme.panel)
                    )
                }

                Button {
                    session.togglePause()
                } label: {
                    Image(systemName: session.isPaused ? "play.fill" : "pause.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(session.isPaused ? Theme.gold : Theme.secondary)
                        .padding(7)
                        .background(Circle().fill(Theme.panelRaised))
                }
                .buttonStyle(.plain)
                .help(session.isPaused ? "Resume the clock" : "Pause the clock")

                Button {
                    session.toggleFlag()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: question?.id == nil ? "flag" : (session.flagged.contains(question?.id ?? "") ? "flag.fill" : "flag"))
                            .font(.system(size: 10))
                        Text("Flag")
                            .font(.system(size: 11))
                    }
                    .foregroundStyle(Theme.warning)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Theme.warning.opacity(0.12))
                    )
                }
                .buttonStyle(.plain)

                Button {
                    showGrid.toggle()
                } label: {
                    Image(systemName: "square.grid.3x3")
                        .font(.system(size: 12))
                        .foregroundStyle(showGrid ? Theme.accent : Theme.secondary)
                        .padding(7)
                        .background(Circle().fill(Theme.panelRaised))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                Text(session.section.subtest.abbr)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.accent)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 4).fill(Theme.accentSoft))
                Text(ContentStore.shared.name(session.section.subtest))
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.secondary)
                if session.form.isAdaptive {
                    Tag(text: "LEVEL \(Int(session.level.rounded())) / \(DifficultyScale.testLevels)", color: Theme.gold)
                    if session.isBelowTarget && !session.hasHarderLeft
                        && session.questionIndex + 1 < session.sectionCount {
                        Text("hardest left in this section")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(Theme.warning)
                    }
                }
                Spacer()
                Text("\(session.answeredCount) of \(session.sectionCount) answered")
                    .font(.system(size: 10, design: .rounded))
                    .foregroundStyle(Theme.secondary)
                ProgressBar(value: Double(session.answeredCount) / Double(max(session.sectionCount, 1)),
                            tint: Theme.accent, height: 4)
                    .frame(width: 120)
            }

            if showGrid {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(30), spacing: 6), count: 15), spacing: 6) {
                    ForEach(0..<session.sectionCount, id: \.self) { index in
                        let item = session.servedQuestion(at: index)
                        let answered = item.flatMap { session.answers[$0.id] } != nil
                        let flagged = item.map { session.flagged.contains($0.id) } ?? false
                        Button {
                            session.go(to: index)
                        } label: {
                            Text("\(index + 1)")
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .foregroundStyle(index == session.questionIndex ? Color.black.opacity(0.85)
                                                 : (answered ? Theme.text : Theme.secondary))
                                .frame(width: 30, height: 24)
                                .background(
                                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                                        .fill(index == session.questionIndex ? Theme.accent
                                              : (answered ? Theme.panelRaised : Theme.panel))
                                )
                                .overlay(alignment: .topTrailing) {
                                    if flagged {
                                        Circle().fill(Theme.warning).frame(width: 5, height: 5).padding(2)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 2)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(Theme.panel.opacity(0.35))
    }

    @ViewBuilder
    private var questionCard: some View {
        if let question {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Text("Question \(session.questionIndex + 1)")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(0.5)
                        .foregroundStyle(Theme.secondary)
                    Tag(text: "LV \(displayedLevel(for: question))", color: bandColour(question.difficulty))
                    Spacer()
                    if session.flagged.contains(question.id) {
                        Text("Flagged for review")
                            .font(.system(size: 10))
                            .foregroundStyle(Theme.warning)
                    }
                }

                Text(QuestionText.stem(question))
                    .font(.system(size: 15, weight: .medium))
                    .lineSpacing(4)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)

                if question.isVisual, let spec = question.figure {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(Array(AOVariants.choices(for: question, spec: spec).enumerated()), id: \.offset) { index, pieces in
                            AOChoice(index: index, pieces: pieces,
                                     selected: session.answers[question.id] == index,
                                     revealed: revealed && isDrill,
                                     correct: index == question.answer) {
                                guard !(revealed && isDrill) else { return }
                                session.answer(index)
                            }
                        }
                    }
                    .padding(.top, 4)
                    Text("Answer with the drawing, not with the letter. The real subtest photographs real objects; these are drawn from the same join.")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.secondary.opacity(0.8))
                } else {
                    VStack(spacing: 8) {
                        ForEach(Array(question.choices.enumerated()), id: \.offset) { index, option in
                            optionRow(index: index, text: option, question: question)
                        }
                    }
                    .padding(.top, 2)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
        } else {
            EmptyHint(icon: "questionmark.circle", title: "No questions", message: "This section is empty.")
        }
    }

    private func optionRow(index: Int, text: String, question: Question) -> some View {
        let selected = session.answers[question.id] == index
        let showAnswer = revealed && isDrill
        let isCorrect = index == question.answer
        let tint: Color = showAnswer ? (isCorrect ? Theme.success : (selected ? Theme.danger : Theme.stroke))
                                     : (selected ? Theme.accent : Theme.stroke)
        return Button {
            guard !showAnswer else { return }
            session.answer(index)
        } label: {
            HStack(spacing: 11) {
                Text(["A", "B", "C", "D"][min(index, 3)])
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(selected || (showAnswer && isCorrect) ? Theme.accent : Theme.secondary)
                    .frame(width: 22, height: 22)
                    .background(
                        Circle().fill(selected || (showAnswer && isCorrect) ? Theme.accentSoft : Theme.panelRaised)
                    )
                Text(text)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.text.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if showAnswer && isCorrect {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Theme.success)
                }
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(selected ? Theme.accentSoft.opacity(0.6) : Theme.panelRaised.opacity(0.4))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(tint, lineWidth: selected ? 1.5 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func feedback(_ question: Question) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: session.answers[question.id] == question.answer ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(session.answers[question.id] == question.answer ? Theme.success : Theme.danger)
                Text(session.answers[question.id] == question.answer ? "Correct" : "Not quite")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.text)
            }
            Text(question.explanation)
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.panelRaised.opacity(0.5)))
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Button("Previous") {
                session.previous()
                revealed = false
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(session.questionIndex == 0)
            .opacity(session.questionIndex == 0 ? 0.5 : 1)

            Spacer()

            if isDrill {
                Button(revealed ? "Next" : "Reveal answer") {
                    if revealed {
                        if session.questionIndex + 1 < session.sectionCount {
                            session.next()
                        } else {
                            finish()
                        }
                    } else {
                        revealed = true
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
            } else if session.questionIndex + 1 < session.sectionCount {
                Button("Next question") {
                    session.next()
                }
                .buttonStyle(PrimaryButtonStyle())
            } else if session.isLastSection {
                Button("Finish test") {
                    confirmSubmit = true
                }
                .buttonStyle(PrimaryButtonStyle(tint: Theme.success))
            } else {
                Button("Next section") {
                    confirmSubmit = true
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Theme.panel.opacity(0.35))
    }

    private func finish() {
        onFinish(session.finish())
    }

    /// Drills show the item's 1...100 level; the adaptive test shows its
    /// 1...200 level. The badge above the question is the target, this is the
    /// item actually in front of you.
    private func displayedLevel(for question: Question) -> Int {
        isDrill ? DifficultyScale.drillLevel(for: question)
                : DifficultyScale.testLevel(for: question)
    }

    private func bandColour(_ band: Int) -> Color {
        switch band {
        case 1: return Theme.success
        case 2: return Theme.accent
        case 3: return Theme.gold
        default: return Theme.danger
        }
    }
}
