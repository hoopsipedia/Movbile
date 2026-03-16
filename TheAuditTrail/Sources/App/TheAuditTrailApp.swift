import SwiftUI
import SwiftData

@main
struct TheAuditTrailApp: App {
    @StateObject private var appDependencies = AppDependencies()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appDependencies.authViewModel)
                .environmentObject(appDependencies.projectViewModel)
                .environmentObject(appDependencies.listenerViewModel)
                .environmentObject(appDependencies.auditorViewModel)
                .environmentObject(appDependencies.closerViewModel)
        }
        .modelContainer(for: [
            CachedTranscript.self,
            CachedChangeOrder.self,
        ])
    }
}
