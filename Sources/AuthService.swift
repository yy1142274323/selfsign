import Foundation
import SwiftUI
import SideSign

/// Apple 登录：直接调用 SideSign 的实现（SRP 握手、2FA、token 全在库里）
final class AuthService {
    static let shared = AuthService()
    private init() {}

    enum LoginResult {
        case needsTwoFactor
        case success(AppleAccount)
    }

    /// 登录中的会话状态，2FA 时需要复用
    private var pendingEmail: String?
    private var pendingPassword: String?

    func login(email: String,
               password: String,
               twoFactorCode: String?,
               anisetteURL: String) async throws -> LoginResult {

        // 2FA 阶段：直接把验证码喂给待处理的 continuation
        if let code = twoFactorCode {
            return try await continueWithTwoFactor(code: code)
        }

        pendingEmail = email
        pendingPassword = password

        // TODO: 接 SideSign 的 authenticate
        // 1. 用 RemoteAnisetteDataProvider(serverURL: ani.oooai.org) 拿 AnisetteData
        // 2. DeveloperPortal.shared.authenticate(appleID:password:anisetteData:xcodeVersion:verificationHandler:)
        // 3. verificationHandler 里弹出输入框，等待用户输入验证码
        throw SignerError.signingFailed("登录流程接入中（SideSign 依赖已就位）")
    }

    private func continueWithTwoFactor(code: String) async throws -> LoginResult {
        throw SignerError.signingFailed("2FA 流程接入中")
    }
}
