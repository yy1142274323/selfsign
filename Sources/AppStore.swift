import Foundation
import SwiftUI
import SideSign

@MainActor
final class AppStore: ObservableObject {
    @Published var account: AppleAccount?
    @Published var apps: [SignedApp] = []
    @Published var needsTwoFactor = false
    @Published var lastError: String?
    @Published var isWorking = false

    /// anisette 数据源：用公共服务器（我们的自建容器从未成功 provisioning 过，
    /// 生成的 cpim 会被 Apple 判为无效 → -29003 environment mismatch）
    let anisetteURL = "https://ani.sidestore.io"

    /// Apple 请求的中转站（国内直连 gsa.apple.com 不通）
    let proxyBase = "https://ani.oooai.org"

    private let appsKey = "signed_apps"

    /// 2FA 时暂存，等用户在界面上填验证码
    private var pendingEmail: String?
    private var pendingPassword: String?

    init() {
        account = AppleAccount.load()
        loadApps()
    }

    func bootstrap() async {}

    // MARK: - 登录

    func signIn(email: String, password: String, twoFactorCode: String) async {
        lastError = nil
        isWorking = true
        defer { isWorking = false }

        do {
            let account = try await AuthService.shared.signIn(
                email: email,
                password: password,
                anisetteURL: anisetteURL,
                verification: makeVerificationHandler(code: twoFactorCode)
            )
            self.account = account
            account.save()
            needsTwoFactor = false
        } catch {
            let msg = (error as NSError).localizedDescription
            lastError = msg.isEmpty ? "\(error)" : msg
        }
    }

    /// SideSign 需要验证码时会回调这里。
    /// 第一版策略：回调里直接抛「需要验证码」，让界面切到输入框；
    /// 用户填完再调一次 signIn。
    private func makeVerificationHandler(code: String) -> DeveloperPortal.VerificationHandler? {
        guard !code.isEmpty else { return nil }
        return { request in
            // TODO: 按 request.deliveryMode 组装 TwoFactorResponse
            throw SignerError.signingFailed("2FA 响应组装待接入")
        }
    }

    func signOut() {
        AppleAccount.clear()
        account = nil
        needsTwoFactor = false
    }

    // MARK: - 应用

    func importIPA(from url: URL) async {
        lastError = nil
        isWorking = true
        defer { isWorking = false }

        let granted = url.startAccessingSecurityScopedResource()
        defer { if granted { url.stopAccessingSecurityScopedResource() } }

        do {
            let meta = try IPAMetadata.read(from: url)
            throw SignerError.signingFailed("签名流程待接入（已读到 \(meta.name) v\(meta.version)）")
        } catch {
            lastError = (error as NSError).localizedDescription
        }
    }

    func remove(_ app: SignedApp) {
        apps.removeAll { $0.id == app.id }
        saveApps()
    }

    private func loadApps() {
        guard let data = UserDefaults.standard.data(forKey: appsKey),
              let decoded = try? JSONDecoder().decode([SignedApp].self, from: data) else { return }
        apps = decoded
    }

    private func saveApps() {
        if let data = try? JSONEncoder().encode(apps) {
            UserDefaults.standard.set(data, forKey: appsKey)
        }
    }
}
