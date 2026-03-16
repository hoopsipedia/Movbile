import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authViewModel: AuthViewModel

    var body: some View {
        Group {
            if authViewModel.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            ProjectListView()
                .tabItem {
                    Label("Projects", systemImage: "folder")
                }

            ListenerView()
                .tabItem {
                    Label("Record", systemImage: "mic")
                }

            ChangeOrderListView()
                .tabItem {
                    Label("Orders", systemImage: "doc.text")
                }
        }
    }
}
