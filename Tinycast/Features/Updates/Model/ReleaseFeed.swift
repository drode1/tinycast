import Foundation

struct AvailableRelease: Codable, Hashable, Sendable {
    let version: AppVersion
    let tag: String
    let assetURL: URL
    let assetSize: Int64
    let signatureURL: URL?
    let publishedAt: Date?

    /// The fork publishes only a DMG, which Homebrew installs; the in-app installer takes a zip.
    var installsWithHomebrew: Bool { assetURL.pathExtension == "dmg" }
}

/// Nothing throws: an unusable body means nothing to install, and the pump retries.
enum ReleaseFeed {
    /// The fork's own releases: upstream's would replace this build with one without its changes.
    /// The fork publishes no update zip, so Homebrew (`brew upgrade`) is what updates it.
    static let repository = "drode1/tinycast"

    /// The newest release this channel accepts, ignoring drafts and anything without a zip or DMG.
    static func newest(from data: Data, channel: ReleaseChannel) -> AvailableRelease? {
        guard let entries = try? JSONDecoder().decode([Entry].self, from: data) else { return nil }
        return
            entries
            .compactMap { release(from: $0, channel: channel) }
            .max { $0.version < $1.version }
    }

    /// The release worth offering: strictly newer than what runs.
    static func offer(_ release: AvailableRelease?, running: AppVersion) -> AvailableRelease? {
        guard let release, release.version > running else { return nil }
        return release
    }

    private static func release(from entry: Entry, channel: ReleaseChannel) -> AvailableRelease? {
        guard !entry.draft, channel.accepts(prerelease: entry.prerelease),
            let version = AppVersion(entry.tagName),
            // A tag disagreeing with the prerelease flag is a mis-published release, not an update.
            version.isPrerelease == entry.prerelease
        else { return nil }
        let archive = "Tinycast-\(version).zip"
        // A fork release carries only the DMG: still offered, and Homebrew installs it.
        let disk = "Tinycast-\(version).dmg"
        guard
            let asset = entry.assets.first(where: { $0.name == archive })
                ?? entry.assets.first(where: { $0.name == disk })
        else { return nil }
        return AvailableRelease(
            version: version,
            tag: entry.tagName,
            assetURL: asset.browserDownloadURL,
            assetSize: asset.size,
            signatureURL: entry.assets.first { $0.name == asset.name + ".sig" }?.browserDownloadURL,
            publishedAt: entry.publishedAt.flatMap { try? Date($0, strategy: .iso8601) })
    }

    private struct Entry: Decodable {
        let tagName: String
        let prerelease: Bool
        let draft: Bool
        let publishedAt: String?
        let assets: [Asset]

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
            case prerelease, draft, assets
            case publishedAt = "published_at"
        }

        struct Asset: Decodable {
            let name: String
            let size: Int64
            let browserDownloadURL: URL

            enum CodingKeys: String, CodingKey {
                case name, size
                case browserDownloadURL = "browser_download_url"
            }
        }
    }
}
