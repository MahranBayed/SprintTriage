import SwiftUI
import TriageCore

extension Color {
    static let ink = Color(red: 0.06, green: 0.14, blue: 0.27)
    static let sprintBlue = Color(red: 0.10, green: 0.30, blue: 0.85)
    static let frost = Color(red: 0.64, green: 1, blue: 0.83)
    static let warningRose = Color(red: 0.95, green: 0.38, blue: 0.30)
}

private extension View {
    func panel() -> some View {
        padding(16).background(.background, in: RoundedRectangle(cornerRadius: 21))
    }
}

struct PlanView: View {
    @Environment(Workspace.self) private var ws
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        @Bindable var ws = ws
        let plan = ws.plan
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                DecisionCard(plan: plan)
                VStack(spacing: 12) {
                    ViewThatFits(in: .horizontal) {
                        HStack { capacityTitle; Spacer(); capacityPicker.frame(width: 164) }
                        VStack(alignment: .leading) { capacityTitle; capacityPicker }
                    }
                    Divider()
                    Toggle(isOn: $ws.verified) {
                        Label(ws.t("Sample test Q01", "اختبار تجريبي Q01"), systemImage: "doc.text.magnifyingglass")
                            .font(.subheadline.weight(.medium))
                    }
                    .accessibilityIdentifier("evidence")
                    .tint(.sprintBlue)
                }.panel()
                feedback(plan)
                VStack(spacing: 12) {
                    Button { ws.panel = .trace } label: {
                        HStack {
                            Label(ws.t("Decision steps", "خطوات القرار"), systemImage: "point.3.connected.trianglepath.dotted")
                            Spacer()
                            Text("\(plan.trace.count)").foregroundStyle(.secondary)
                            Image(systemName: "chevron.forward").font(.caption.bold())
                        }.font(.subheadline.weight(.medium)).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("trace")
                    Divider()
                    Toggle(isOn: $ws.useModel) {
                        Label(ws.t("On-device AI", "الذكاء على الجهاز"), systemImage: "sparkles")
                            .font(.subheadline.weight(.medium))
                    }.tint(.sprintBlue).disabled(!Planner.modelAvailable)
                    .accessibilityIdentifier("model")
                    Text(aiNote).font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }.panel()
                Text(ws.t("Fictional sprint · Local board", "خطة تجريبية · لوحة محلية"))
                    .font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: 600).padding(.horizontal, 18).padding(.bottom, 18)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarHidden(true)
        .safeAreaInset(edge: .bottom) {
            Button { ws.review() } label: {
                Label(ws.ticket == nil ? ws.t("Review decision", "مراجعة القرار") : ws.t("View saved ticket", "عرض المهمة المحفوظة"),
                      systemImage: ws.ticket == nil ? "list.clipboard" : "checkmark.circle.fill")
                    .font(.headline).frame(maxWidth: 560, minHeight: 34)
            }
            .disabled(ws.busy && ws.ticket == nil)
            .accessibilityIdentifier("review")
            .buttonStyle(.borderedProminent).tint(.sprintBlue).buttonBorderShape(.roundedRectangle(radius: 16))
            .padding(.horizontal, 18).padding(.vertical, 9)
            .frame(maxWidth: .infinity).background(.regularMaterial)
        }
    }

    private var aiNote: String {
        if ws.busy { return ws.t("Checking the evidence. Local rules are shown while you wait.", "جارٍ فحص الأدلة. تظهر القواعد المحلية أثناء الانتظار.") }
        if ws.modelFailed { return ws.t("No validated model result. Showing the local plan.", "لم يتم اعتماد نتيجة النموذج. تظهر الخطة المحلية.") }
        if !Planner.modelAvailable { return ws.t("Local rules are active. The optional model needs a supported device with Apple Intelligence enabled.", "القواعد المحلية مفعلة. يحتاج النموذج الاختياري إلى جهاز يدعم Apple Intelligence مع تفعيله.") }
        return ws.t("Optional. Swift checks the model’s grouping, tool requests and recommendation.", "اختياري. يتحقق التطبيق من التصنيف وطلبات الأدوات والتوصية.")
    }

    private var header: some View {
        HStack(spacing: 11) {
            VStack(alignment: .leading, spacing: 1) {
                Text("SprintTriage").font(.title.bold()).tracking(-0.8)
                Text(ws.t("Sprint 01  /  Sample workspace", "الدورة ٠١  /  مساحة تجريبية"))
                    .font(.caption.weight(.medium)).foregroundStyle(.secondary)
            }
            Spacer()
            Button { ws.arabic.toggle() } label: {
                Text(ws.arabic ? "English" : "العربية").font(.subheadline.weight(.semibold)).padding(5)
            }
            .buttonBorderShape(.capsule).buttonStyle(.bordered).accessibilityIdentifier("language")
        }.padding(.vertical, 6)
    }

    private var capacityTitle: some View {
        Label(ws.t("Capacity", "الوقت المتاح"), systemImage: "calendar")
            .font(.subheadline.weight(.medium)).fixedSize(horizontal: true, vertical: false)
    }
    private var capacityPicker: some View {
        @Bindable var ws = ws
        return Picker(ws.t("Developer time", "وقت التطوير"), selection: $ws.days) {
            Text(ws.duration(3)).tag(3)
            Text(ws.duration(1)).tag(1)
        }.pickerStyle(.segmented)
    }

    private func feedback(_ plan: Proposal) -> some View {
        Button { ws.panel = .feedback } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(ws.t("Feedback", "البلاغات")).font(.headline)
                    Spacer()
                    Text(ws.t("Review \(ws.reports.count)", "عرض \(ws.reports.count)"))
                        .font(.subheadline.weight(.medium)).foregroundStyle(.blue)
                    Image(systemName: "chevron.forward").font(.caption.bold()).foregroundStyle(.blue)
                }
                ForEach([Topic.theme, .accessibility, .other], id: \.self) { topic in
                    let count = plan.groups.values.filter { $0 == topic }.count
                    if count > 0 {
                        HStack(spacing: 10) {
                            Text(ws.topic(topic)).font(.subheadline)
                                .frame(minWidth: size.isAccessibilitySize ? 0 : 88, alignment: .leading)
                            if !size.isAccessibilitySize {
                                HStack(spacing: 3) {
                                    ForEach(0..<max(6, plan.groups.values.filter { $0 != .other }.count, count), id: \.self) { index in
                                        RoundedRectangle(cornerRadius: 3).fill(index < count ?
                                            (topic == .accessibility ? Color.warningRose : Color.sprintBlue) : .secondary.opacity(0.16))
                                    }
                                }.frame(height: 10).accessibilityHidden(true)
                            } else { Spacer() }
                            Text("\(count)").font(.subheadline.bold().monospacedDigit())
                        }
                    }
                }
            }.contentShape(Rectangle())
        }.buttonStyle(.plain).panel().accessibilityIdentifier("feedback")
    }
}

