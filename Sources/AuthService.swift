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

        let provider = RemoteAnisetteDataProvider(serverURL: url)

        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("selfsign-anisette", isDirectory: true)
        try? FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)

        // 关键：Apple 的 lookup 端点默认直连 gsa.apple.com，国内连不上会拿到坏数据，
        // 后面换 ptm/tk 时 Apple 直接 401。这里改走我们服务器上的 /gsa/ 反代。
        let lookupURL = URL(string: serverURL + "/gsa/grandslam/GsService2/lookup")
            ?? URL(string: "https://gsa.apple.com/grandslam/GsService2/lookup")!

        let client = try AnisetteClient(
            provisioningDir: tmp,
            lookupURL: lookupURL,
            provider: provider
        )

        // identifier 一旦确定就不要变，服务端按它区分 provisioning blob
        let identifier = Self.stableIdentifier()
        let (headers, _) = try await client.getAnisetteData(identifier: identifier)

        return try AnisetteDataManager.validateAndCreateAnisetteData(from: headers)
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
