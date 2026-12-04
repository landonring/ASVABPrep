import SwiftUI

enum NavItem: String, CaseIterable, Identifiable {
    case dashboard, study, practice, jobs, results, profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard: return "Dashboard"
        case .study: return "Study"
        case .practice: return "Practice"
        case .jobs: return "Jobs"
        case .results: return "Results"
        case .profile: return "Profile"
        }
    }

    var icon: String {
        switch self {
        case .dashboard: return "square.grid.2x2"
        case .study: return "book.closed"
        case .practice: return "checklist"
        case .jobs: return "briefcase"
        case .results: return "chart.bar.xaxis"
        case .profile: return "person.crop.circle"
        }
    }
}

struct RootView: View {
    @StateObject private var store: Store
    @State private var selection: NavItem
    @State private var session: TestSession?
    @State private var activeLesson: Lesson?

    private let content = ContentStore.shared

    init(initialScreen: NavItem? = nil) {
        let store = Store()
        _store = StateObject(wrappedValue: store)
        _selection = State(initialValue: initialScreen ?? RootView.initialScreen)
        Theme.accent = store.profile.branch.accent
    }

    /// `ASVABPREP_SCREEN` lets a build open on a given screen for documentation captures.
    static var initialScreen: NavItem {
        guard let raw = ProcessInfo.processInfo.environment["ASVABPREP_SCREEN"],
              let item = NavItem(rawValue: raw) else { return .dashboard }
        return item
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            if store.profile.onboarded {
                if let lesson = activeLesson {
                    LessonReader(lesson: lesson, store: store, content: content) {
                        activeLesson = nil
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.background)
                    .transition(.opacity)
                } else {
                    window
                }
            } else {
                OnboardingView(store: store, content: content)
            }
        }
        .preferredColorScheme(.dark)
        .tint(Theme.accent)
        .onChange(of: store.profile.branch) { _, branch in
            Theme.accent = branch.accent
        }
        .animation(.easeOut(duration: 0.18), value: activeLesson)
        .sheet(item: $session) { active in
            TestRunner(session: active) { report in
                store.record(report.attempt)
                session = nil
                selection = .results
            } onCancel: {
                session = nil
            }
        }

    }

    private var window: some View {
        VStack(spacing: 0) {
            topBar
            HStack(spacing: 0) {
                sidebar
                Rectangle()
                    .fill(Theme.stroke)
                    .frame(width: 1)
                contentView
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        // A branch change repaints every accent use at once, including views
        // whose own inputs did not change.
        .id(store.profile.branch)
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Text("ASVAB Prep")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.text.opacity(0.85))
                .padding(.leading, 78)

            Rectangle()
                .fill(Theme.stroke)
                .frame(width: 1, height: 14)

            Button {
                selection = .profile
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "shield.lefthalf.filled")
                        .font(.system(size: 10))
                    Text(store.profile.branch.shortName)
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(Theme.secondary)
            }
            .buttonStyle(.plain)

            Button {
                selection = .profile
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "mappin.and.ellipse")
                        .font(.system(size: 10))
                    Text(store.profile.stateCode)
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(Theme.secondary)
            }
            .buttonStyle(.plain)

            Spacer()

            if let latest = store.progress.attempts.first {
                Text("Last estimate: AFQT \(latest.afqt)")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Theme.secondary)
            }
        }
        .padding(.trailing, 18)
        .frame(height: 52)
        .background(Theme.background)
        .background(WindowDragArea())
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Theme.stroke)
                .frame(height: 1)
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(NavItem.allCases) { item in
                Button {
                    selection = item
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: item.icon)
                            .font(.system(size: 12, weight: .medium))
                            .frame(width: 16)
                        Text(item.title)
                            .font(.system(size: 13, weight: selection == item ? .semibold : .regular))
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(selection == item ? Theme.text : Theme.secondary)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(selection == item ? Theme.panelRaised : Color.clear)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            Spacer()

            VStack(alignment: .leading, spacing: 6) {
                Text("STUDY PROGRESS")
                    .font(.system(size: 9.5, weight: .semibold))
                    .tracking(0.6)
                    .foregroundStyle(Theme.secondary)
                let done = store.progress.completedLessons.count
                Text("\(done) of \(content.lessons.count) lessons")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.text.opacity(0.9))
                ProgressBar(value: content.lessons.isEmpty ? 0 : Double(done) / Double(content.lessons.count))
            }
            .padding(11)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Theme.panel)
            )
        }
        .padding(.horizontal, 10)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .frame(width: 206)
        .background(Theme.background)
    }

    @ViewBuilder
    private var contentView: some View {
        switch selection {
        case .dashboard:
            DashboardView(store: store, content: content, openLesson: { activeLesson = $0 },
                          startPractice: { selection = .practice },
                          startTest: { session = TestSession(form: $0) },
                          openResults: { selection = .results },
                          openJobs: { selection = .jobs })
        case .study:
            StudyView(store: store, content: content, openLesson: { activeLesson = $0 })
        case .practice:
            PracticeView(store: store, content: content) { form in
                session = TestSession(form: form)
            }
        case .jobs:
            JobsView(store: store, content: content, openPractice: { selection = .practice })
        case .results:
            ResultsView(store: store, content: content,
                        openLesson: { activeLesson = $0 },
                        openJobs: { selection = .jobs })
        case .profile:
            ProfileView(store: store, content: content)
        }
    }
}

struct ProgressBar: View {
    let value: Double
    var tint: Color = Theme.accent
    var height: CGFloat = 5

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                Capsule()
                    .fill(tint)
                    .frame(width: max(geo.size.width * min(max(value, 0), 1), value > 0 ? 4 : 0))
            }
        }
        .frame(height: height)
    }
}
