import Foundation

public enum Topic: String, Codable, CaseIterable, Sendable {
    case accessibility, theme, other
}

public struct Report: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let text: String
    public var override: Topic?
    public init(id: String, text: String, override: Topic? = nil) {
        self.id = id
        self.text = text
        self.override = override
    }
}

public enum Action: String, Codable, Sendable, CaseIterable {
    case fix, investigate, requestEvidence, theme, deferWork, existing

    public var effort: Int {
        switch self {
        case .fix, .theme: 3
        case .investigate: 1
        default: 0
        }
    }
    public var canSave: Bool { effort > 0 }
}

public struct SprintInput: Codable, Sendable, Equatable {
    public var reports: [Report]
    public var days: Int
    public var verified: Bool
    public var existing: Set<Action>

    public init(reports: [Report], days: Int = 3, verified: Bool = true, existing: Set<Action> = []) {
        self.reports = reports
        self.days = days
        self.verified = verified
        self.existing = existing
    }

    public static let sample = SprintInput(reports: [
        Report(id: "F01", text: "I’d like dark mode when I write at night."),
        Report(id: "F02", text: "أحتاج إلى الوضع الداكن في المساء."),
        Report(id: "F03", text: "Please add a dark theme to the editor."),
        Report(id: "F04", text: "Can the journal switch to dark mode at sunset?"),
        Report(id: "F05", text: "هل يمكن إضافة الوضع الليلي؟"),
        Report(id: "F06", text: "A darker screen would help me read in bed."),
        Report(id: "F07", text: "VoiceOver skips Continue, so I can’t finish setup."),
        Report(id: "F08", text: "يتخطى قارئ الشاشة زر «متابعة» ولا أستطيع إكمال الإعداد.")
    ])
}

public struct Proposal: Sendable, Equatable {
    public let action: Action
    public let groups: [String: Topic]
    public let citations: [String]
    public let trace: [String]
    public let isLive: Bool

    public init(action: Action, groups: [String: Topic], citations: [String], trace: [String], isLive: Bool) {
        self.action = action
        self.groups = groups
        self.citations = citations
        self.trace = trace
        self.isLive = isLive
    }
}
