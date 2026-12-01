import Foundation

/// IPA 签名与安装
final class SignService {
    static let shared = SignService()
    private init() {}

    func signAndInstall(ipaURL: URL,
                        metadata: IPAMetadata,
                        anisetteURL: String) async throws -> SignedApp {
        // TODO: 1) 解包 2) 替换描述文件 3) zsign 签名 4) 通过安装通道写入设备
        throw SignerError.signingFailed("签名流程待接入")
    }
}
