import SwiftUI
import TriageCore

struct ReviewSheet: View {
    @Environment(Workspace.self) private var ws
    @Environment(\.dismiss) private var dismiss
    let panel: Workspace.Panel

    private var title: String {
        switch panel {
        case .feedback: ws.t("Feedback", "البلاغات")
        case .trace: ws.t("Decision steps", "خطوات القرار")
        case .ticket: ws.t("Sprint ticket", "مهمة الدورة")
        }
    }

    var body: some View {
        NavigationStack {
            List {
                switch panel {
                case .feedback: ReportsView(plan: ws.plan)
                case .trace: TraceView(plan: ws.plan)
                case .ticket: TicketView()
                }
            }.navigationTitle(title).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(ws.t("Done", "تم")) { dismiss() }.accessibilityIdentifier("done")
                }
            }
        }
    }
}

struct ReportsView: View {
    @Environment(Workspace.self) private var ws
    let plan: Proposal

    var body: some View {
        Section {
            Label(ws.t("Tap a topic to correct the grouping. The plan updates immediately.",
                       "اضغط على التصنيف لتصحيحه. ستُحدَّث الخطة مباشرة."), systemImage: "tag")
                .font(.subheadline)
            Text(ws.t("The share sheet accepts four sample reports about this fictional app. Q01 covers only its Continue button.",
                      "أضف أربعة بلاغات تجريبية من قائمة المشاركة. يخص اختبار Q01 زر المتابعة فقط."))
                .font(.footnote).foregroundStyle(.secondary)
        }
        ForEach([Topic.accessibility, .theme, .other], id: \.self) { group in
            let matches = ws.reports.filter { plan.groups[$0.id] == group }
            if !matches.isEmpty {
                Section(ws.topic(group)) {
                    ForEach(matches) { row in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(row.id).font(.caption.bold().monospaced())
                                Spacer()
                                Menu {
                                    ForEach(Topic.allCases, id: \.self) { topic in
                                        Button(ws.topic(topic)) { assign(row.id, topic) }
                                    }
                                    Button(ws.t("Automatic", "تلقائي")) { assign(row.id, nil) }
                                } label: {
                                    Label(ws.topic(group), systemImage: row.override == nil ? "chevron.up.chevron.down" : "pencil")
                                        .font(.subheadline.weight(.medium))
                                }.accessibilityIdentifier("group-" + row.id)
                            }
                            Text(row.text).textSelection(.enabled).font(.body)
                            if row.id.hasPrefix("S") {
                                Button(ws.t("Remove shared report", "إزالة البلاغ المشترك"), role: .destructive) {
                                    ws.remove(row.id)
                                }.buttonStyle(.borderless)
                            }
                        }.padding(.vertical, 3)
                    }
                }
            }
        }
        if ws.reports.contains(where: { $0.override != nil }) {
            Button(ws.t("Restore automatic grouping", "استعادة التصنيف التلقائي")) {
                for i in ws.reports.indices { ws.reports[i].override = nil }
            }
        }
    }
    private func assign(_ id: String, _ group: Topic?) {
        guard let index = ws.reports.firstIndex(where: { $0.id == id }) else { return }
        ws.reports[index].override = group
    }
}

struct TraceView: View {
    @Environment(Workspace.self) private var ws
    let plan: Proposal

