import Foundation
import Testing
@testable import TriageCore

struct PlannerTests {
    private static let labels: Planner.Grouper = { rows in
        Dictionary(uniqueKeysWithValues: rows.map { ($0.id, Planner.classify($0.text)) })
    }

    @Test func bilingualReportsRemainTraceable() {
        let plan = Planner.local(.sample)
        #expect(!plan.isLive)
        #expect(plan.action == .fix)
        #expect(plan.citations == ["F07", "F08"])
        #expect(plan.groups.values.filter { $0 == .theme }.count == 6)
        #expect(plan.trace == ["groupReports", "readEvidence", "readCapacity", "readBoard", "recommend"])
    }

    @Test func featureRequestsAndResolvedReportsAreNotBlockers() {
        #expect(Planner.classify("VoiceOver can focus Continue. Please add a dark theme.") == .theme)
        #expect(Planner.classify("VoiceOver no longer skips Continue.") == .other)
        #expect(Planner.classify("لم يعد قارئ الشاشة يتخطى زر المتابعة.") == .other)
        #expect(Planner.classify("أكملت التسجيل مع قارئ الشاشة. أحتاج إلى الوضع الليلي.") == .theme)
        #expect(Planner.classify("I still get stuck when VoiceOver focus jumps past Continue.") == .accessibility)
        #expect(Planner.classify("قارئ الشاشة لا يقرأ زر التالي.") == .accessibility)
    }

    @Test func changingInputsChangesThePlan() {
        var input = SprintInput.sample
        input.days = 1
        #expect(Planner.local(input).action == .investigate)
        input.existing = [.investigate]
        #expect(Planner.local(input).action == .existing)
        input.verified = false
        let missing = Planner.local(input)
        #expect(missing.action == .requestEvidence)
        #expect(missing.trace == ["groupReports", "readEvidence", "recommend"])
        input.reports.removeLast(2)
        #expect(Planner.local(input).action == .deferWork)
        input.days = 3
        let themes = Planner.local(input)
        #expect(themes.action == .theme)
        #expect(!themes.trace.contains("readEvidence"))
        input.reports = []
        #expect(Planner.local(input).action == .deferWork)
    }

    @Test func corruptOrReservedIdentifiersCannotAuthorizeWork() {
        for id in ["F01", "Q01", "", "F/07", "\n", String(repeating: "A", count: 65)] {
            var input = SprintInput.sample
            input.reports.append(Report(id: id, text: "Dark mode"))
            #expect(Planner.local(input).action == .deferWork)
        }
    }

    @Test func boardMayBeCheckedBeforeCapacity() async throws {
        let result = try await Planner.run(.sample, group: Self.labels) { state in
            if let tool = state.pending.last { return .read(tool) }
            #expect(state.verified == true)
            #expect(state.days == 3)
            #expect(state.existing == [])
            return .recommend(.fix)
        }
        #expect(result.isLive)
        #expect(result.trace == ["groupReports", "readEvidence", "readBoard", "readCapacity", "recommend"])
    }

    @Test func manualCorrectionsAreKeptOutOfModelInput() async throws {
        var input = SprintInput.sample
        input.reports[6].override = .other
        input.reports[7].override = .other
        let result = try await Planner.run(input) { rows in
            #expect(rows.count == 6)
            return try await Self.labels(rows)
        } choose: { state in
            if let tool = state.pending.first { return .read(tool) }
            return .recommend(.theme)
        }
        #expect(result.citations.count == 6)
        #expect(result.groups["F08"] == .other)
    }

    @Test func unknownOrOmittedIDsCannotBecomeSources() async {
        for id in ["F07", "invented"] {
            await #expect(throws: Planner.Failure.unsupportedGrouping) {
                try await Planner.run(.sample, group: { _ in [id: .accessibility] },
                                      choose: { _ in .recommend(.fix) })
            }
        }
    }

    @Test func confidentBlockerCannotDisappear() async {
        await #expect(throws: Planner.Failure.unsupportedGrouping) {
            try await Planner.run(.sample) { rows in
                Dictionary(uniqueKeysWithValues: rows.map { ($0.id, Topic.theme) })
            } choose: { _ in .recommend(.theme) }
        }
    }

    @Test func skippedOrRepeatedToolsInvalidateRecommendations() async {
        await #expect(throws: Planner.Failure.invalidTool) {
            try await Planner.run(.sample, group: Self.labels) { _ in .recommend(.fix) }
        }
        await #expect(throws: Planner.Failure.invalidTool) {
            try await Planner.run(.sample, group: Self.labels) { _ in .read(.readEvidence) }
        }
    }

    @Test func acceptsOnlyActionsSupportedByThisSnapshot() async {
        for action in Action.allCases where action != .requestEvidence {
            var input = SprintInput.sample
            input.verified = false
            await #expect(throws: Planner.Failure.unsupportedDecision) {
                try await Planner.run(input, group: Self.labels) { state in
                    if let tool = state.pending.first { return .read(tool) }
                    return .recommend(action)
                }
            }
        }
    }

    @Test func cancellationWinsEvenIfAResponseArrives() async {
        let task = Task {
            try await Planner.run(.sample, group: Self.labels) { _ in
                withUnsafeCurrentTask { $0?.cancel() }
                return .read(.readEvidence)
            }
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["TRIAGE_LIVE_SMOKE"] == "1"))
    func onDeviceSample() async throws {
        try #require(Planner.modelAvailable)
        let plan = try await Planner.live(.sample)
        #expect(plan.isLive)
        #expect(plan.action == .fix)
        #expect(plan.citations == ["F07", "F08"])
        print("Sample tool path", plan.trace.joined(separator: " → "))
    }
}
