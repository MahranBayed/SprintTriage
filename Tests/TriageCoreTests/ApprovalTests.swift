import XCTest
@testable import TriageCore

final class ApprovalTests: XCTestCase {
    func testApprovalRetryAndUndo() throws {
        let input = SprintInput.sample
        let plan = Planner.local(input)
        var board = Board()
        XCTAssertThrowsError(try board.save(plan, reviewed: input, current: input, confirmed: false))
        XCTAssertNil(board.ticket)
        let saved = try board.save(plan, reviewed: input, current: input, confirmed: true)
        XCTAssertEqual(saved.sources, ["F07", "F08"])
        XCTAssertEqual(saved.action, .fix)
        let restored = try JSONDecoder().decode(Ticket.self, from: JSONEncoder().encode(saved))
        XCTAssertEqual(try board.save(plan, reviewed: input, current: input, confirmed: true), restored)
        var changed = input
        changed.days = 1
        XCTAssertThrowsError(try board.save(Planner.local(changed), reviewed: changed, current: changed, confirmed: true))
        XCTAssertEqual(board.ticket, saved)
        try board.undo(restored)
        XCTAssertNil(board.ticket)
        XCTAssertThrowsError(try board.undo(restored))
    }

    func testStaleAndInvalidDecisionsDoNotWrite() {
        let input = SprintInput.sample
        let plan = Planner.local(input)
        var board = Board()
        var changed = input
        changed.verified = false
        XCTAssertThrowsError(try board.save(plan, reviewed: input, current: changed, confirmed: true))
        XCTAssertThrowsError(try board.save(Planner.local(changed), reviewed: changed, current: changed, confirmed: true))
        let invented = Proposal(action: .fix, groups: plan.groups, citations: ["F99"], trace: [], isLive: true)
        XCTAssertThrowsError(try board.save(invented, reviewed: input, current: input, confirmed: true))
        changed = input
        changed.days = 1
        XCTAssertThrowsError(try board.save(plan, reviewed: changed, current: changed, confirmed: true))
        changed = input
        changed.reports[6].override = .other
        XCTAssertThrowsError(try board.save(plan, reviewed: changed, current: changed, confirmed: true))
        XCTAssertNil(board.ticket)
    }
}
