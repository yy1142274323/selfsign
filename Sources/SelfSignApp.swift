import SwiftUI

@main
struct SelfSignApp: App {
    @StateObject private var store = AppStore()

    init() {
        // 把发往 gsa.apple.com / idmsa.apple.com 的请求改道到我们的反代
        // 不装这个，anisette provisioning 会在 PPPT M-TKENDPOINT 那步 401
        AppleProxyURLProtocol.install()
    }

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
