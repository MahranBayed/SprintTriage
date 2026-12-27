import Foundation

/// Approval is a separate interaction. The planning tools never receive a board or a write closure.
public struct Ticket: Codable, Equatable, Sendable {
    public let action: Action
    public let sources: [String]
    public let days: Int
    public let verified: Bool
    public let tools: [String]
    public let usedModel: Bool
    public var id: String { "T01" }
}

public enum ApprovalError: Error, Equatable, Sendable {
    case confirmationRequired, stale, invalid, occupied
}

/// One local sprint slot. An identical retry returns the first receipt, and undo requires that receipt.
public struct Board: Sendable {
    public private(set) var ticket: Ticket?
    public init(ticket: Ticket? = nil) { self.ticket = ticket }

    @discardableResult
    public mutating func save(_ plan: Proposal, reviewed: SprintInput, current: SprintInput,
                              confirmed: Bool) throws -> Ticket {
        guard confirmed else { throw ApprovalError.confirmationRequired }
        guard reviewed == current else { throw ApprovalError.stale }
        let keys = Set(current.reports.map(\.id))
        let topic: Topic = plan.action == .theme ? .theme : .accessibility
        let linked = Set(plan.groups.compactMap { $0.value == topic ? $0.key : nil })
        guard plan.action.canSave, plan.action.effort <= current.days,
              current.verified || plan.action == .theme,
              keys.count == current.reports.count, keys == Set(plan.groups.keys),
              current.reports.allSatisfy({ row in
                  !row.id.isEmpty && row.id.utf8.count <= 64 && row.id != "Q01"
                    && row.id.utf8.allSatisfy({ (48...57).contains($0) || (65...90).contains($0)
                        || (97...122).contains($0) || $0 == 45 || $0 == 95 })
                    && (row.override == nil || plan.groups[row.id] == row.override)
              }),
              !linked.isEmpty, linked == Set(plan.citations), linked.count == plan.citations.count,
              Planner.validatedAction(for: plan.groups, input: current) == plan.action
        else { throw ApprovalError.invalid }
        let result = Ticket(action: plan.action, sources: plan.citations.sorted(), days: current.days,
                            verified: current.verified, tools: plan.trace, usedModel: plan.isLive)
        if let ticket {
            guard ticket == result else { throw ApprovalError.occupied }
            return ticket
        }
        ticket = result
        return result
    }

    public mutating func undo(_ receipt: Ticket) throws {
        guard ticket == receipt else { throw ApprovalError.stale }
        ticket = nil
    }
}
