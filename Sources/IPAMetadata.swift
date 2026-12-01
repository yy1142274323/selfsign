import Foundation

/// 从 IPA 里读出展示用的元信息
struct IPAMetadata {
    var name: String
    var bundleIdentifier: String
    var version: String
    var minimumOS: String

    static func read(from url: URL) throws -> IPAMetadata {
        // 用系统解压能力读 Payload/*.app/Info.plist
        let work = FileManager.default.temporaryDirectory
            .appendingPathComponent("ipa-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: work) }

        let unzip = Process()
        unzip.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        unzip.arguments = ["-q", url.path, "Payload/*.app/Info.plist", "-d", work.path]
        try unzip.run()
        unzip.waitUntilExit()

        guard let enumerator = FileManager.default.enumerator(at: work, includingPropertiesForKeys: nil) else {
            throw SignerError.invalidIPA("包里没有 Info.plist")
        }
        var plistURL: URL?
        for case let f as URL in enumerator where f.lastPathComponent == "Info.plist" {
            plistURL = f
            break
        }
        guard let plistURL,
              let data = try? Data(contentsOf: plistURL),
              let dict = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else {
            throw SignerError.invalidIPA("Info.plist 读不出来")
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
