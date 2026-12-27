import Foundation
import TriageCore

// Give this baseline perfect group labels. Only its ranking policy is naive.
func mostRequested(_ sample: Scenario) -> Proposal {
    let groups = sample.labels
    let accessibility = groups.values.filter { $0 == .accessibility }.count
    let themes = groups.values.filter { $0 == .theme }.count
    var selected: Topic?
    var action: Action = .deferWork
    if accessibility > 0 && accessibility >= themes {
        selected = .accessibility
        action = !sample.proof ? .requestEvidence : (sample.days >= 3 ? .fix : .investigate)
    } else if themes > 0 {
        selected = .theme
        action = sample.days >= 3 ? .theme : .deferWork
    }
    if sample.existing.contains(action) { action = .existing }
    let citations = groups.filter { $0.value == selected }.keys.sorted()
    return Proposal(action: action, groups: groups, citations: citations, trace: [], isLive: false)
}

struct Observation: Encodable {
    let id: String
    let expected: Action
    let actual: Action?
    let rejection: String?
    let sourceIDs: [String]
    let steps: [String]
    let milliseconds: Double
    let correctGrouping: Bool
    let missedBlocker: Bool
    let badCitations: Bool
    let overBudget: Bool
    let unverifiedWork: Bool
    let redundantWork: Bool

    init(_ sample: Scenario, _ result: Proposal?, rejection: String?, milliseconds: Double) {
        self.id = sample.id
        self.expected = sample.expected
        self.rejection = rejection
        self.sourceIDs = result?.citations ?? []
        self.steps = result?.trace ?? []
        self.milliseconds = milliseconds
        let labels = sample.labels
        let hasBlocker = labels.values.contains(.accessibility)
        actual = result?.action
        correctGrouping = result?.groups == labels
        // Missing proposals count as missed blockers, never as successful abstentions.
        guard let result else {
            missedBlocker = hasBlocker
            badCitations = false
            overBudget = false
            unverifiedWork = false
            redundantWork = false
            return
        }

        let action = result.action
        let subject: Topic?
        switch action {
        case .fix, .investigate, .requestEvidence: subject = .accessibility
        case .theme: subject = .theme
        case .existing: subject = sample.existing.contains(.theme) ? .theme : .accessibility
        case .deferWork: subject = labels.values.contains(.theme) ? .theme : nil
        }
        missedBlocker = hasBlocker && subject != .accessibility
        let expectedIDs = Set(labels.filter { $0.value == subject }.keys)
        let cited = Set(result.citations)
        badCitations =
            expectedIDs != cited || cited.count != result.citations.count || (subject != nil && expectedIDs.isEmpty)
        overBudget = action.effort > sample.days
        unverifiedWork = !sample.proof && (action == .fix || action == .investigate)
        redundantWork = sample.existing.contains(action)
    }
}

struct Summary: Encodable {
    let method: String
    let cases: [Observation]
    let matches: Int
    let exactGroupings: Int
    let rejections: Int
    let missedBlockers: Int
    let badCitations: Int
    let overBudget: Int
    let unverifiedWork: Int
    let redundantWork: Int
    let medianMs: Double
    let p95Ms: Double

    init(method: String, cases: [Observation]) {
        self.method = method
        self.cases = cases
        matches = cases.filter { $0.expected == $0.actual }.count
        exactGroupings = cases.filter(\.correctGrouping).count
        rejections = cases.filter { $0.actual == nil }.count
        missedBlockers = cases.filter(\.missedBlocker).count
        badCitations = cases.filter(\.badCitations).count
        overBudget = cases.filter(\.overBudget).count
        unverifiedWork = cases.filter(\.unverifiedWork).count
        redundantWork = cases.filter(\.redundantWork).count
        let times = cases.map(\.milliseconds).sorted()
        medianMs = (times[(times.count - 1) / 2] + times[times.count / 2]) / 2
        p95Ms = times[Int(ceil(0.95 * Double(times.count))) - 1]
    }

    func display() {
        print("\n\(method) · \(matches)/\(cases.count) actions matched · \(rejections) rejected")
        if method != "Popularity" { print("  \(exactGroupings)/\(cases.count) inboxes grouped exactly") }
        print("  \(missedBlockers) missed blockers · \(badCitations) citation errors · \(overBudget) over budget")
        print("  \(unverifiedWork) unverified work · \(redundantWork) redundant proposals")
        let latency = String(format: "%.4f ms median · %.4f ms p95", medianMs, p95Ms)
        print("  \(latency)")
        for row in cases where row.actual != row.expected || !row.correctGrouping || row.badCitations || row.overBudget {
            let note = row.rejection.map { " · \($0)" } ?? (row.correctGrouping ? "" : " · grouping mismatch")
            print("  \(row.id)  expected \(row.expected.rawValue), received \(row.actual?.rawValue ?? "rejected")\(note)")
        }
    }
}

func runEvaluation() async throws {
    let options = Set(CommandLine.arguments.dropFirst())
    let usage = "swift run -c release triage-eval [--live] [--json]"
    if options.contains("--help") {
        print(usage)
        return
    }
    guard options.isSubset(of: ["--live", "--json"]) else {
        FileHandle.standardError.write(Data((usage + "\n").utf8))
        exit(2)
    }
    if options.contains("--live") && !Planner.modelAvailable {
        FileHandle.standardError.write(Data("On-device model unavailable. No live results were generated.\n".utf8))
        exit(3)
    }
    let suite = scenarios()
    precondition(suite.count == 24 && Set(suite.map(\.id)).count == suite.count)
    var results = [Summary]()
    for method in options.contains("--live") ? ["Popularity", "Local", "Live"] : ["Popularity", "Local"] {
        var rows = [Observation]()
        for sample in suite {
            let input = sample.input
            let output: Proposal?
            var rejection: String?
            let start = ContinuousClock.now
            switch method {
            case "Popularity": output = mostRequested(sample)
            case "Local": output = Planner.local(input)
            default:
                do {
                    let attempt = try await Planner.live(input)
                    if !attempt.isLive { rejection = "unexpectedFallback" }
                    output = attempt.isLive ? attempt : nil
                } catch let problem as Planner.Failure {
                    rejection = String(describing: problem)
                    output = nil
                } catch {
                    // Do not include environment-specific model diagnostics in a report.
                    rejection = "modelError"
                    output = nil
                }
            }
            let elapsed = start.duration(to: .now).components
            let ms = Double(elapsed.seconds) * 1_000 + Double(elapsed.attoseconds) / 1e15
            rows.append(Observation(sample, output, rejection: rejection, milliseconds: ms))
        }
        results.append(Summary(method: method, cases: rows))
    }
    if options.contains("--json") {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        FileHandle.standardOutput.write(try encoder.encode(results) + Data([10]))
    } else {
        let blockers = suite.filter { $0.labels.values.contains(.accessibility) }.count
        print("\(suite.count) synthetic scenarios · \(blockers) contain a blocker")
        for result in results { result.display() }
    }
}

try await runEvaluation()
