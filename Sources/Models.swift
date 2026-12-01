import Foundation
import SwiftUI

/// 一个已经签名并安装的应用
struct SignedApp: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var bundleIdentifier: String
    var version: String
    var ipaPath: String
    var installedAt: Date
    var expiresAt: Date
    var teamID: String
    var isAutoRefreshEnabled: Bool

    init(id: UUID = UUID(),
         name: String,
         bundleIdentifier: String,
         version: String,
         ipaPath: String,
         installedAt: Date = Date(),
         expiresAt: Date,
         teamID: String,
         isAutoRefreshEnabled: Bool = true) {
        self.id = id
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.version = version
        self.ipaPath = ipaPath
        self.installedAt = installedAt
        self.expiresAt = expiresAt
        self.teamID = teamID
        self.isAutoRefreshEnabled = isAutoRefreshEnabled
    }

    var daysLeft: Int {
        max(0, Calendar.current.dateComponents([.day], from: Date(), to: expiresAt).day ?? 0)
    }

    var hoursLeft: Int {
        max(0, Int(expiresAt.timeIntervalSinceNow / 3600))
    }

    var isExpiringSoon: Bool { daysLeft <= 1 }

    var statusText: String {
        if expiresAt <= Date() { return "已过期" }
        if hoursLeft < 24 { return "\(hoursLeft) 小时" }
        return "\(daysLeft) 天"
    }
}

/// Apple 账号登录态（只存必要字段，密码不落盘）
struct AppleAccount: Codable, Equatable {
    var email: String
    var teamID: String
    var teamName: String
    var displayName: String
    /// 会话 token，存在 Keychain，这里留空
    var hasSession: Bool

    static func load() -> AppleAccount? {
        guard let data = UserDefaults.standard.data(forKey: "account") else { return nil }
        return try? JSONDecoder().decode(AppleAccount.self, from: data)
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: "account")
        }
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: "account")
    }
}

enum SignerError: LocalizedError {
    case notLoggedIn
    case invalidIPA(String)
    case noCertificate
    case signingFailed(String)
    case installFailed(String)

    var errorDescription: String? {
        switch self {
        case .notLoggedIn:        return "还没有登录 Apple ID"
        case .invalidIPA(let s):  return "IPA 无效：\(s)"
        case .noCertificate:      return "还没有可用的签名证书"
        case .signingFailed(let s): return "签名失败：\(s)"
        case .installFailed(let s): return "安装失败：\(s)"
        }
    }
}
