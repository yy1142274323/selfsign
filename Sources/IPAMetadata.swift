import Foundation
import ZIPFoundation

/// 从 IPA 里读出展示用的元信息（不落地解压，直接流式读 zip 条目）
struct IPAMetadata {
    var name: String
    var bundleIdentifier: String
    var version: String
    var minimumOS: String

    static func read(from url: URL) throws -> IPAMetadata {
        guard let archive = Archive(url: url, accessMode: .read) else {
            throw SignerError.invalidIPA("不是合法的 zip / IPA")
        }

        // 找 Payload/<Something>.app/Info.plist
        var target: Entry?
        for entry in archive {
            let p = entry.path
            guard p.hasPrefix("Payload/"), p.hasSuffix(".app/Info.plist") else { continue }
            // 只取主 app，不要 PlugIns 里的扩展
            let parts = p.split(separator: "/")
            if parts.count == 3 {
                target = entry
                break
            }
        }

        guard let entry = target else {
            throw SignerError.invalidIPA("包里找不到 Info.plist")
        }

        var data = Data()
        _ = try archive.extract(entry) { chunk in data.append(chunk) }

        guard let dict = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else {
            throw SignerError.invalidIPA("Info.plist 解析失败")
        }

        let name = (dict["CFBundleDisplayName"] as? String)
            ?? (dict["CFBundleName"] as? String)
            ?? "Unknown"
        let bid = (dict["CFBundleIdentifier"] as? String) ?? ""
        let ver = (dict["CFBundleShortVersionString"] as? String) ?? "?"
        let minOS = (dict["MinimumOSVersion"] as? String) ?? "?"

        guard !bid.isEmpty else {
            throw SignerError.invalidIPA("缺少 CFBundleIdentifier")
        }
        return IPAMetadata(name: name, bundleIdentifier: bid, version: ver, minimumOS: minOS)
    }
}
