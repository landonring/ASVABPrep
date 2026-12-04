import Foundation

struct SubtestScore: Identifiable, Hashable {
    let subtest: Subtest
    let correct: Int
    let total: Int
    let seconds: Int
    /// Mean difficulty of the items that were served (1...4).
    let averageDifficulty: Double

    var id: String { subtest.rawValue }
    var percentCorrect: Double { total == 0 ? 0 : Double(correct) / Double(total) }

    /// Estimated standard score on the ASVAB's mean-50, SD-10 scale.
    ///
    /// This is a study estimate, not an official score. Percent correct is
    /// adjusted for how hard the served items were, then mapped linearly onto
    /// the standard-score scale with 55% correct at the national mean.
    var standard: Int {
        guard total > 0 else { return 50 }
        // Harder served items raise the estimate for the same percent correct;
        // an adaptive test hands the strongest students the hardest items.
        // Scaling by the earned share keeps a blank run at zero no matter how
        // hard the items were: difficulty cannot create credit.
        let difficultyAdjustment = (averageDifficulty - 2.0) * 0.06 * percentCorrect
        let adjusted = min(max(percentCorrect + difficultyAdjustment, 0), 1)
        let raw = 50.0 + 10.0 * ((adjusted - 0.55) / 0.20)
        return Int(min(max(raw.rounded(), 20), 80))
    }
}

struct LineScoreResult: Identifiable, Hashable {
    let name: String
    let detail: String
    let value: Int?
    let minimum: Int?
    let note: String?

    var id: String { name + detail }

    var display: String { value.map(String.init) ?? "—" }

    var meetsMinimum: Bool? {
        guard let value, let minimum else { return nil }
        return value >= minimum
    }
}

struct ScoreReport: Identifiable {
    let id = UUID()
    let kind: TestKind
    let title: String
    let scores: [SubtestScore]
    let afqt: Int
    let category: String
    let lineScores: [LineScoreResult]
    let missed: [String]
    let seconds: Int
    let date: Date

    var totalCorrect: Int { scores.reduce(0) { $0 + $1.correct } }
    var totalQuestions: Int { scores.reduce(0) { $0 + $1.total } }

    func score(_ subtest: Subtest) -> SubtestScore? {
        scores.first { $0.subtest == subtest }
    }

    var snapshot: ScoreSnapshot {
        var standard: [String: Int] = [:]
        var percent: [String: Int] = [:]
        var correct: [String: Int] = [:]
        var total: [String: Int] = [:]
        var seconds: [String: Int] = [:]
        for score in scores {
            let key = score.subtest.rawValue
            standard[key] = score.standard
            percent[key] = Int((score.percentCorrect * 100).rounded())
            correct[key] = score.correct
            total[key] = score.total
            seconds[key] = score.seconds
        }
        return ScoreSnapshot(standard: standard, percentCorrect: percent, correct: correct, total: total, seconds: seconds)
    }

    var attempt: Attempt {
        Attempt(kind: kind.rawValue, title: title, afqt: afqt, category: category, snapshot: snapshot, missed: missed)
    }
}

enum Scoring {
    /// Official AFQT categories, from officialasvab.com/applicants/scores.
    static func category(for afqt: Int) -> String {
        switch afqt {
        case 93...99: return "I"
        case 65...92: return "II"
        case 50...64: return "IIIA"
        case 31...49: return "IIIB"
        case 21...30: return "IVA"
        case 16...20: return "IVB"
        case 10...15: return "IVC"
        default: return "V"
        }
    }

    /// Verbal Expression: weighted WK/PC composite. The 1997 score scale gives
    /// PC a weight of 0.61934 relative to WK, then rounds to an integer.
    static func verbalExpression(_ scores: [Subtest: SubtestScore]) -> Int {
        let wk = Double(scores[.wk]?.standard ?? 50)
        let pc = Double(scores[.pc]?.standard ?? 50)
        return Int(((wk + 0.61934 * pc) / 1.61934).rounded())
    }

    /// AFQT = 2(VE) + AR + MK, in force since January 1989.
    static func afqtComposite(_ scores: [Subtest: SubtestScore]) -> Int {
        let ve = verbalExpression(scores)
        return 2 * ve + (scores[.ar]?.standard ?? 50) + (scores[.mk]?.standard ?? 50)
    }

    /// Percentile estimate against the 1997 national norm (composite mean 200,
    /// SD approximately 24.5), clamped to the reported 1...99 range.
    static func afqtPercentile(_ scores: [Subtest: SubtestScore]) -> Int {
        let composite = Double(afqtComposite(scores))
        let p = 100.0 * normalCDF((composite - 200.0) / 24.5)
        return Int(min(max(p.rounded(), 1), 99))
    }

