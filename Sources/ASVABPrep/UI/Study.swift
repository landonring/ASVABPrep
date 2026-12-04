import SwiftUI

struct StudyView: View {
    @ObservedObject var store: Store
    let content: ContentStore
    let openLesson: (Lesson) -> Void

    @State private var selected: Subtest = .ar

    var body: some View {
        HStack(spacing: 0) {
            subtestList
            Rectangle().fill(Theme.stroke).frame(width: 1)
            lessonList
        }
        .background(Theme.background)
    }

    private var subtestList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                Text("SUBTESTS")
                    .font(.system(size: 9.5, weight: .semibold))
                    .tracking(0.6)
                    .foregroundStyle(Theme.secondary)
                    .padding(.horizontal, 10)
                    .padding(.bottom, 6)

                ForEach(content.subtests) { info in
                    let sub = Subtest(rawValue: info.id) ?? .ar
                    let lessons = content.lessons(for: sub)
                    let done = lessons.filter { store.progress.completedLessons.contains($0.id) }.count
                    Button {
                        selected = sub
                    } label: {
                        HStack(spacing: 10) {
                            SubtestChip(info: info, tint: selected == sub ? Theme.accent : Theme.secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(info.name)
                                    .font(.system(size: 12, weight: selected == sub ? .semibold : .regular))
                                    .foregroundStyle(selected == sub ? Theme.text : Theme.text.opacity(0.8))
                                    .lineLimit(1)
                                Text("\(done)/\(lessons.count) lessons · \(info.count) items, \(info.minutes) min")
                                    .font(.system(size: 9.5))
                                    .foregroundStyle(Theme.secondary)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(selected == sub ? Theme.panelRaised : .clear)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(10)
        }
        .frame(width: 300)
    }

    private var lessonList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let info = content.info(selected) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 10) {
                            SubtestChip(info: info)
                            Text(info.name)
                                .font(.system(size: 22, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.text)
                        }
                        Text(info.blurb)
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.secondary)
                        HStack(spacing: 14) {
                            Label("\(info.count) items", systemImage: "list.number")
                            Label("\(info.minutes) minutes", systemImage: "clock")
                            if info.afqt {
                                Label("Counts toward AFQT", systemImage: "star")
                            }
                        }
                        .font(.system(size: 10.5))
                        .foregroundStyle(Theme.secondary)
                        .padding(.top, 2)
                    }
                }

                ForEach(content.lessons(for: selected)) { lesson in
                    lessonCard(lesson)
                }
            }
            .padding(24)
        }
    }

    private func lessonCard(_ lesson: Lesson) -> some View {
        let done = store.progress.completedLessons.contains(lesson.id)
        let score = store.progress.lessonCorrect[lesson.id]
        return Button {
            openLesson(lesson)
        } label: {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 8) {
                    Text(lesson.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    Spacer()
                    if done {
                        Tag(text: "DONE", color: Theme.success)
                    }
                    if let score {
                        Text("\(score)/4 checks")
                            .font(.system(size: 10, design: .rounded))
                            .foregroundStyle(Theme.secondary)
                    }
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Theme.secondary)
                }
                Text(lesson.summary)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
                HStack(spacing: 8) {
                    ForEach(Array(lesson.sections.prefix(3).enumerated()), id: \.offset) { _, section in
                        Text(section.heading)
                            .font(.system(size: 9.5))
                            .foregroundStyle(Theme.secondary.opacity(0.85))
                            .lineLimit(1)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(Theme.panelRaised.opacity(0.6))
                            )
                    }
                    Text("\(lesson.minutes) min")
                        .font(.system(size: 9.5, design: .rounded))
                        .foregroundStyle(Theme.secondary.opacity(0.8))
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.panel))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Lesson reader

struct LessonReader: View {
    let lesson: Lesson
    @ObservedObject var store: Store
    let content: ContentStore
    let onClose: () -> Void

