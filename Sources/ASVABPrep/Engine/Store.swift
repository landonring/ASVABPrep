import AppKit
import Foundation

/// Reads and writes the small JSON files that hold your profile and progress.
/// Nothing leaves the Mac.
@MainActor
final class Store: ObservableObject {
    @Published var profile: Profile
    @Published var progress: StudyProgress

    private let folder: URL
    private let profileURL: URL
    private let progressURL: URL

    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        folder = support.appendingPathComponent("ASVABPrep", isDirectory: true)
        profileURL = folder.appendingPathComponent("profile.json")
        progressURL = folder.appendingPathComponent("progress.json")

        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let data = try? Data(contentsOf: profileURL),
           let saved = try? decoder.decode(Profile.self, from: data) {
            profile = saved
        } else {
            profile = Profile()
        }
        if let data = try? Data(contentsOf: progressURL),
           let saved = try? decoder.decode(StudyProgress.self, from: data) {
            progress = saved
        } else {
            progress = StudyProgress()
        }

        if ProcessInfo.processInfo.environment["ASVABPREP_DEMO"] == "1" {
            seedDemo()
        }
    }

    /// In-memory only: used to capture README screenshots without touching real data.
    private func seedDemo() {
        profile.onboarded = true
        profile.branch = .army
        profile.stateCode = "TX"

        let demoScores: [(Subtest, Int, Int)] = [
            (.gs, 10, 15), (.ar, 9, 15), (.wk, 11, 15), (.pc, 7, 10), (.mk, 9, 15),
            (.ei, 8, 15), (.ai, 7, 10), (.si, 7, 10), (.mc, 9, 15), (.ao, 10, 15)
        ]
        let scores = demoScores.map { sub, correct, total in
            SubtestScore(subtest: sub, correct: correct, total: total, seconds: total * 40, averageDifficulty: 2)
        }
        var missed: [String] = []
        for (sub, correct, total) in demoScores {
            let pool = ContentStore.shared.bank[sub] ?? []
            missed.append(contentsOf: pool.prefix(total).dropFirst(correct).map(\.id))
        }
        let report = Scoring.report(kind: .full, title: "Full Practice ASVAB", scores: scores,
                                    missed: missed, seconds: 5400)
        progress.attempts = [report.attempt]
        progress.completedLessons = ["ar-1", "wk-1", "mk-1", "gs-1", "pc-1"]
    }

    var folderURL: URL { folder }

    func saveProfile() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(profile) {
            try? data.write(to: profileURL, options: .atomic)
        }
    }

    func saveProgress() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(progress) {
            try? data.write(to: progressURL, options: .atomic)
        }
    }

    func completeLesson(_ lesson: Lesson, correct: Int, total: Int) {
        progress.completedLessons.insert(lesson.id)
        progress.lessonCorrect[lesson.id] = correct
        saveProgress()
    }

    func record(_ attempt: Attempt) {
        progress.record(attempt: attempt)
        saveProgress()
    }

    func resetProgress() {
        progress = StudyProgress()
        saveProgress()
    }

    func revealDataFolder() {
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: folder.path)
    }
}
