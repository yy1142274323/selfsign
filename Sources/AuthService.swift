import Foundation
import SideSign
import AnisetteKit

/// Apple 登录：anisette 由 AnisetteKit 抓，登录协议由 SideSign 跑
final class AuthService {
    static let shared = AuthService()
    private init() {}

    enum LoginResult {
        case needsTwoFactor
        case success(AppleAccount)
    }

    /// 一次性拿到 anisette 数据
    /// - Parameter serverURL: 我们的 anisette 服务（已内置）
    func fetchAnisette(serverURL: String) async throws -> AnisetteData {
        guard let url = URL(string: serverURL) else {
            throw SignerError.signingFailed("anisette 地址无效")
        }

        // 1. 先问服务器「你是谁」——client_info / user_agent
        //    Apple 从 2026-10 起会校验：anisette 数据 provision 时的平台身份，
        //    必须和后续请求头里的 X-Mme-Client-Info 一致，否则 PTM/TK 阶段 401。
        let identity = try await fetchServerIdentity(base: serverURL)
        print("[SelfSign] server identity: \(identity.clientInfo)")

        let provider = RemoteAnisetteDataProvider(serverURL: url)

        // 关键：每次登录前清掉本地缓存的 provisioning 状态
        // （之前失败尝试留下的坏 blob 会让 Apple 一直 401）
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("selfsign-anisette", isDirectory: true)
        try? FileManager.default.removeItem(at: tmp)
        try? FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)

        // 2. 关键：用 AnisetteKit 自带的「新系统」身份（macOS 26.6）
        //    Apple 2026-10 之后要求 client_info 里的系统版本足够新，
        //    旧版本（macOS 13.1 甚至 10.12）会被判 -29003 / -80045。
        //    iloader v2.4.3（2026-12-02）正是靠「改用更新的 macOS 版本」修好的。
        let lookupURL = URL(string: "https://ani.oooai.org/gsa/grandslam/GsService2/lookup")
            ?? URL(string: "https://gsa.apple.com/grandslam/GsService2/lookup")!

        let client = try AnisetteClient(
            provisioningDir: tmp,
            lookupURL: lookupURL,
            provider: provider
        )

        // 每次登录生成全新 identifier（配合「Reset Anisette State」）
        let identifier = UUID()
        print("[SelfSign] fresh anisette identifier: \(identifier.uuidString)")

        let (headers, _) = try await client.getAnisetteData(identifier: identifier)

        var data = try AnisetteDataManager.validateAndCreateAnisetteData(from: headers)
        // 强制使用新版本身份，覆盖服务端返回的旧值
        data.clientInfo = AnisetteConstants.defaultClientInfo
        data.userAgent = AnisetteConstants.defaultUserAgent
        return data
    }

    /// 从 anisette 服务读取真实的平台身份
    private func fetchServerIdentity(base: String) async throws -> (clientInfo: String, userAgent: String) {
        guard let url = URL(string: base + "/v3/client_info") else {
            throw SignerError.signingFailed("anisette 地址无效")
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 20
        let (data, _) = try await URLSession.shared.data(for: req)

        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let ci = obj["client_info"] as? String,
              let ua = obj["user_agent"] as? String
        else {
            throw SignerError.signingFailed("anisette 服务返回异常")
        }
        return (ci, ua)
    }

    /// 完整登录（含 2FA 回调）
    func signIn(email: String,
                password: String,
                anisetteURL: String,
                verification: DeveloperPortal.VerificationHandler?) async throws -> AppleAccount {

        let anisette = try await fetchAnisette(serverURL: anisetteURL)
        print("[SelfSign] anisette ok: machineID=\(anisette.machineID.prefix(12))...")

        let session = try await DeveloperPortal.shared.authenticate(
            appleID: email,
            password: password,
            anisetteData: anisette,
            xcodeVersion: "14.0",
            verificationHandler: verification
        )

        // team 信息需要额外调 fetchTeams，第一版先存账号身份
        let acc = session.account
        let display = acc.name.isEmpty ? email : acc.name

        return AppleAccount(
            email: acc.appleID.isEmpty ? email : acc.appleID,
            teamID: acc.identifier,
            teamName: display,
            displayName: display,
            hasSession: true
        )
    }

    /// 设备级稳定 UUID：一个设备固定一个 anisette 身份，避免每次登录都重新 provision
    private static func stableIdentifier() -> UUID {
        let key = "anisette_identifier"
        if let s = UserDefaults.standard.string(forKey: key), let u = UUID(uuidString: s) {
            return u
        }
        let u = UUID()
        UserDefaults.standard.set(u.uuidString, forKey: key)
        return u
    }
}