    @State private var checksDone = 0
    @State private var checksCorrect = 0

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Button {
                        onClose()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 9, weight: .bold))
                            Text("Back")
                                .font(.system(size: 11.5, weight: .medium))
                        }
                        .foregroundStyle(Theme.text)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Theme.panelRaised))
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.cancelAction)
                    .help("Back to the app")

                    if let sub = lesson.subtest, let info = content.info(sub) {
                        SubtestChip(info: info)
                    }
                    Text(lesson.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    Spacer()
                    Text(lesson.id)
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(Theme.secondary.opacity(0.7))
                    Text("\(lesson.minutes) min read")
                        .font(.system(size: 10.5))
                        .foregroundStyle(Theme.secondary)
                }
                .padding(.leading, 78)
                .padding(.trailing, 20)
                .frame(height: 48)
                .background(Theme.panel.opacity(0.6))
                .background(WindowDragArea())
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Theme.stroke).frame(height: 1)
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(lesson.title)
                                .font(.system(size: 24, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.text)
                            Text(lesson.summary)
                                .font(.system(size: 12.5))
                                .foregroundStyle(Theme.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        if let plain = lesson.plainEnglish {
                            HStack(alignment: .top, spacing: 16) {
                                VStack(alignment: .leading, spacing: 9) {
                                    Text("IN PLAIN ENGLISH")
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .tracking(0.7)
                                        .foregroundStyle(Theme.accent)
                                    Text(plain)
                                        .font(.system(size: 14))
                                        .lineSpacing(5)
                                        .foregroundStyle(Theme.text)
                                        .fixedSize(horizontal: false, vertical: true)
                                    if let analogy = lesson.analogy {
                                        HStack(alignment: .top, spacing: 7) {
                                            Image(systemName: "lightbulb")
                                                .font(.system(size: 11))
                                                .foregroundStyle(Theme.gold)
                                            Text(analogy)
                                                .font(.system(size: 12))
                                                .italic()
                                                .foregroundStyle(Theme.secondary)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                }
                                Spacer(minLength: 0)
                                if let visual = lesson.visual {
                                    LessonDiagram(spec: visual)
                                        .frame(width: 330)
                                }
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Theme.panel))
                            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(Theme.accent.opacity(0.25), lineWidth: 1))
                        }

                        ForEach(Array(lesson.sections.enumerated()), id: \.offset) { index, section in
                            VStack(alignment: .leading, spacing: 7) {
                                HStack(spacing: 8) {
                                    Text("\(index + 1)")
                                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                        .foregroundStyle(Theme.accent)
                                        .frame(width: 17, height: 17)
                                        .background(Circle().fill(Theme.accentSoft))
                                    Text(section.heading)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Theme.text)
                                }
                                Text(section.body)
                                    .font(.system(size: 12.5))
                                    .lineSpacing(4)
                                    .foregroundStyle(Theme.text.opacity(0.88))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        if !lesson.keyFacts.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("KEY FACTS")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .tracking(0.7)
                                    .foregroundStyle(Theme.gold)
                                BulletList(items: lesson.keyFacts, tint: Theme.gold)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.gold.opacity(0.07)))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.gold.opacity(0.22), lineWidth: 1))
                        }

                        if let formula = lesson.formula, !formula.isEmpty {
                            HStack(spacing: 10) {
                                Image(systemName: "function")
                                    .foregroundStyle(Theme.accent)
                                Text(formula)
                                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                                    .foregroundStyle(Theme.text)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.panel))
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Text("WORKED EXAMPLE")
                                .font(.system(size: 9.5, weight: .semibold))
                                .tracking(0.7)
                                .foregroundStyle(Theme.accent)
                            Text(lesson.example.prompt)
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(Theme.text)
                                .fixedSize(horizontal: false, vertical: true)
                            ForEach(Array(lesson.example.steps.enumerated()), id: \.offset) { i, step in
                                HStack(alignment: .top, spacing: 8) {
                                    Text("\(i + 1).")
                                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Theme.accent)
                                    Text(step)
                                        .font(.system(size: 12))
                                        .foregroundStyle(Theme.text.opacity(0.85))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            Text(lesson.example.answer)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(Theme.success)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.panel))

                        if let mistakes = lesson.commonMistakes, !mistakes.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 7) {
                                    Image(systemName: "exclamationmark.triangle")
                                        .font(.system(size: 10))
                                        .foregroundStyle(Theme.danger)
                                    Text("WHAT TRIPS PEOPLE UP")
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .tracking(0.7)
                                        .foregroundStyle(Theme.danger)
                                }
                                BulletList(items: mistakes, tint: Theme.danger)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.danger.opacity(0.06)))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.danger.opacity(0.2), lineWidth: 1))
                        }

                        CheckQuiz(lesson: lesson, content: content) { correct, total in
                            checksCorrect = correct
                            checksDone = total
                            store.completeLesson(lesson, correct: correct, total: total)
                        }

                        if checksDone > 0 {
                            HStack(spacing: 8) {
                                Image(systemName: checksCorrect >= 3 ? "checkmark.seal.fill" : "arrow.clockwise.circle")
                                    .foregroundStyle(checksCorrect >= 3 ? Theme.success : Theme.warning)
                                Text("Lesson saved. \(checksCorrect) of \(checksDone) checks correct.")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(Theme.secondary)
                                Spacer()
                                Button("Back to the app") { onClose() }
                                    .buttonStyle(SecondaryButtonStyle())
                            }
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.panel))
                        }
                    }
                    .padding(24)
                    .frame(maxWidth: 960, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .onExitCommand { onClose() }
    }
}

