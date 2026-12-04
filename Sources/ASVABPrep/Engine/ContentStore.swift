import Foundation

/// Loads every bundled content file once and exposes it to the views and engines.
struct ContentStore {
    static let shared = ContentStore()

    let subtests: [SubtestInfo]
    let lessons: [String: Lesson]
    let lessonsBySubtest: [Subtest: [Lesson]]
    let questions: [String: Question]
    let bank: [Subtest: [Question]]
    let states: StatesFile
    let jobs: JobsFile
    let sources: [String: String]

    init() {
        var subtests: [SubtestInfo] = []
        var lessons: [String: Lesson] = [:]
        var questions: [String: Question] = [:]
        var bank: [Subtest: [Question]] = [:]
        var lessonsBySubtest: [Subtest: [Lesson]] = [:]
        var sources: [String: String] = [:]

        let files = Self.loadSubtests()
        subtests = files.subtests
        sources["subtests"] = files.source

        for sub in Subtest.allCases {
            if let file: LessonsFile = Self.decode("\(sub.rawValue)-lessons") {
                for lesson in file.lessons {
                    lessons[lesson.id] = lesson
                    lessonsBySubtest[sub, default: []].append(lesson)
                }
            }
            if let file: QuestionsFile = Self.decode("\(sub.rawValue)-questions") {
                var items: [Question] = []
                for question in file.questions {
                    questions[question.id] = question
                    if !question.isCheck { items.append(question) }
                }
                bank[sub] = items
            }
        }

        for sub in lessonsBySubtest.keys {
            lessonsBySubtest[sub]?.sort { $0.id < $1.id }
        }

        self.subtests = subtests.sorted { a, b in
            let order = files.order
            return (order.firstIndex(of: a.id) ?? 99) < (order.firstIndex(of: b.id) ?? 99)
        }
        self.lessons = lessons
        self.questions = questions
        self.bank = bank
        self.lessonsBySubtest = lessonsBySubtest
        self.sources = sources

        if let file: StatesFile = Self.decode("states") {
            self.states = file
        } else {
            self.states = StatesFile(fiscalYear: "unknown", sourceURL: "", asOf: "", states: [])
        }

        if let file: JobsFile = Self.decode("jobs") {
            self.jobs = file
        } else {
            self.jobs = JobsFile(asOf: "", note: "", jobs: [])
        }
    }

    func info(_ subtest: Subtest) -> SubtestInfo? {
        subtests.first { $0.id == subtest.rawValue }
    }

    func name(_ subtest: Subtest) -> String {
        info(subtest)?.name ?? subtest.displayName
    }

    func lessons(for subtest: Subtest) -> [Lesson] {
        lessonsBySubtest[subtest] ?? []
    }

    func state(_ code: String) -> StateInfo? {
        states.states.first { $0.code == code }
    }

    func checkQuestions(for lesson: Lesson) -> [Question] {
        lesson.checkIds.compactMap { questions[$0] }
    }

    func jobs(for branch: Branch) -> [Job] {
        JobMatcher.catalog(for: branch, in: jobs)
    }

    func plan(progress: StudyProgress, branch: Branch) -> StudyPlan {
        Planner.make(progress: progress, content: self, branch: branch)
    }

    // MARK: - Bundle access

    private static func loadSubtests() -> SubtestsFile {
        if let file: SubtestsFile = decode("subtests") { return file }
        return SubtestsFile(source: "", order: Subtest.allCases.map(\.rawValue), subtests: [])
    }

    private static func decode<T: Decodable>(_ name: String) -> T? {
        var candidates: [URL] = []
        if let url = Bundle.module.url(forResource: name, withExtension: "json") {
            candidates.append(url)
        }
        if let resource = Bundle.module.resourceURL {
            candidates.append(resource.appendingPathComponent("\(name).json"))
        }

        for url in candidates where FileManager.default.fileExists(atPath: url.path) {
            do {
                let data = try Data(contentsOf: url)
                return try JSONDecoder().decode(T.self, from: data)
            } catch {
                print("content decode failed at \(url.path): \(error)")
            }
        }
        return nil
    }
}
