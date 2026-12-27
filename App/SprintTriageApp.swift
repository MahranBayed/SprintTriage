import SwiftUI
import SwiftData
import TriageCore

@main
struct SprintTriageApp: App {
    private let container: ModelContainer?
    @State private var workspace: Workspace?

    init() {
        let testing = ProcessInfo.processInfo.arguments.contains("-ui-testing")
        let config = ModelConfiguration(isStoredInMemoryOnly: testing, groupContainer: .none, cloudKitDatabase: .none)
        let storage = try? ModelContainer(for: SavedTicket.self, configurations: config)
        container = storage
        _workspace = State(initialValue: storage.map { Workspace(context: $0.mainContext, testing: testing) })
    }

    var body: some Scene {
        WindowGroup {
            if let workspace {
                TriageRoot(workspace: workspace)
            } else {
                ContentUnavailableView("Local storage unavailable", systemImage: "internaldrive.trianglebadge.exclamationmark",
                                       description: Text("Check available storage, then reopen SprintTriage."))
            }
        }
    }
}

struct TriageRoot: View {
    @Environment(\.scenePhase) private var phase
    @Bindable var workspace: Workspace
    var body: some View {
        let job = workspace.job
        NavigationStack {
            PlanView()
                .sheet(item: $workspace.panel) { panel in
                    ReviewSheet(panel: panel)
                        .presentationDragIndicator(.visible)
                }
                .alert("SprintTriage", isPresented: Binding(get: { workspace.failure != nil },
                                                          set: { if !$0 { workspace.failure = nil } })) {
                    Button("OK") { workspace.failure = nil }
                } message: { Text(workspace.failure ?? "") }
        }
        .environment(workspace)
        .environment(\.locale, Locale(identifier: workspace.arabic ? "ar" : "en"))
        .environment(\.layoutDirection, workspace.arabic ? .rightToLeft : .leftToRight)
        .task(id: job) { await workspace.run(job) }
        .onChange(of: phase) { _, new in if new == .active { workspace.refresh() } }
    }
}
