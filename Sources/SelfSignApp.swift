import SwiftUI

@main
struct SelfSignApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        Group {
            if store.account == nil {
                LoginView()
            } else {
                AppListView()
            }
        }
        .task {
            await store.bootstrap()
        }
    }
}
