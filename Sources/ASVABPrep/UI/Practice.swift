import SwiftUI

struct PracticeView: View {
    @ObservedObject var store: Store
    let content: ContentStore
    let start: (TestForm) -> Void

    @State private var afqtTimed = false
    /// The chosen point on the 1...100 drill scale. One control drives every
    /// subtest card below it, and the Dashboard's class drill reads the same
    /// stored value.
    @AppStorage("drillLevel") private var drillLevelValue = 50.0

    private var drillLevel: Int { Int(drillLevelValue.rounded()) }

    private var totalItems: Int {
        content.bank.values.reduce(0) { $0 + $1.count }
    }
    private var totalMinutes: Int {
        content.subtests.reduce(0) { $0 + $1.minutes }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Practice")
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.text)
                    Text("Multiple choice throughout, built to the CAT-ASVAB item counts and time limits.")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondary)
                }

                HStack(alignment: .top, spacing: 16) {
                    fullTestCard
                    afqtCard
                }

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeading(title: "Subtest drills", subtitle: "100 levels over the four-band bank · 12 items around the level · instant feedback, no clock")
                    drillLevelPanel
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
                        ForEach(content.subtests) { info in
                            let sub = Subtest(rawValue: info.id) ?? .ar
                            VStack(alignment: .leading, spacing: 9) {
                                HStack(spacing: 11) {
                                    SubtestChip(info: info)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(info.name)
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundStyle(Theme.text)
                                        Text(info.blurb)
                                            .font(.system(size: 10))
                                            .foregroundStyle(Theme.secondary)
                                            .lineLimit(1)
                                    }
                                    Spacer(minLength: 0)
                                }
                                Button {
                                    start(TestEngine.drill(store: content, subtest: sub,
                                                           level: drillLevel, progress: store.progress))
                                } label: {
                                    HStack(spacing: 4) {
                                        Text("Start level \(drillLevel)")
                                        Image(systemName: "play.fill")
                                            .font(.system(size: 6.5))
                                    }
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(Theme.text)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 5)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(Theme.accentSoft)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .stroke(Theme.accent.opacity(0.25), lineWidth: 1)
                                    )
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .help("Twelve items around level \(drillLevel) of 100, closest first")
                            }
                            .padding(11)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Theme.panel)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(Theme.stroke, lineWidth: 1)
                            )
                        }
                    }
                }

                Text("Every score in this app is an estimate built from a published scoring model. The military scores the real ASVAB and does not publish raw-score conversion tables, so treat these numbers as a study guide.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.secondary.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(24)
        }
        .background(Theme.background)
    }

    private var drillLevelPanel: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Text("Drill level")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Tag(text: "\(drillLevel) / 100", color: Theme.accent)
                Text(DifficultyScale.drillLabel(drillLevel))
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.secondary)
                Spacer()
                Text("One level for every subtest below.")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.secondary.opacity(0.8))
            }

            HStack(spacing: 10) {
                stepButton(systemName: "minus", enabled: drillLevel > 1) {
                    drillLevelValue = max(1, drillLevelValue - 1)
                }
                Slider(value: $drillLevelValue, in: 1...100) {
                    Text("Drill level")
                } minimumValueLabel: {
                    Text("1")
                        .font(.system(size: 9, design: .rounded))
                        .foregroundStyle(Theme.secondary)
                } maximumValueLabel: {
                    Text("100")
                        .font(.system(size: 9, design: .rounded))
                        .foregroundStyle(Theme.secondary)
                }
                .tint(Theme.accent)
                .accessibilityLabel("Drill level")
                .accessibilityValue("\(drillLevel) of 100")
                stepButton(systemName: "plus", enabled: drillLevel < 100) {
                    drillLevelValue = min(100, drillLevelValue + 1)
                }
            }

            // One tick per level makes the hundred-step scale visible instead
            // of leaving it as a plain slider.
            Canvas { context, size in
                let count = CGFloat(DifficultyScale.drillLevels)
                let gap: CGFloat = 1
                let bar = max((size.width - gap * (count - 1)) / count, 0.5)
                for step in 1...DifficultyScale.drillLevels {
                    let x = CGFloat(step - 1) * (bar + gap)
                    let rect = CGRect(x: x, y: 0, width: bar, height: size.height)
                    let colour = step <= drillLevel
                        ? Theme.accent.opacity(step == drillLevel ? 1 : 0.55)
                        : Theme.stroke
                    context.fill(Path(roundedRect: rect, cornerRadius: 0.5), with: .color(colour))
                }
            }
            .frame(height: 4)
            .accessibilityHidden(true)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Theme.panel.opacity(0.75))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Theme.stroke, lineWidth: 1)
        )
    }

    private func stepButton(systemName: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(enabled ? Theme.secondary : Theme.secondary.opacity(0.35))
                .frame(width: 22, height: 22)
                .background(Circle().fill(Theme.panelRaised))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(systemName == "minus" ? "Decrease drill level" : "Increase drill level")
    }

    private var fullTestCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionHeading(title: "Full Practice ASVAB", subtitle: "All ten subtests in official order")
                Spacer()
                Tag(text: "200 LEVELS", color: Theme.gold)
                Tag(text: "135 ITEMS", color: Theme.accent)
            }
            Text("The same item counts as the computer test: 15 General Science, 15 Arithmetic Reasoning, 15 Word Knowledge, 10 Paragraph Comprehension, 15 Mathematics Knowledge, 15 Electronics, 10 Auto, 10 Shop, 15 Mechanical and 15 Assembling Objects.")
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Adaptive, like the real computer test: it opens at level 1 of 200 and climbs. Each correct answer moves you up a level and a half; a miss moves you down the same and the level holds there until your next correct answer. The level carries across all ten sections, and each question shows its own level. When a section runs out of its hardest items, you get the hardest ones left and the header says so.")
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 5) {
                ForEach(content.subtests) { info in
                    InfoRow(label: "\(info.abbr) · \(info.name)", value: "\(info.count) items / \(info.minutes) min")
                }
            }
            .padding(.top, 2)

            HStack {
                Text("About \(totalMinutes / 60) hours on the clock, \(totalItems) items in the bank.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.secondary)
                Spacer()
                Button("Start full test") {
                    start(TestEngine.fullForm(store: content, progress: store.progress))
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private var afqtCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionHeading(title: "AFQT Focus Test", subtitle: "The four scored subtests only")
                Spacer()
                Tag(text: "55 ITEMS", color: Theme.gold)
            }
            Text("Only Arithmetic Reasoning, Word Knowledge, Paragraph Comprehension and Mathematics Knowledge feed your AFQT percentile. This test skips the rest.")
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Toggle(isOn: $afqtTimed) {
                Text(afqtTimed ? "Official clocks on each subtest" : "Untimed, work through the reasoning")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.secondary)
            }
            .toggleStyle(.switch)
            .controlSize(.mini)

            VStack(spacing: 5) {
                ForEach(content.subtests.filter(\.afqt)) { info in
                    InfoRow(label: "\(info.abbr) · \(info.name)", value: "\(info.count) items", tint: Theme.gold)
                }
            }
            .padding(.top, 2)

            HStack {
                Text("AFQT = 2(VE) + AR + MK")
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(Theme.secondary)
                Spacer()
                Button("Start AFQT test") {
                    start(TestEngine.afqtForm(store: content, progress: store.progress, timed: afqtTimed))
                }
                .buttonStyle(PrimaryButtonStyle(tint: Theme.gold))
            }
        }
        .padding(18)
        .frame(width: 330, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }
}