    var body: some View {
        Section(plan.isLive ? ws.t("On-device model", "نموذج الجهاز") : ws.t("Local rules", "قواعد محلية")) {
            ForEach(Array(plan.trace.enumerated()), id: \.offset) { index, key in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(index+1)").font(.headline.monospacedDigit()).foregroundStyle(.white)
                        .frame(width: 28, height: 28).background(Color.sprintBlue, in: Circle())
                    VStack(alignment: .leading, spacing: 5) {
                        Text(ws.step(key)).font(.headline)
                        Text(result(key)).font(.subheadline).foregroundStyle(.secondary)
                    }
                }.padding(.vertical, 4)
            }
        }
        Section(ws.t("Supporting reports", "البلاغات الداعمة")) {
            ForEach(ws.reports.filter { plan.citations.contains($0.id) }) { row in
                Text(row.id + " · " + row.text).font(.callout)
            }
        }
    }
    private func result(_ key: String) -> String {
        switch key {
        case "groupReports": ws.t("\(plan.groups.count) reports kept with their source IDs.",
                                   "تم الاحتفاظ بمعرّفات البلاغات وعددها \(plan.groups.count).")
        case "readEvidence":
            ws.verified ? ws.t("Test Q01 reproduced the skipped Continue button in English and Arabic.",
                                "أكد اختبار Q01 تخطي زر «متابعة» باللغتين.") : ws.t("Q01 is missing.", "الدليل Q01 غير متوفر.")
        case "readCapacity":
            ws.duration(ws.days) + ws.t(" available. A fix takes 3 days. Investigation takes 1 day.",
                                         " متاح. يحتاج الإصلاح إلى ٣ أيام والتحقيق إلى يوم واحد.")
        case "readBoard": ws.ticket.map { ws.title($0.action) } ?? ws.t("The board is empty.", "لا توجد مهام محفوظة.")
        default: ws.title(plan.action)
        }
    }
}

struct TicketView: View {
    @Environment(Workspace.self) private var ws

    var body: some View {
        if let ticket = ws.ticket {
            Section {
                Label(ws.t("Ticket saved", "تم حفظ المهمة"), systemImage: "checkmark.circle.fill")
                    .font(.headline).foregroundStyle(.green)
                Text(ticket.id + " · " + ws.title(ticket.action)).font(.title3.bold())
                Text(ticket.sources.joined(separator: " · ")).font(.subheadline.monospaced())
                Text(ws.acceptance(ticket.action))
            }
            Section(ws.t("Saved decision steps", "الخطوات المحفوظة")) {
                Text(ticket.usedModel ? ws.t("On-device AI", "نموذج الجهاز") : ws.t("Local rules", "قواعد محلية"))
                ForEach(ticket.tools, id: \.self) { key in Text(ws.step(key)) }
            }
            Button(ws.t("Undo approval", "تراجع عن الموافقة"), role: .destructive) { ws.undo() }
                .accessibilityIdentifier("undo")
        } else if let review = ws.pending {
            let plan = review.plan
            let input = review.input
            if input != ws.input || plan != ws.plan {
                Text(ws.t("The plan changed. Close and review it again.", "تغيرت الخطة. أغلق الصفحة وراجعها مجددًا."))
                    .foregroundStyle(.orange)
            }
            Section(ws.t("Proposed work", "المهمة المقترحة")) {
                Text(ws.title(plan.action)).font(.title3.bold())
                Text(ws.explanation(plan.action))
                Text(plan.citations.joined(separator: "  ·  ")).font(.subheadline.monospaced()).foregroundStyle(.secondary)
            }
            if plan.action.canSave {
                Section {
                    LabeledContent(ws.t("Owner", "المسؤول"), value: ws.t("iOS engineer", "مطور iOS"))
                    LabeledContent(ws.t("Effort", "الجهد"), value: ws.duration(plan.action.effort))
                    if plan.action == .fix {
                        Text(ws.t("2 days for focus navigation and 1 day for QA.", "يومان لإصلاح التنقل ويوم للتحقق."))
                    }
                }
                Section(ws.t("Acceptance check", "معيار القبول")) { Text(ws.acceptance(plan.action)) }
            }
            Section {
                Button(ws.t("Approve local ticket", "الموافقة على المهمة")) {
                    ws.save(plan, snapshot: input)
                }.accessibilityIdentifier("approve")
                    .disabled(!plan.action.canSave || ws.busy || input != ws.input || plan != ws.plan)
            } footer: {
                Text(ws.t("Only you can save one ticket in this local sprint. Undo frees the slot.",
                          "يمكنك وحدك حفظ مهمة واحدة محليًا. التراجع يتيح اختيار مهمة أخرى."))
            }
        }
    }
}
