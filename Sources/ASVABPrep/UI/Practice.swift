import SwiftUI

struct PracticeView: View {
    @ObservedObject var store: Store
    let content: ContentStore
    let start: (TestForm) -> Void

    @State private var afqtTimed = false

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
                    SectionHeading(title: "Subtest drills", subtitle: "Easy sits one band below the old hard set · 8–12 items · instant feedback, no clock")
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
                                HStack(spacing: 5) {
                                    ForEach(DrillTier.allCases) { tier in
                                        Button {
                                            start(TestEngine.drill(store: content, subtest: sub,
                                                                   tier: tier, progress: store.progress))
                                        } label: {
                                            HStack(spacing: 3) {
                                                Text(tier.title)
                                                Image(systemName: "play.fill")
                                                    .font(.system(size: 6.5))
                                            }
                                            .font(.system(size: 10, weight: .medium))
                                            .foregroundStyle(tierColour(tier))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 5)
                                            .background(
                                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                    .fill(tierColour(tier).opacity(0.12))
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                    .stroke(tierColour(tier).opacity(0.25), lineWidth: 1)
                                            )
                                            .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
                                        .help(tier.detail)
                                    }
                                }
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

    private func tierColour(_ tier: DrillTier) -> Color {
        switch tier {
        case .easy: return Theme.success
        case .medium: return Theme.gold
        case .hard: return Theme.danger
        }
    }

    private var fullTestCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionHeading(title: "Full Practice ASVAB", subtitle: "All ten subtests in official order")
                Spacer()
                Tag(text: "ADAPTIVE", color: Theme.gold)
                Tag(text: "135 ITEMS", color: Theme.accent)
            }
            Text("The same item counts as the computer test: 15 General Science, 15 Arithmetic Reasoning, 15 Word Knowledge, 10 Paragraph Comprehension, 15 Mathematics Knowledge, 15 Electronics, 10 Auto, 10 Shop, 15 Mechanical and 15 Assembling Objects.")
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("Adaptive, like the real computer test: it opens at medium. Each correct answer moves you up a level; a miss moves you down one and the level holds there until your next correct answer. The questions follow you. When a section runs out of its hardest items, the level holds and you get the hardest ones left.")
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
