# Updated by .github/workflows/fork-release.yml on every fork release.
cask "tinycast-vim" do
  version "0.22.0-vim.3"
  sha256 "776675b9957ba8276f62bff0945c8f0de273a05364ce814bbae7ff646cb57fbf"

  url "https://github.com/drode1/tinycast/releases/download/v#{version}/Tinycast-#{version}.dmg"
  name "Tinycast (drode1 fork)"
  desc "Tinycast launcher fork that keeps Raycast extensions, with Vim bindings and exact ⌘K/⌘P"
  homepage "https://github.com/drode1/tinycast"

  livecheck do
    url :url
    strategy :github_latest
    regex(/^v?(\d+(?:\.\d+)+-vim\.\d+)$/i)
  end

  depends_on arch: :arm64
  depends_on macos: ">= :tahoe"

  conflicts_with cask: ["tinycast", "tinycast@beta"]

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
