import SwiftUI

struct ProfileView: View {
    @ObservedObject var store: Store
    let content: ContentStore

    @State private var confirmReset = false
    @State private var search = ""
    @State private var editingState = false

    private var filteredStates: [StateInfo] {
        guard !search.isEmpty else { return content.states.states }
        let needle = search.lowercased()
        return content.states.states.filter {
            $0.name.lowercased().contains(needle) || $0.code.lowercased().contains(needle)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Profile")
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.text)
                    Text("Your branch and state set the target score, the line scores and the benefits shown.")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondary)
                }

                branchPanel
                statePanel
                planPanel
                dataPanel
                aboutPanel
            }
            .padding(24)
        }
        .background(Theme.background)
    }

    private var branchPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading(title: "Branch", subtitle: "Sets your AFQT target and line scores")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                ForEach(Branch.allCases) { option in
                    Button {
                        Theme.accent = option.accent
                        store.profile.branch = option
                        store.saveProfile()
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(option.accent)
                                    .frame(width: 6, height: 6)
                                Text(option.shortName)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Theme.text)
                            }
                            Text("AFQT \(option.minimumAFQT)+")
                                .font(.system(size: 10, design: .rounded))
                                .foregroundStyle(Theme.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(11)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(store.profile.branch == option ? Theme.accentSoft : Theme.panelRaised.opacity(0.45))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .stroke(store.profile.branch == option ? Theme.accent : Theme.stroke, lineWidth: 1)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            Text(store.profile.branch.policyNote)
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
            SourceNote(text: "Source: \(store.profile.branch.sourceName). Minimums change with recruiting conditions.")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private var statePanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeading(title: "State", subtitle: "Guard education benefits and testing offices")
                Spacer()
                Button(editingState ? "Done" : "Change") {
                    editingState.toggle()
                    search = ""
                }
                .buttonStyle(SecondaryButtonStyle())
            }

            if editingState {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(Theme.secondary)
                    TextField("Search states and territories", text: $search)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.text)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.panelRaised.opacity(0.5)))

                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
                        ForEach(filteredStates) { state in
                            Button {
                                store.profile.stateCode = state.code
                                store.saveProfile()
                                editingState = false
                            } label: {
                                HStack(spacing: 5) {
                                    Text(state.code)
                                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                                    Text(state.name)
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(Theme.secondary)
                                        .lineLimit(1)
                                }
                                .padding(.horizontal, 7)
                                .padding(.vertical, 6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(store.profile.stateCode == state.code ? Theme.accentSoft : Theme.panelRaised.opacity(0.4))
                                )
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(height: 150)
            }

            if let state = content.state(store.profile.stateCode) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text(state.name)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.text)
                            Tag(text: content.states.fiscalYear, color: Theme.gold)
                        }
                        if let program = state.program {
                            Text(program)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.secondary)
                            Text(state.benefit ?? "")
                                .font(.system(size: 11.5))
                                .foregroundStyle(Theme.text.opacity(0.85))
                                .fixedSize(horizontal: false, vertical: true)
                        } else {
                            Text(state.notes ?? "No state program listed.")
                                .font(.system(size: 11.5))
                                .foregroundStyle(Theme.text.opacity(0.85))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        HStack(spacing: 8) {
                            Link("State education office", destination: URL(string: state.educationURL ?? "https://www.nationalguard.com/select-your-state")!)
                                .font(.system(size: 10.5))
                            Text("·").foregroundStyle(Theme.secondary)
                            Link("Find a MEPS or MET site", destination: URL(string: "https://www.mepcom.army.mil")!)
                                .font(.system(size: 10.5))
                            Text("·").foregroundStyle(Theme.secondary)
                            Link("Official ASVAB site", destination: URL(string: "https://www.officialasvab.com")!)
                                .font(.system(size: 10.5))
                        }
                        .padding(.top, 2)
                    }
                    Spacer(minLength: 0)
                }
                SourceNote(text: "Source: \(content.states.fiscalYear) ARNG Education Benefits Handbook (\(content.states.asOf)). Figures are set by each state and change annually.")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private var planPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading(title: "Study plan", subtitle: "Used for pacing only")
            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Daily goal")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.secondary)
                    Stepper("\(store.profile.dailyGoalMinutes) minutes", value: $store.profile.dailyGoalMinutes, in: 10...180, step: 5)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.text)
                        .onChange(of: store.profile.dailyGoalMinutes) { _, _ in store.saveProfile() }
                }
                VStack(alignment: .leading, spacing: 5) {
                    Text("Target test date")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.secondary)
                    HStack(spacing: 8) {
                        if let date = store.profile.targetDate {
                            DatePicker("", selection: Binding(get: { date }, set: { store.profile.targetDate = $0; store.saveProfile() }), displayedComponents: .date)
                                .labelsHidden()
                                .datePickerStyle(.compact)
                            Button("Clear") {
                                store.profile.targetDate = nil
                                store.saveProfile()
                            }
                            .buttonStyle(SecondaryButtonStyle())
                        } else {
                            Button("Set a date") {
                                store.profile.targetDate = Calendar.current.date(byAdding: .month, value: 2, to: Date())
                                store.saveProfile()
                            }
                            .buttonStyle(SecondaryButtonStyle())
                        }
                    }
                }
                Spacer()
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }

    private var dataPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading(title: "Your data", subtitle: "Local files only")
            Text("~/Library/Application Support/ASVABPrep/\n  profile.json   branch, state, study plan\n  progress.json  lessons, checks, test history")
                .font(.system(size: 10.5, design: .monospaced))
                .foregroundStyle(Theme.text.opacity(0.85))
                .padding(11)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.panelRaised.opacity(0.4)))
            HStack(spacing: 10) {
                Button("Reveal data folder") { store.revealDataFolder() }
                    .buttonStyle(SecondaryButtonStyle())
                Button("Reset all progress") { confirmReset = true }
                    .buttonStyle(SecondaryButtonStyle())
                Spacer()
                Text("No network requests. No account. Nothing leaves this Mac.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
        .confirmationDialog("Reset all progress?", isPresented: $confirmReset) {
            Button("Delete lessons and test history", role: .destructive) {
                store.resetProgress()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your branch, state and study plan stay. Lesson completion and every saved test are removed.")
        }
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.7"
    }

    private var aboutPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeading(title: "About", subtitle: "ASVAB Prep \(appVersion)")
            Text("Content covers all ten CAT-ASVAB subtests. Item counts and time limits come from officialasvab.com; AFQT and line-score formulas come from the ASVAB technical bulletins and the 1997 score scale report. Branch minimums come from each service's own publication, and state benefits from the ARNG Education Benefits Handbook.")
                .font(.system(size: 11))
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("This app is a study aid. It is not affiliated with the Department of Defense, the ASVAB Program or any branch of the armed forces, and it cannot issue an official score.")
                .font(.system(size: 10.5))
                .foregroundStyle(Theme.secondary.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
    }
}
