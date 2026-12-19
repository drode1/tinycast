<h1 align="center">
  <a href="https://tinycast.dev"><img src="docs/images/icon.png" alt="Tinycast app icon" width="128" height="128"></a><br>
  Tinycast
</h1>

<p align="center">
  A native macOS launcher built for productivity. Fast, lightweight, and open source.
</p>

<p align="center">
  <a href="https://tinycast.dev"><strong>Website</strong></a> ·
  <a href="#install"><strong>Install</strong></a> ·
  <a href="https://tinycast.dev/docs/"><strong>Docs</strong></a> ·
  <a href="https://tinycast.dev/support"><strong>Support</strong></a>
</p>

<p align="center">
  <a href="https://github.com/abue-ammar/tinycast/releases/latest"><picture><source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/github/release/abue-ammar/tinycast.svg?variant=ghost&amp;font=geist-mono&amp;mode=dark&amp;label=RELEASE&amp;logo=lu:Tag&amp;valueColor=60A5FA" /><img alt="Latest release" src="https://shieldcn.dev/github/release/abue-ammar/tinycast.svg?variant=ghost&amp;font=geist-mono&amp;mode=light&amp;label=RELEASE&amp;logo=lu:Tag&amp;valueColor=2563EB" /></picture></a>
  <a href="https://github.com/abue-ammar/tinycast/releases"><picture><source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/github/downloads/abue-ammar/tinycast.svg?variant=ghost&amp;font=geist-mono&amp;mode=dark&amp;label=DOWNLOADS&amp;logo=lu:CloudDownload&amp;valueColor=A78BFA" /><img alt="Total downloads" src="https://shieldcn.dev/github/downloads/abue-ammar/tinycast.svg?variant=ghost&amp;font=geist-mono&amp;mode=light&amp;label=DOWNLOADS&amp;logo=lu:CloudDownload&amp;valueColor=7C3AED" /></picture></a>
  <a href="https://github.com/abue-ammar/tinycast/actions/workflows/release.yml"><picture><source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/github/ci/abue-ammar/tinycast.svg?variant=ghost&amp;font=geist-mono&amp;mode=dark&amp;workflow=release.yml&amp;label=BUILD&amp;logo=lu:Hammer&amp;valueColor=4ADE80" /><img alt="Release build status" src="https://shieldcn.dev/github/ci/abue-ammar/tinycast.svg?variant=ghost&amp;font=geist-mono&amp;mode=light&amp;workflow=release.yml&amp;label=BUILD&amp;logo=lu:Hammer&amp;valueColor=16A34A" /></picture></a>
  <a href="https://discord.gg/v2Eeb4QQy3"><picture><source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/badge/DISCORD-JOIN.svg?variant=ghost&amp;font=geist-mono&amp;mode=dark&amp;logo=discord&amp;valueColor=A5B4FC" /><img alt="Join the Tinycast Discord" src="https://shieldcn.dev/badge/DISCORD-JOIN.svg?variant=ghost&amp;font=geist-mono&amp;mode=light&amp;logo=discord&amp;valueColor=5865F2" /></picture></a>
  <br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/badge/MACOS-26%2B.svg?variant=ghost&amp;font=geist-mono&amp;mode=dark&amp;logo=apple" /><img alt="macOS 26 or later" src="https://shieldcn.dev/badge/MACOS-26%2B.svg?variant=ghost&amp;font=geist-mono&amp;mode=light&amp;logo=apple" /></picture>
  <picture><source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/badge/SWIFT-6.svg?variant=ghost&amp;font=geist-mono&amp;mode=dark&amp;logo=swift&amp;valueColor=FB923C" /><img alt="Swift 6" src="https://shieldcn.dev/badge/SWIFT-6.svg?variant=ghost&amp;font=geist-mono&amp;mode=light&amp;logo=swift&amp;valueColor=EA580C" /></picture>
  <a href="LICENSE"><picture><source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/badge/LICENSE-AGPL--3.0.svg?variant=ghost&amp;font=geist-mono&amp;mode=dark&amp;logo=lu:Scale" /><img alt="License: AGPL-3.0" src="https://shieldcn.dev/badge/LICENSE-AGPL--3.0.svg?variant=ghost&amp;font=geist-mono&amp;mode=light&amp;logo=lu:Scale" /></picture></a>
</p>

<p align="center">
  <img src="docs/screenshot.jpg" alt="Tinycast command palette">
</p>

Built with SwiftUI and AppKit. No dependencies, no Electron, no telemetry. It runs your Raycast
extensions, too.

