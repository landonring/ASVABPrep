import SwiftUI

struct DashboardView: View {
    @ObservedObject var store: Store
    let content: ContentStore
    let openLesson: (Lesson) -> Void
    let startPractice: () -> Void
    let startTest: (TestForm) -> Void
    let openResults: () -> Void
    let openJobs: () -> Void

    /// The class drill uses the same level as the Practice slider, stored in
    /// UserDefaults so either screen can change it.
    @AppStorage("drillLevel") private var drillLevelValue = 50.0

    private var drillLevel: Int { Int(drillLevelValue.rounded()) }

    private var branch: Branch { store.profile.branch }
    private var target: Int { branch.minimumAFQT }
    private var latest: Attempt? { store.progress.attempts.first }
    private var lessonTotal: Int { content.lessons.count }
    private var lessonDone: Int { store.progress.completedLessons.count }

    private var plan: StudyPlan {
        content.plan(progress: store.progress, branch: branch)
    }

    private var readiness: Double {
        guard let latest, target > 0 else { return 0 }
        return min(Double(latest.afqt) / Double(target), 1)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                HStack(alignment: .top, spacing: 16) {
                    readinessCard
                    VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            StatTile(label: "Lessons", value: "\(lessonDone)/\(lessonTotal)",
                                     note: "Completed", tint: Theme.text)
                            StatTile(label: "Best AFQT", value: store.progress.bestAFQT == 0 ? "—" : "\(store.progress.bestAFQT)",
                                     note: "Estimated", tint: Theme.gold)
                        }
                        HStack(spacing: 12) {
                            StatTile(label: "Practiced", value: "\(store.progress.attempts.count)",
                                     note: "Tests and drills taken", tint: Theme.text)
                            StatTile(label: "Target", value: "\(target)", note: "\(branch.shortName) minimum", tint: Theme.accent)
                        }
                    }
                }

                HStack(alignment: .top, spacing: 16) {
                    classCard
                    stateCard
                }

                branchCard
            }
            .padding(24)
        }
        .background(Theme.background)
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Prepare for the ASVAB")
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.text)
                Text("\(branch.name) · \(content.state(store.profile.stateCode)?.name ?? store.profile.stateCode)")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondary)
            }
            Spacer()
            Button("Start a practice test", action: startPractice)
                .buttonStyle(PrimaryButtonStyle())
        }
    }

    private var readinessCard: some View {
        HStack(spacing: 20) {
            ProgressRing(value: readiness, size: 118, lineWidth: 10,
                         tint: readiness >= 1 ? Theme.success : Theme.accent,
                         caption: "of target")
            VStack(alignment: .leading, spacing: 7) {
                Text("AFQT readiness")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.text)
                if let latest {
                    Text("\(latest.afqt)")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(latest.afqt >= target ? Theme.success : Theme.text)
                    Text(latest.afqt >= target
                         ? "At or above the \(branch.shortName) minimum of \(target)."
                         : "\(target - latest.afqt) points below the \(branch.shortName) minimum of \(target).")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("From \(latest.title), \(latest.date.formatted(date: .abbreviated, time: .shortened))")
                        .font(.system(size: 10.5))
                        .foregroundStyle(Theme.secondary.opacity(0.8))
                } else {
                    Text("Not scored yet")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.text)
                    Text("Take the AFQT focus test to see where you stand against your branch minimum.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text("Estimates only. The real ASVAB is scored by the military.")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.secondary.opacity(0.7))
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: 420, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1)
        )
    }

    private var classCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                SectionHeading(title: plan.headline, subtitle: plan.detail)
                Spacer()
                Button("Jobs") { openJobs() }
                    .buttonStyle(SecondaryButtonStyle())
            }
            if plan.isEmpty {
                EmptyHint(icon: "checkmark.seal", title: "Everything is done",
                          message: "Every lesson is complete and nothing is waiting. Take a test to refresh the class.")
            } else {
                ForEach(Array(plan.tasks.prefix(4).enumerated()), id: \.offset) { index, task in
                    HStack(spacing: 10) {
                        Text("\(index + 1)")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.accent)
                            .frame(width: 20, height: 20)
                            .background(Circle().fill(Theme.accentSoft))
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(task.kind.label)
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(task.kind == .drill ? Theme.gold : Theme.secondary)
                                Text(task.title)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(Theme.text)
                                    .lineLimit(1)
                                if task.kind == .drill {
                                    Text("LV \(drillLevel)")
                                        .font(.system(size: 8.5, weight: .bold, design: .rounded))
                                        .foregroundStyle(Theme.gold)
                                        .fixedSize()
                                        .layoutPriority(1)
                                }
                            }
                            Text(task.reason)
                                .font(.system(size: 10.5))
                                .foregroundStyle(Theme.secondary)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 6)
                        Text("\(task.minutes)m")
                            .font(.system(size: 9.5, design: .rounded))
                            .foregroundStyle(Theme.secondary)
                        Button("Start") { start(task) }
                            .buttonStyle(SecondaryButtonStyle())
                    }
                    .padding(9)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(Theme.panelRaised.opacity(0.45))
                    )
                }
                if plan.tasks.count > 4 {
                    Text("+ \(plan.tasks.count - 4) more step\(plan.tasks.count - 4 == 1 ? "" : "s") in the same order once these are done.")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.secondary)
                        .padding(.leading, 30)
                }
                HStack(spacing: 8) {
                    Image(systemName: "wand.and.stars")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.accent)
                    Text("Rebuilt from your last attempt and your lesson checks, so the order changes as you improve.")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.secondary)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private func start(_ task: PlanTask) {
        switch task.kind {
        case .lesson:
            if let id = task.lessonID, let lesson = content.lessons[id] { openLesson(lesson) }
        case .drill:
            startTest(TestEngine.drill(store: content, subtest: task.subtest,
                                       level: drillLevel, progress: store.progress))
        case .review:
            openResults()
        }
    }

    private var stateCard: some View {
        let state = content.state(store.profile.stateCode)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeading(title: state?.name ?? "Your state", subtitle: "Guard education benefits")
                Spacer()
                Tag(text: content.states.fiscalYear, color: Theme.gold)
            }
            if let state {
                if let program = state.program {
                    Text(program)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    Text(state.benefit ?? "")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.text.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                    if let notes = state.notes {
                        Text(notes)
                            .font(.system(size: 10))
                            .foregroundStyle(Theme.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Text(state.benefit ?? state.notes ?? "No state program listed.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.text.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            SourceNote(text: "Source: \(content.states.fiscalYear) ARNG Education Benefits Handbook, \(content.states.asOf).")
        }
        .padding(16)
        .frame(width: 300, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private var branchCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeading(title: "\(branch.name) requirements", subtitle: "AFQT \(target) minimum for a high-school diploma")
                Spacer()
                Tag(text: "POLICY", color: Theme.warning)
            }
            Text(branch.policyNote)
                .font(.system(size: 12))
                .foregroundStyle(Theme.text.opacity(0.9))
                .fixedSize(horizontal: false, vertical: true)
            if let alternate = branch.alternateMinimumAFQT {
                InfoRow(label: "GED or non-traditional diploma", value: "\(alternate)")
            }
            SourceNote(text: "Source: \(branch.sourceName). Minimums change with recruiting conditions, so confirm with a recruiter.")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }
}