struct CheckQuiz: View {
    let lesson: Lesson
    let content: ContentStore
    let onFinish: (Int, Int) -> Void

    @State private var index = 0
    @State private var selected: Int?
    @State private var revealed = false
    @State private var correctCount = 0

    private var questions: [Question] { content.checkQuestions(for: lesson) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("CHECK YOUR UNDERSTANDING")
                    .font(.system(size: 9.5, weight: .semibold))
                    .tracking(0.7)
                    .foregroundStyle(Theme.accent)
                Spacer()
                Text("\(min(index + 1, questions.count)) of \(questions.count)")
                    .font(.system(size: 10, design: .rounded))
                    .foregroundStyle(Theme.secondary)
            }

            if questions.isEmpty {
                Text("No checks for this lesson yet.")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondary)
            } else {
                let question = questions[index]
                Text(QuestionText.stem(question))
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: 7) {
                    ForEach(Array(question.choices.enumerated()), id: \.offset) { optionIndex, option in
                        Button {
                            guard !revealed else { return }
                            selected = optionIndex
                            revealed = true
                            if optionIndex == question.answer { correctCount += 1 }
                        } label: {
                            HStack(spacing: 9) {
                                Text(letter(optionIndex))
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundStyle(color(for: optionIndex, question: question))
                                    .frame(width: 18, height: 18)
                                    .background(Circle().fill(color(for: optionIndex, question: question).opacity(0.16)))
                                Text(option)
                                    .font(.system(size: 12))
                                    .foregroundStyle(Theme.text.opacity(0.9))
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                            }
                            .padding(9)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(background(for: optionIndex, question: question))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(border(for: optionIndex, question: question), lineWidth: 1)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                if revealed {
                    Text(question.explanation)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.panelRaised.opacity(0.5)))

                    HStack {
                        Spacer()
                        Button(index + 1 < questions.count ? "Next check" : "Finish checks") {
                            if index + 1 < questions.count {
                                index += 1
                                selected = nil
                                revealed = false
                            } else {
                                onFinish(correctCount, questions.count)
                                revealed = false
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private func letter(_ i: Int) -> String { ["A", "B", "C", "D"][min(i, 3)] }

    private func color(for option: Int, question: Question) -> Color {
        guard revealed else { return selected == option ? Theme.accent : Theme.secondary }
        if option == question.answer { return Theme.success }
        if option == selected { return Theme.danger }
        return Theme.secondary
    }

    private func background(for option: Int, question: Question) -> Color {
        guard revealed else { return selected == option ? Theme.accentSoft : Theme.panelRaised.opacity(0.4) }
        if option == question.answer { return Theme.success.opacity(0.12) }
        if option == selected { return Theme.danger.opacity(0.12) }
        return Theme.panelRaised.opacity(0.4)
    }

    private func border(for option: Int, question: Question) -> Color {
        guard revealed else { return Theme.stroke }
        if option == question.answer { return Theme.success.opacity(0.5) }
        if option == selected { return Theme.danger.opacity(0.5) }
        return Theme.stroke
    }
}
