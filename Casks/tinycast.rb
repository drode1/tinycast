# Updated by .github/workflows/fork-release.yml on every fork release.
cask "tinycast" do
  version "0.22.0"
  sha256 "67a0f4f555d7dcf0d9d4ac8e984112c167d842b8dd3ec00997209be063998609"

  url "https://github.com/drode1/tinycast/releases/download/v#{version}/Tinycast-#{version}.dmg"
  name "Tinycast (drode1 fork)"
  desc "Tinycast launcher fork that keeps Raycast extensions, with Vim bindings and exact ⌘K/⌘P"
  homepage "https://github.com/drode1/tinycast"

  livecheck do
    url :url
    strategy :github_latest
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  depends_on arch: :arm64
  depends_on macos: ">= :tahoe"

  # The official homebrew/cask tinycast has the same token; install this one by its full name,
  # drode1/tinycast/tinycast. Both install Tinycast.app, so only one can be installed.
  conflicts_with cask: "tinycast@beta"

  app "Tinycast.app"

  # The fork is ad-hoc signed and not notarized, so Gatekeeper would refuse the quarantined copy.
  postflight do
    system_command "/usr/bin/xattr",
                   args: ["-dr", "com.apple.quarantine", "#{appdir}/Tinycast.app"]
  end

  uninstall quit: "com.abueammar.tinycast"

  zap trash: [
    "~/.config/tinycast",
    "~/Library/Application Support/com.abueammar.tinycast",
    "~/Library/Caches/com.abueammar.tinycast",
    "~/Library/Preferences/com.abueammar.tinycast.plist",
  ]
end
