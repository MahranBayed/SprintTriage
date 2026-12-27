import Foundation

/// Pure decision policy plus a bounded read-only tool loop. Neither planner owns the board.
public enum Planner {
    public enum Failure: Error, Equatable {
        case unavailable, invalidReports, unsupportedGrouping, invalidTool, unsupportedDecision
    }

    public static var modelAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26, macOS 26, *) { return DeviceModel.available }
        #endif
        return false
    }

    public static func live(_ input: SprintInput) async throws -> Proposal {
        try Task.checkCancellation()
        #if canImport(FoundationModels)
        if #available(iOS 26, macOS 26, *), DeviceModel.available {
            return try await run(input, group: DeviceModel.group, choose: DeviceModel.choose)
        }
        #endif
        throw Failure.unavailable
    }

    /// Re-check current evidence and capacity before allowing a proposed action.
    public static func validatedAction(for groups: [String: Topic], input: SprintInput) -> Action {
        guard validIDs(input.reports), input.reports.count == groups.count,
              input.reports.allSatisfy({ report in
                  guard let topic = groups[report.id] else { return false }
                  if let override = report.override { return topic == override }
                  // A confident local match must not be silently discarded or reclassified.
                  let local = classify(report.text)
                  return local == .other || topic == local
              }) else { return .deferWork }

        let action: Action
        switch priority(groups) {
        case .accessibility:
            guard input.verified else { return .requestEvidence }
            if input.days >= Action.fix.effort { action = .fix }
            else if input.days >= Action.investigate.effort { action = .investigate }
            else { return .deferWork }
        case .theme:
            guard input.days >= Action.theme.effort else { return .deferWork }
            action = .theme
        case .other:
            return .deferWork
        }
        return input.existing.contains(action) ? .existing : action
    }

    public static func local(_ input: SprintInput) -> Proposal {
        guard validIDs(input.reports) else {
            return Proposal(action: .deferWork, groups: [:], citations: [], trace: ["groupReports"], isLive: false)
        }
        let groups = Dictionary(uniqueKeysWithValues: input.reports.map {
            ($0.id, $0.override ?? classify($0.text))
        })
        var state = Snapshot(topic: priority(groups))
        while let tool = state.pending.first { state.read(tool, input: input) }
        return proposal(input, groups, state, live: false)
    }

    private static func priority(_ groups: [String: Topic]) -> Topic {
        if groups.values.contains(.accessibility) { return .accessibility }
        return groups.values.contains(.theme) ? .theme : .other
    }

    private static func validIDs(_ reports: [Report]) -> Bool {
        guard Set(reports.map(\.id)).count == reports.count else { return false }
        return reports.allSatisfy { report in
            let id = report.id
            return (1...64).contains(id.utf8.count) && id.uppercased() != "Q01" &&
                id.first?.isLetterOrDigit == true && id.allSatisfy { $0.isLetterOrDigit || $0 == "-" || $0 == "_" }
        }
    }

    private static func proposal(_ input: SprintInput, _ groups: [String: Topic], _ state: Snapshot,
                                 live: Bool) -> Proposal {
        let citations = input.reports.filter { state.topic != .other && groups[$0.id] == state.topic }.map(\.id)
        return Proposal(action: validatedAction(for: groups, input: input), groups: groups, citations: citations,
                        trace: ["groupReports"] + state.reads.map(\.rawValue) + ["recommend"], isLive: live)
    }

    enum Tool: String, Sendable, CaseIterable { case readEvidence, readCapacity, readBoard }
    enum Step: Sendable { case read(Tool), recommend(Action) }

    /// The model only sees the result of a tool after it requests that tool.
    struct Snapshot: Sendable {
        let topic: Topic
        private(set) var verified: Bool?
        private(set) var days: Int?
        private(set) var existing: Set<Action>?
        private(set) var reads: [Tool] = []

        var pending: [Tool] {
            if topic == .other || verified == false { return [] }
            if topic == .accessibility && verified == nil { return [.readEvidence] }
            return [.readCapacity, .readBoard].filter { !reads.contains($0) }
        }

        mutating func read(_ tool: Tool, input: SprintInput) {
            reads.append(tool)
            switch tool {
            case .readEvidence: verified = input.verified
            case .readCapacity: days = input.days
            case .readBoard: existing = input.existing
            }
        }
    }

    typealias Grouper = @Sendable ([Report]) async throws -> [String: Topic]
    typealias Chooser = @Sendable (Snapshot) async throws -> Step

    static func run(_ input: SprintInput, group: Grouper, choose: Chooser) async throws -> Proposal {
        try Task.checkCancellation()
        guard validIDs(input.reports) else { throw Failure.invalidReports }
        let unreviewed = input.reports.filter { $0.override == nil }
        var groups = unreviewed.isEmpty ? [:] : try await group(unreviewed)
        guard Set(groups.keys) == Set(unreviewed.map(\.id)) else { throw Failure.unsupportedGrouping }
        for report in input.reports {
            if let override = report.override { groups[report.id] = override; continue }
            let match = classify(report.text)
            guard match == .other || groups[report.id] == match else { throw Failure.unsupportedGrouping }
        }

        var state = Snapshot(topic: priority(groups))
        for _ in 0...Tool.allCases.count {
            try Task.checkCancellation()
            let step = try await choose(state)
            try Task.checkCancellation()
            switch step {
            case .read(let tool):
                guard state.pending.contains(tool) else { throw Failure.invalidTool }
                state.read(tool, input: input)
            case .recommend(let action):
                guard state.pending.isEmpty else { throw Failure.invalidTool }
                let plan = proposal(input, groups, state, live: true)
                guard action == plan.action else { throw Failure.unsupportedDecision }
                return plan
            }
        }
        throw Failure.invalidTool
    }
}

private extension Character {
    var isLetterOrDigit: Bool { isASCII && (isLetter || isNumber) }
}
