import Foundation
import Observation
import SwiftData
import TriageCore

@Model final class SavedTicket {
    @Attribute(.unique) var slot: String
    var payload: Data
    init(_ ticket: Ticket) throws {
        slot = ticket.id
        payload = try JSONEncoder().encode(ticket)
    }
}

@MainActor @Observable
final class Workspace {
    var arabic = false
    var panel: Panel?
    struct Review { let plan: Proposal; let input: SprintInput }
    private(set) var pending: Review?
    private var storageReady = true
    func review() {
        pending = Review(plan: plan, input: input)
        panel = .ticket
    }
    var reports = SprintInput.sample.reports
    var days = 3
    var verified = true
    var useModel = false
    var busy = false
    var modelFailed = false
    var failure: String?
    private(set) var ticket: Ticket?
    private var acceptedInput: SprintInput?
    private var ai: Proposal?
    private let context: ModelContext
    private let testing: Bool

    enum Panel: String, Identifiable {
        case feedback, trace, ticket
        var id: String { rawValue }
    }
    struct Job: Equatable { let input: SprintInput; let live: Bool }
    var job: Job { Job(input: input, live: useModel) }

    init(context: ModelContext, testing: Bool) {
        self.context = context
        self.testing = testing
        context.autosaveEnabled = false
        do {
            if let saved = try context.fetch(FetchDescriptor<SavedTicket>()).first {
                ticket = try JSONDecoder().decode(Ticket.self, from: saved.payload)
            }
        } catch { storageReady = false; failure = "Could not load the local board. Saving is disabled." }
        refresh()
    }

    func refresh() {
        guard !testing, let rows = try? InboxBridge.texts() else { return }
        let imported = rows.map { id, text in Report(id: id, text: text, override: reports.first { $0.id == id }?.override) }
        let updated = reports.filter { $0.id.hasPrefix("F") } + imported
        if reports != updated { reports = updated }
    }
    func remove(_ id: String) {
        do { try InboxBridge.remove(id); refresh() }
        catch { failure = t("Couldn't remove that sample.", "تعذر حذف هذه العينة.") }
    }

    var input: SprintInput {
        SprintInput(reports: reports, days: days, verified: verified,
                    existing: ticket.map { [$0.action] } ?? [])
    }
    var plan: Proposal {
        if useModel, acceptedInput == input, let ai { return ai }
        return Planner.local(input)
    }

    func run(_ job: Job) async {
        guard job == self.job else { return }
        ai = nil
        acceptedInput = nil
        busy = job.live
        modelFailed = false
        guard job.live else { return }
        do {
            let result = try await Planner.live(job.input)
            guard !Task.isCancelled, self.job == job else { return }
            ai = result
            acceptedInput = job.input
        } catch {
            guard !Task.isCancelled, self.job == job else { return }
            modelFailed = true
        }
        busy = false
    }

    func save(_ proposal: Proposal, snapshot: SprintInput) {
        refresh()
        guard storageReady, !busy, plan == proposal, ticket == nil, input == snapshot else {
            panel = nil
            failure = t("Review the current plan before saving.", "راجع الخطة الحالية قبل الحفظ.")
            return
        }
        do {
            guard try context.fetchCount(FetchDescriptor<SavedTicket>()) == 0 else { throw ApprovalError.occupied }
            var board = Board()
            let receipt = try board.save(proposal, reviewed: snapshot, current: input, confirmed: true)
            let saved = try SavedTicket(receipt)
            context.insert(saved)
            try context.save()
            ticket = receipt
        } catch {
            context.rollback()
            panel = nil
            failure = t("Nothing saved. Review the current evidence again.", "لم يتم الحفظ. راجع الأدلة من جديد.")
        }
    }
    func undo() {
        guard let ticket else { return }
        do {
            guard let saved = try context.fetch(FetchDescriptor<SavedTicket>()).first else { throw ApprovalError.stale }
            var board = Board(ticket: try JSONDecoder().decode(Ticket.self, from: saved.payload))
            try board.undo(ticket)
            context.delete(saved)
            try context.save()
            self.ticket = nil
            panel = nil
        } catch {
            context.rollback()
            panel = nil
            failure = t("Couldn’t undo the last save.", "تعذر التراجع عن الحفظ الأخير.")
        }
    }
    func t(_ en: String, _ ar: String) -> String { arabic ? ar : en }
}
