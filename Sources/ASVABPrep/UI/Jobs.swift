import SwiftUI

extension Attempt {
    /// Rebuild subtest scores from a saved attempt so any screen can recompute line scores.
    func scores(content: ContentStore) -> [Subtest: SubtestScore] {
        var result: [Subtest: SubtestScore] = [:]
        for info in content.subtests {
            guard let sub = Subtest(rawValue: info.id) else { continue }
            result[sub] = SubtestScore(
                subtest: sub,
                correct: snapshot.correct[info.id] ?? 0,
                total: max(snapshot.total[info.id] ?? info.count, 1),
                seconds: snapshot.seconds[info.id] ?? 0,
                averageDifficulty: 2
            )
        }
        return result
    }
}

// MARK: - Shared job row

struct JobRow: View {
    let match: JobMatch
    var compact = false

    private var statusColor: Color {
        switch match.status {
        case .qualified: return Theme.success
        case .close: return Theme.warning
        case .notYet: return Theme.secondary
        case .checkWithRecruiter: return Theme.secondary
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Text(match.job.title)
                    .font(.system(size: compact ? 12 : 13, weight: .semibold))
                    .foregroundStyle(Theme.text)
                if let code = match.job.code {
                    Text(code)
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(Theme.secondary)
                }
                Spacer(minLength: 6)
                Tag(text: match.status.label.uppercased(), color: statusColor)
            }

            HStack(spacing: 6) {
                Text(match.job.category)
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.secondary)
                Text("·")
                    .foregroundStyle(Theme.secondary.opacity(0.6))
                Text(match.job.requirementText)
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(1)
            }

            if !match.details.isEmpty {
                HStack(spacing: 6) {
                    ForEach(Array(match.details.enumerated()), id: \.offset) { _, detail in
                        HStack(spacing: 3) {
                            Text(detail.composite)
                                .font(.system(size: 9, weight: .bold, design: .rounded))
                            Text("\(detail.have)/\(detail.need)")
                                .font(.system(size: 9, design: .rounded))
                        }
                        .foregroundStyle(detail.have >= detail.need ? Theme.success : Theme.warning)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill((detail.have >= detail.need ? Theme.success : Theme.warning).opacity(0.12))
                        )
                    }
                }
            } else if let note = match.job.note {
                Text(note)
                    .font(.system(size: 9.5))
                    .foregroundStyle(Theme.secondary.opacity(0.85))
                    .lineLimit(2)
            }

            if !compact {
                HStack(spacing: 8) {
                    Link("Requirements source", destination: URL(string: match.job.sourceURL) ?? URL(string: "https://www.officialasvab.com")!)
                        .font(.system(size: 9.5))
                    if let note = match.job.note {
                        Text("· \(note)")
                            .font(.system(size: 9.5))
                            .foregroundStyle(Theme.secondary.opacity(0.8))
                            .lineLimit(1)
                    }
                }
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Theme.panelRaised.opacity(0.4))
        )
    }
}

// MARK: - Jobs screen

struct JobsView: View {
    @ObservedObject var store: Store
    let content: ContentStore
    let openPractice: () -> Void

    @State private var filter: Filter = .qualified

    enum Filter: String, CaseIterable, Identifiable {
        case qualified, close, all
        var id: String { rawValue }
        var title: String {
            switch self {
            case .qualified: return "You qualify"
            case .close: return "Within reach"
            case .all: return "All jobs"
            }
        }
    }

    private var attempt: Attempt? { store.progress.attempts.first }
    private var branch: Branch { store.profile.branch }

    private var matches: [JobMatch] {
        guard let attempt else { return [] }
        return JobMatcher.matches(branch: branch, scores: attempt.scores(content: content), file: content.jobs)
    }

    private var visible: [JobMatch] {
        switch filter {
        case .qualified: return matches.filter { $0.status == .qualified }
        case .close:
            return matches.filter {
                if case .close = $0.status { return true }
                return false
            }
        case .all: return matches
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Jobs")
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.text)
                    Text("\(branch.name) jobs your estimated line scores open, and the ones within reach.")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondary)
                }

                if attempt == nil {
                    EmptyHint(icon: "briefcase", title: "No scores yet",
                              message: "Take the AFQT focus test or a full practice test and this list fills in from your line scores.")
                        .panel()
                    Button("Take a practice test", action: openPractice)
                        .buttonStyle(PrimaryButtonStyle())
                } else {
                    summary
                    Picker("", selection: $filter) {
                        ForEach(Filter.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(maxWidth: 420)

                    Text("The catalogue holds \(matches.count) \(branch.shortName) jobs with a published composite requirement. Your branch has many more; a recruiter matches you to the rest.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(Theme.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if visible.isEmpty {
                        EmptyHint(icon: "magnifyingglass", title: "Nothing in this filter",
                                  message: "Switch to All jobs to see everything your branch publishes, or raise your line scores with the class on your Dashboard.")
                            .panel()
                    } else {
                        VStack(spacing: 8) {
                            ForEach(visible) { match in
                                JobRow(match: match)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        SourceNote(text: content.jobs.note)
                        SourceNote(text: "Compiled as of \(content.jobs.asOf) from published service score tables. A qualifying score is a floor, not an offer: medical, security, citizenship and vacancy rules also decide. Open each job's requirements source, and confirm with a recruiter.")
                    }
                }
            }
            .padding(24)
        }
        .background(Theme.background)
    }

    private var summary: some View {
        let qualified = matches.filter { $0.status == .qualified }.count
        let close = matches.filter {
            if case .close = $0.status { return true }
            return false
        }.count
        return HStack(spacing: 12) {
            StatTile(label: "You qualify", value: "\(qualified)", note: "of \(matches.count) published jobs", tint: Theme.success)
            StatTile(label: "Within reach", value: "\(close)", note: "10 points or less away", tint: Theme.warning)
            StatTile(label: "AFQT estimate", value: "\(attempt?.afqt ?? 0)",
                     note: "\(branch.shortName) minimum \(branch.minimumAFQT)", tint: Theme.text)
            Spacer(minLength: 0)
        }
    }
}
