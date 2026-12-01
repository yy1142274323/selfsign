import Foundation

/// anisette 数据的获取与 Apple 登录（GrandSlam）
/// 借鉴 AltSign 的协议实现，重写为本项目所需的最小集合
final class AuthService {
    static let shared = AuthService()
    private init() {}

    enum LoginResult {
        case needsTwoFactor
        case success(AppleAccount)
    }

    private var pendingEmail: String?
    private var pendingSession: GsaSession?

    /// 第一步：拿 anisette，然后向 Apple 发起登录
    func login(email: String,
               password: String,
               twoFactorCode: String?,
               anisetteURL: String) async throws -> LoginResult {

        let headers = try await fetchAnisette(base: anisetteURL)

        if let code = twoFactorCode, let session = pendingSession {
            return try await submitTwoFactor(code: code, session: session)
        }

        let body = GsaSession.buildAuthBody(email: email, password: password)
        let resp = try await postGrandSlam(body: body, headers: headers, endpoint: "https://gsa.apple.com/grandslam/GsService2")

        guard let parsed = try? GsaSession.parse(resp) else {
            throw SignerError.signingFailed("Apple 返回无法解析")
        }

        switch parsed.status {
        case .twoFactorRequired:
            pendingEmail = email
            pendingSession = parsed
            return .needsTwoFactor
        case .success:
            guard let account = parsed.toAccount(email: email) else {
                throw SignerError.signingFailed("登录成功但拿不到 team")
            }
            pendingSession = nil
            pendingEmail = nil
            return .success(account)
        case .failure(let msg):
            throw SignerError.signingFailed(msg)
        }
    }

    private func submitTwoFactor(code: String, session: GsaSession) async throws -> LoginResult {
        let headers = try await fetchAnisette(base: session.anisetteBaseURL)
        let body = session.buildTwoFactorBody(code: code)
        let resp = try await postGrandSlam(body: body, headers: headers, endpoint: "https://gsa.apple.com/grandslam/GsService2/validate")
        guard let parsed = try? GsaSession.parse(resp), let account = parsed.toAccount(email: pendingEmail ?? "") else {
            throw SignerError.signingFailed("验证码校验失败")
        }
        pendingSession = nil
        pendingEmail = nil
        return .success(account)
    }

    // MARK: - anisette

    struct AnisetteHeaders {
        var clientInfo: String
        var userAgent: String
    }

    private func fetchAnisette(base: String) async throws -> AnisetteHeaders {
        guard let url = URL(string: base + "/v3/client_info") else {
            throw SignerError.signingFailed("anisette 地址无效")
        }
        let (data, _) = try await URLSession.shared.data(from: url)
        guard let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let ci = obj["client_info"] as? String,
              let ua = obj["user_agent"] as? String else {
            throw SignerError.signingFailed("anisette 服务返回异常")
        }
        return AnisetteHeaders(clientInfo: ci, userAgent: ua)
    }

    private func postGrandSlam(body: String,
                               headers: AnisetteHeaders,
                               endpoint: String) async throws -> Data {
        guard let url = URL(string: endpoint) else {
            throw SignerError.signingFailed("端点无效")
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("text/x-xml-plist", forHTTPHeaderField: "Content-Type")
        req.setValue(headers.clientInfo, forHTTPHeaderField: "X-MMe-Client-Info")
        req.setValue(headers.userAgent, forHTTPHeaderField: "User-Agent")
        req.httpBody = body.data(using: .utf8)
        let (data, _) = try await URLSession.shared.data(for: req)
        return data
    }
}

/// GrandSlam 会话（简化占位，字段按实际协议补）
struct GsaSession {
    enum Status {
        case success
        case twoFactorRequired
        case failure(String)
    }

    var status: Status
    var anisetteBaseURL: String = "https://ani.oooai.org"

    static func buildAuthBody(email: String, password: String) -> String {
        // TODO: 按 GrandSlam 协议生成完整 XML
        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0"><dict>
        <key>o</key><string>init</string>
        <key>u</key><string>\(email)</string>
        <key>ps</key><string>\(password)</string>
        </dict></plist>
        """
    }

    static func parse(_ data: Data) -> GsaSession {
        // TODO: 解析 Apple 返回的 plist
        GsaSession(status: .failure("协议解析待实现"))
    }

    func buildTwoFactorBody(code: String) -> String { "" }

    func toAccount(email: String) -> AppleAccount? { nil }
}
