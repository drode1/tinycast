<h1 align="center">
  <img src="docs/images/icon.png" alt="Tinycast app icon" width="128" height="128"><br>
  Tinycast (drode1 fork)
</h1>

<p align="center">
  A fork of <a href="https://github.com/abue-ammar/tinycast">abue-ammar/tinycast</a>, the native macOS launcher,<br>
  with Vim navigation, exact shortcuts and Raycast extensions kept.
</p>

<p align="center">
  <strong>English</strong> · <a href="README.ru.md">Русский</a>
</p>

<p align="center">
  <a href="https://github.com/drode1/tinycast/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/drode1/tinycast?sort=semver&amp;display_name=tag&amp;label=release"></a>
  <a href="https://github.com/drode1/tinycast/actions/workflows/fork-release.yml"><img alt="Release build" src="https://img.shields.io/github/actions/workflow/status/drode1/tinycast/fork-release.yml?branch=main&amp;label=build"></a>
  <img alt="macOS 26 or later" src="https://img.shields.io/badge/macOS-26%2B-black?logo=apple">
  <a href="LICENSE"><img alt="License: AGPL-3.0" src="https://img.shields.io/badge/license-AGPL--3.0-blue"></a>
</p>

<p align="center">
  <img src="docs/screenshot.jpg" alt="Tinycast command palette">
</p>

## About this fork

This is **drode1/tinycast**, a personal fork of [Tinycast](https://github.com/abue-ammar/tinycast)
by Md Abue Ammar. Tinycast is a fast native launcher built with SwiftUI and AppKit: no
dependencies, no Electron, no telemetry. Everything below the list of changes behaves like the
upstream 0.22.0 release; see the [upstream docs](https://tinycast.dev/docs/) for the features.

## What the fork adds

- **Vim navigation bindings.** Settings → General → Navigation Bindings → **Vim**: ⌃J/⌃K move
  down/up and ⌃H/⌃L left/right in every list, grid and menu. The Emacs chords ⌃N/⌃P/⌃F/⌃B keep
  working, and in extension editors and text forms ⌃H/⌃J/⌃K/⌃L stay with the text field. The
  setting is part of the settings file (`general.navigationBindings`), backups and sync.
- **Raycast extensions stay.** Upstream replaced the Raycast runtime with its own native extension
  host after 0.22.0 ([#2143](https://github.com/abue-ammar/tinycast/pull/2143),
  [#2144](https://github.com/abue-ammar/tinycast/pull/2144)). This fork keeps the JavaScriptCore
  runtime, so extensions from the Raycast Store and the `raycast/extensions` repository keep
  installing and running.
- **Mini calendar.** Settings → Calendar → **Mini Calendar**: a month grid with event dots in its
  own menu bar item, the day's events and reminders under it, and a form for new ones. The
  **Mini Calendar** command shows the same month in the palette and takes a global shortcut.
  Details: [docs/features/mini-calendar.md](docs/features/mini-calendar.md).
- **Install with Homebrew** from the fork's own tap, built by the **Fork release** workflow.

## What the fork fixes

- **⌘K and ⌘P fire only as bare ⌘ chords.** The palette's Actions (⌘K) and filter (⌘P) used to
  catch ⌘⌥K, ⌘⌥P, ⌘⇧P and similar chords too. Now those reach the extension, so Bitwarden's
  ⌘⌥P (Paste Password) pastes the password instead of opening the folder picker
  ([upstream discussion #1970](https://github.com/abue-ammar/tinycast/discussions/1970)).
- **No "Raycast extensions will be removed" notice** in the launcher, since the extensions stay.
- **Password paste works again.** Paste from a password manager lands in password fields: upstream
  [#2117](https://github.com/abue-ammar/tinycast/pull/2117) refused ⌘V while a password field had
  focus.
- **About shows the fork:** its repository, its maintainer and the original project, without the
  upstream website, Discord, X and Support links. No Support menu items or reminder window either,
  and Changelog opens this fork's releases.

## Install

On an Apple silicon Mac with macOS 26 or newer. Remove the official cask first, because both
install `Tinycast.app`:

```sh
brew uninstall --cask tinycast tinycast@beta 2>/dev/null
brew tap drode1/tinycast https://github.com/drode1/tinycast
brew install --cask drode1/tinycast/tinycast
```

The official cask is also called `tinycast`, so always use the full name
`drode1/tinycast/tinycast`. Update with `brew upgrade --cask drode1/tinycast/tinycast`.
Settings, extensions and history carry over from the official build, because the bundle id is the
same.

Things to know:

- The build is signed with the fork's own self-signed certificate, not with a Developer ID, and it
  is not notarized. The cask clears the quarantine flag; a DMG downloaded by hand needs
  right-click → Open the first time. Because the certificate stays the same, macOS keeps the
  Accessibility grant across updates. After moving from an ad hoc build (0.22.3 and earlier), grant
  Accessibility once more: remove Tinycast from the list in System Settings and add it again.
- iCloud sync is not available.
- Check for Updates looks at this fork's releases. Its **Update** button copies
  `brew upgrade --cask drode1/tinycast/tinycast` for you to run in Terminal.
- Do not install or open an official Tinycast newer than 0.22.0 on the same Mac. It shares the
  bundle id and on first launch offers to remove the Raycast extensions or replace this fork.

## Releasing

Once, on your Mac: `./Scripts/fork-create-signing-identity.sh` creates the fork's signing
certificate, keeps a copy in your login keychain and stores it as the `FORK_SIGNING_P12_BASE64` and
`FORK_SIGNING_P12_PASSWORD` Actions secrets. Without them the workflow falls back to ad hoc signing.

Actions → **Fork release** → Run workflow, with a new version such as `0.22.1`. The workflow runs
the fork's tests, builds and packages `Tinycast-<version>.dmg`, publishes the GitHub release
`v<version>` and points `Casks/tinycast.rb` at it. Each release needs a new version number. The
`runner` input can build on your own Mac registered as a self-hosted runner when GitHub's macOS
runners are busy.

Upstream's own workflows (release, website, mirror, triage) were removed: they need upstream's
signing and hosting secrets.

## Upstream

Tinycast is made by [Md Abue Ammar](https://github.com/abue-ammar). The fork does not merge
upstream main after 0.22.0; useful fixes are cherry-picked by hand. To support the original
project, see [tinycast.dev/support](https://tinycast.dev/support).

## License

[AGPL-3.0](LICENSE), like upstream.
