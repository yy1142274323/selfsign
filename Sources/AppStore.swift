import Foundation
import SwiftUI
import UIKit

@MainActor
final class AppStore: ObservableObject {
    @Published var account: AppleAccount?
    @Published var apps: [SignedApp] = []
    @Published var needsTwoFactor = false
    @Published var lastError: String?
    @Published var isWorking = false

    /// 内置的 anisette 服务，用户不用填
    let anisetteURL = "https://ani.oooai.org"

    private let appsKey = "signed_apps"

    init() {
        account = AppleAccount.load()
        loadApps()
    }

    func bootstrap() async {
        // 检查有没有过期的应用，标一下
        for i in apps.indices where apps[i].expiresAt <= Date() {
            // 只标记，不删除
        }
    }

    // MARK: - 账号

    func signIn(email: String, password: String, twoFactorCode: String) async {
        lastError = nil
        isWorking = true
        defer { isWorking = false }

        do {
            let result = try await AuthService.shared.login(
                email: email,
                password: password,
                twoFactorCode: twoFactorCode.isEmpty ? nil : twoFactorCode,
                anisetteURL: anisetteURL
            )
            switch result {
            case .needsTwoFactor:
                needsTwoFactor = true
            case .success(let account):
                self.account = account
                account.save()
                needsTwoFactor = false
            }
        } catch {
            lastError = error.localizedDescription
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
            let signed = try await SignService.shared.signAndInstall(
                ipaURL: url,
                metadata: meta,
                anisetteURL: anisetteURL
            )
            apps.append(signed)
            saveApps()
        } catch {
            lastError = error.localizedDescription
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