private struct DecisionCard: View {
    @Environment(Workspace.self) private var ws
    let plan: Proposal
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(plan.isLive ? ws.t("ON-DEVICE AI", "نموذج الجهاز") : ws.t("LOCAL RULES", "قواعد محلية"),
                      systemImage: plan.isLive ? "sparkles" : "slider.horizontal.3")
                Spacer()
                if ws.busy { ProgressView().tint(.white) }
                else { Text(ws.duration(ws.days)) }
            }.font(.caption.bold()).foregroundStyle(Color.frost)
            Text(ws.title(plan.action)).font(.title2.bold()).tracking(-0.4)
                .fixedSize(horizontal: false, vertical: true)
            Text(ws.explanation(plan.action)).font(.subheadline)
                .foregroundStyle(.white.opacity(0.94)).fixedSize(horizontal: false, vertical: true)
            if !plan.citations.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "quote.bubble")
                    Text(plan.citations.joined(separator: "  ·  ")).lineLimit(2)
                    Spacer()
                    if plan.groups.values.contains(.accessibility) {
                        Label("Q01", systemImage: ws.verified ? "checkmark.circle.fill" : "questionmark.circle")
                    }
                }
                .font(.caption.weight(.semibold)).foregroundStyle(.white)
                .padding(.top, 4)
            }
        }
        .foregroundStyle(.white)
        .padding(19).frame(maxWidth: .infinity, alignment: .leading)
        .background {
            LinearGradient(colors: [.ink, Color(red: 0.10, green: 0.24, blue: 0.60)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Canvas { context, rect in
                for radius in stride(from: 54, through: 225, by: 13) {
                    let r = CGFloat(radius)
                    let origin = CGPoint(x: rect.width + 20, y: 0)
                    let ring = CGRect(x: origin.x - r, y: origin.y - r, width: 2*r, height: 2*r)
                    context.stroke(Path(ellipseIn: ring), with: .color(.white.opacity(0.07)), lineWidth: 1)
                }
            }
        }.clipShape(RoundedRectangle(cornerRadius: 22))
    }
}