    static func lineScores(branch: Branch, scores: [Subtest: SubtestScore]) -> [LineScoreResult] {
        let ve = verbalExpression(scores)
        func ss(_ subtest: Subtest) -> Int { scores[subtest]?.standard ?? 50 }
        func sum(_ terms: [CompositeTerm]) -> Int {
            terms.reduce(0) { total, term in
                switch term {
                case .ve: return total + ve
                case .sub(let sub): return total + ss(sub)
                case .autoShop: return total + autoShop
                }
            }
        }
        let autoShop = Int((Double(ss(.ai) + ss(.si)) / 2.0).rounded())

        return branch.composites.map { spec in
            switch spec.kind {
            case .armyGT:
                let value = Int((1.074292 * Double(ss(.ar) + ve) - 7.443781).rounded())
                return LineScoreResult(name: spec.name, detail: spec.detail, value: value, minimum: nil,
                                       note: "Army reports GT on a mean-100, SD-20 scale.")
            case .navySum(let list):
                let value = sum(list)
                return LineScoreResult(name: spec.name, detail: spec.detail, value: value, minimum: nil,
                                       note: "Navy composites are raw sums of subtest standard scores.")
            case .airForceMAGE(let category):
                let raw: Double
                let mean: Double
                let sd: Double
                switch category {
                case .mechanical:
                    raw = Double(ss(.ar) + 2 * ve + ss(.mc) + autoShop)
                    mean = 250; sd = 26.5
                case .administrative:
                    raw = Double(ve + ss(.mk))
                    mean = 100; sd = 14.1
                case .general:
                    raw = Double(ve + ss(.ar))
                    mean = 100; sd = 14.1
                case .electronics:
                    raw = Double(ss(.ar) + ss(.mk) + ss(.ei) + ss(.gs))
                    mean = 200; sd = 20
                }
                let percentile = Int(min(max((100.0 * normalCDF((raw - mean) / sd)).rounded(), 1), 99))
                return LineScoreResult(name: spec.name, detail: spec.detail, value: percentile, minimum: nil,
                                       note: "Air Force MAGE composites are reported as percentiles.")
            case .marineGT:
                let value = Int((0.755294 * Double(ss(.ar) + ve) - 13.289535).rounded())
                return LineScoreResult(name: spec.name, detail: spec.detail, value: value, minimum: nil,
                                       note: "Marine composites use a mean-100, SD-20 scale.")
            case .marineMM:
                let raw = Double(ss(.ar) + ss(.mc) + autoShop + ss(.ei))
                let value = Int((0.588215 * raw - 17.645724).rounded())
                return LineScoreResult(name: spec.name, detail: spec.detail, value: value, minimum: nil,
                                       note: "AS combines your Auto and Shop Information scores.")
            case .marineEL:
                let raw = Double(ss(.ar) + ss(.mk) + ss(.ei) + ss(.gs))
                let value = Int((0.577992 * raw - 15.599795).rounded())
                return LineScoreResult(name: spec.name, detail: spec.detail, value: value, minimum: nil,
                                       note: "Marine composites use a mean-100, SD-20 scale.")
            case .marineCL:
                let value = Int((1.092264 * Double(ve + ss(.mk)) - 9.232992).rounded())
                return LineScoreResult(name: spec.name, detail: spec.detail, value: value, minimum: nil,
                                       note: "Marine composites use a mean-100, SD-20 scale.")
            case .coastGuard(let list, let minimum):
                let value = sum(list)
                return LineScoreResult(name: spec.name, detail: spec.detail, value: value, minimum: minimum,
                                       note: "Coast Guard rating requirements are plain sums of standard scores.")
            }
        }
    }

    static func report(kind: TestKind, title: String, scores: [SubtestScore], missed: [String], seconds: Int) -> ScoreReport {
        let bySubtest = Dictionary(uniqueKeysWithValues: scores.map { ($0.subtest, $0) })
        let afqt = afqtPercentile(bySubtest)
        return ScoreReport(
            kind: kind,
            title: title,
            scores: scores,
            afqt: afqt,
            category: category(for: afqt),
            lineScores: lineScores(branch: .army, scores: bySubtest),
            missed: missed,
            seconds: seconds,
            date: Date()
        )
    }

    // MARK: - Normal distribution

    static func normalCDF(_ x: Double) -> Double {
        0.5 * (1.0 + erfApprox(x / 1.4142135623730951))
    }

    /// Abramowitz and Stegun 7.1.26, accurate to about 1.5e-7.
    private static func erfApprox(_ x: Double) -> Double {
        let sign: Double = x < 0 ? -1 : 1
        let ax = abs(x)
        let t = 1.0 / (1.0 + 0.3275911 * ax)
        let y = 1.0 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * exp(-ax * ax)
        return sign * y
    }
}
