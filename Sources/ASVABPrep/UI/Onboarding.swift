import SwiftUI

struct OnboardingView: View {
    @ObservedObject var store: Store
    let content: ContentStore

    @State private var step = 0
    @State private var branch: Branch = .army
    @State private var stateCode: String = "CA"
    @State private var search = ""

    private var filteredStates: [StateInfo] {
        guard !search.isEmpty else { return content.states.states }
        let needle = search.lowercased()
        return content.states.states.filter {
            $0.name.lowercased().contains(needle) || $0.code.lowercased().contains(needle)
        }
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Text("Step \(step + 1) of 2")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.secondary)
                        .padding(.trailing, 28)
                        .padding(.top, 18)
                }

                Spacer(minLength: 0)

                VStack(alignment: .leading, spacing: 26) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(step == 0 ? "Which branch are you preparing for?" : "Where are you testing?")
                            .font(.system(size: 30, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.text)
                        Text(step == 0
                             ? "Your branch sets the AFQT target and the line scores that matter to you."
                             : "Your state adds the Guard education benefits and the testing offices near you.")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.secondary)
                    }

                    if step == 0 {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                                  spacing: 12) {
                            ForEach(Branch.allCases) { option in
                                BranchTile(branch: option, selected: branch == option) {
                                    Theme.accent = option.accent
                                    branch = option
                                }
                            }
                        }
                    } else {
                        statePicker
                    }

                    HStack(spacing: 10) {
                        if step == 1 {
                            Button("Back") { step = 0 }
                                .buttonStyle(SecondaryButtonStyle())
                        }
                        Spacer()
                        if step == 0 {
                            Button("Continue") { step = 1 }
                                .buttonStyle(PrimaryButtonStyle())
                        } else {
                            Button("Start studying") {
                                store.profile.branch = branch
                                store.profile.stateCode = stateCode
                                store.profile.onboarded = true
                                store.saveProfile()
                            }
                            .buttonStyle(PrimaryButtonStyle())
                        }
                    }
                }
                .frame(maxWidth: 660, alignment: .leading)
                .padding(.horizontal, 40)

                Spacer(minLength: 0)

                Text("Everything stays on this Mac. No account, no network, no analytics.")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.secondary.opacity(0.8))
                    .padding(.bottom, 24)
            }
        }
    }

    private var statePicker: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Theme.secondary)
                TextField("Search states and territories", text: $search)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.text)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Theme.panel)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(Theme.stroke, lineWidth: 1)
            )

            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                    ForEach(filteredStates) { state in
                        Button {
                            stateCode = state.code
                        } label: {
                            HStack(spacing: 8) {
                                Text(state.code)
                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                                    .foregroundStyle(stateCode == state.code ? Theme.accent : Theme.text)
                                Text(state.name)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Theme.secondary)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(stateCode == state.code ? Theme.accentSoft : Theme.panel)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(stateCode == state.code ? Theme.accent : Theme.stroke, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
            .frame(maxHeight: 260)

            if let state = content.state(stateCode) {
                HStack(alignment: .top, spacing: 8) {
                    Tag(text: "FY27", color: Theme.gold)
                    Text(state.benefit ?? "No state tuition assistance program listed for this location.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

private struct BranchTile: View {
    let branch: Branch
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(branch.shortName)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    Text("AFQT \(branch.minimumAFQT)+")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(Theme.secondary)
                }
                Spacer(minLength: 0)
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Theme.accent)
                } else {
                    Circle()
                        .fill(branch.accent.opacity(0.5))
                        .frame(width: 6, height: 6)
                }
            }
            .padding(13)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(selected ? Theme.accentSoft : Theme.panel)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(selected ? Theme.accent : Theme.stroke, lineWidth: selected ? 1.5 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