[Explore all features →](https://tinycast.dev/#features)

For anything private, feel free to email [hello@tinycast.dev](mailto:hello@tinycast.dev).

## Install

> [!NOTE]
> This is **drode1/tinycast**, a fork of [abue-ammar/tinycast](https://github.com/abue-ammar/tinycast).
> It adds three things on top of upstream:
>
> - **Vim navigation bindings.** Settings → General → Navigation Bindings → **Vim** makes
>   ⌃J/⌃K move down/up and ⌃H/⌃L left/right in every list, grid and menu. The Emacs chords
>   (⌃N/⌃P/⌃F/⌃B) keep working. In extension editors and text forms ⌃H/⌃J/⌃K/⌃L stay with the
>   text field.
> - **Exact ⌘K and ⌘P.** The palette's own ⌘K (Actions) and ⌘P (filter) no longer swallow
>   ⌘⌥K, ⌘⌥P, ⌘⇧P and the like, so an extension's own shortcut such as Bitwarden's
>   ⌘⌥P (Paste Password) reaches the extension.
> - **Raycast extensions stay.** Upstream removed them after 0.22.0 in favour of its own native
>   extensions. This fork keeps the JavaScriptCore runtime, so extensions from the Raycast Store
>   and from GitHub keep installing and running, and the launcher no longer shows the
>   "Raycast extensions will be removed" notice.

### Raycast extensions in this fork

Upstream replaced the Raycast runtime with a native extension host
([#2143](https://github.com/abue-ammar/tinycast/pull/2143)), removed the old extension data
([#2144](https://github.com/abue-ammar/tinycast/pull/2144)) and restructured the project around it.
This fork stays on the 0.22 base on purpose:

- it does **not** merge upstream's main after 0.22.0; useful upstream fixes are cherry-picked by hand;
- Raycast extensions are installed from Settings → Extensions as before, straight from the Raycast
  Store and the `raycast/extensions` GitHub repository; nothing depends on upstream's servers;
- simple scripts also work as Custom Commands, which import Raycast Script Commands.

Do not install or open an official Tinycast newer than 0.22.0 on the same Mac. It shares the bundle
id, and on first launch it asks what to do with the Raycast extensions: **Remove** deletes them and
their data, **Keep** replaces this fork with the official 0.22.0 build.

### Install the fork with Homebrew

On an Apple silicon Mac with macOS 26 or newer. Remove the official cask first, because both
install `Tinycast.app`:

```sh
brew uninstall --cask tinycast tinycast@beta 2>/dev/null
brew tap drode1/tinycast https://github.com/drode1/tinycast
brew install --cask drode1/tinycast/tinycast
```

The official cask is also called `tinycast`, so always use the full name `drode1/tinycast/tinycast`
when installing. Update with `brew upgrade --cask drode1/tinycast/tinycast`. Settings, extensions and history carry over from
the official build, because the bundle id stays the same.

The fork is built by the **Fork release** workflow (`.github/workflows/fork-release.yml`) and
signed ad hoc, not with a Developer ID, so:

- the cask clears the quarantine flag after install, and macOS may ask for Accessibility again
  after an update;
- iCloud sync is not available;
- the in-app updater does not update the fork; Homebrew does.

### Official build

```sh
brew install --cask tinycast
brew install --cask tinycast@beta
```

Or download the notarized DMG from [Releases](https://github.com/abue-ammar/tinycast/releases)
and drag `Tinycast.app` to `/Applications`.

**Intel Mac?** [View release](https://github.com/abue-ammar/tinycast/releases/tag/v0.19.1)

## Support

Tinycast is free and stays free. If it earns a place on your Mac, consider supporting its
development. Thank you!

<p align="center">
  <a href="https://tinycast.dev/support"><picture><source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/badge/SUPPORT-CARD.svg?variant=outline&amp;size=lg&amp;font=geist-mono&amp;mode=dark&amp;logo=lu:CircleDollarSign&amp;logoColor=A78BFA&amp;valueColor=A78BFA" /><img alt="Support by card payment" src="https://shieldcn.dev/badge/SUPPORT-CARD.svg?variant=outline&amp;size=lg&amp;font=geist-mono&amp;mode=light&amp;logo=lu:CircleDollarSign&amp;logoColor=7C3AED&amp;valueColor=7C3AED" /></picture></a>
  <a href="https://tinycast.dev/support?method=crypto"><picture><source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/badge/SUPPORT-CRYPTO.svg?variant=outline&amp;size=lg&amp;font=geist-mono&amp;mode=dark&amp;logo=lu:Bitcoin&amp;logoColor=FBBF24&amp;valueColor=FBBF24" /><img alt="Support with crypto" src="https://shieldcn.dev/badge/SUPPORT-CRYPTO.svg?variant=outline&amp;size=lg&amp;font=geist-mono&amp;mode=light&amp;logo=lu:Bitcoin&amp;logoColor=B45309&amp;valueColor=B45309" /></picture></a>
</p>

## License

Tinycast is licensed under the [AGPL-3.0 license](LICENSE).
