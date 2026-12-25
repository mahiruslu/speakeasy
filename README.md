<p align="center">
  <img src="docs/icon.png" width="128" alt="Speakeasy icon">
</p>

<h1 align="center">Speakeasy</h1>

<p align="center">
  <b>Speak easy.</b> Menu-bar dictation for macOS that runs entirely on your Mac.<br>
  No cloud, no account, and no Accessibility permission required.
</p>

<p align="center">
  <img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-black?logo=apple">
  <img alt="Swift 5.10" src="https://img.shields.io/badge/Swift-5.10-F05138?logo=swift&logoColor=white">
  <img alt="On-device" src="https://img.shields.io/badge/runs-on--device-2ea44f">
  <img alt="MIT license" src="https://img.shields.io/badge/license-MIT-blue">
</p>

<p align="center">
  <img src="docs/toast.png?v=3" width="480" alt="Translucent toast showing the transcribed text">
</p>

Speakeasy listens while you hold a shortcut, transcribes with [WhisperKit](https://github.com/argmaxinc/WhisperKit) (Whisper on CoreML), and hands you the text. Audio never leaves the device.

## How it works

1. **Hold** the shortcut (default `⌥ Space`) and talk. Tap it instead to start, and tap again to stop.
2. **Release.** The text is transcribed on-device and copied to the clipboard.
3. **Paste.** Press `⌘ V`, or let Speakeasy paste for you if you've granted the optional Accessibility permission.

## Two ways to use it

| | Default | With Accessibility (optional) |
| --- | --- | --- |
| Permissions | Microphone only | Microphone + Accessibility |
| Result | Copied to clipboard | Pasted where your cursor is; the previous clipboard contents are put back (optional) |
| You press | `⌘ V` | Nothing |
| Good for | Locked-down corporate Macs | Everyday use |

The global shortcut uses Carbon hot keys, so it works without any special permission. Accessibility is only used to send a single `⌘ V` keystroke to the focused app. If you never grant it, nothing changes: Speakeasy keeps working as a clipboard tool.

To enable direct paste, open **Settings → General → Permissions** (**Ayarlar → Genel → İzinler** in Turkish) and grant **Accessibility** (**İzin ver…**). The Pasting switch turns direct paste on or off at any time.

## Features

- Hold-to-talk or tap-to-toggle, with a configurable shortcut
- Turkish, English, or automatic Turkish + English per recording; English technical terms inside Turkish speech are preserved
- Model manager: download, select and delete Whisper models from the settings window
- A translucent toast at the bottom of the screen shows what was transcribed; dismiss it early with the ✕ button
- A small recording indicator with sound level and elapsed time; press `Esc` to cancel. Recording stops by itself after 10 minutes
- Vocabulary: list your own names and terms to guide the model, and add replacements for words it keeps getting wrong
- Voice commands: "new line", "new paragraph", "scratch that" (also "yeni satır", "yeni paragraf", "bunu sil"), said with a short pause before and after
- History: the last 50 texts, stored only on your Mac; copy them again from the menu bar, clear them or turn history off
- Microphone selection
- Optional launch at login
- Optional menu bar icon: hide it from **Settings → General → App** (**Ayarlar → Genel → Uygulama**); reopen Speakeasy from Finder or Spotlight to get back to the settings
- Interface in Turkish or English, switched instantly in **Settings → General → Appearance** (defaults to your system language)
- Light, dark or follow-the-system theme from the same place

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/general-dark.png">
    <img src="docs/general.png" width="46%" alt="General settings">
  </picture>
  &nbsp;
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/models-dark.png">
    <img src="docs/models.png" width="46%" alt="Model manager">
  </picture>
</p>

## Install

Requirements: an Apple Silicon Mac with macOS 14+.

### Homebrew

```bash
brew tap mahiruslu/tap
brew trust mahiruslu/tap
brew install --cask speakeasy
```

The release is signed with a Developer ID and notarized by Apple. Homebrew asks you to trust a third-party tap once; `brew trust` does that. To update, run `brew upgrade --cask speakeasy`.

### From source

Also needs the Xcode command line tools (Swift 5.10+).

```bash
git clone https://github.com/mahiruslu/speakeasy.git
cd speakeasy
./scripts/make-app.sh --install
```

This builds a release binary, assembles the app bundle, signs it with the first Apple Development identity found (ad-hoc otherwise) and copies it to `~/Applications`.

To update a source install, `git pull` and run the same script again; it replaces the installed app (quit Speakeasy first if it is running).

The first launch downloads the default model (about 650 MB) from Hugging Face. After that, everything works offline.

> **Note:** macOS ties the Accessibility permission to the app's code signature. With ad-hoc signing, every rebuild looks like a new app and the permission has to be granted again. A stable Apple Development identity avoids this.

## Releasing (maintainers)

Pushing a `v*` tag makes GitHub Actions build, sign and notarize the app, publish `Speakeasy.zip` + `Speakeasy.zip.sha256` to a GitHub release and update the Homebrew cask. Tags containing `-` (e.g. `v0.2.0-beta.1`) become prereleases and are not added to Homebrew.

```bash
git tag v0.2.0 && git push origin v0.2.0
```

For a local build, run `NOTARY_PROFILE=<notarytool profile> ./scripts/release.sh`.

Required repository secrets:

| Secret | Contents |
|---|---|
| `DEVELOPER_ID_P12` | "Developer ID Application" certificate + private key, `.p12`, `base64` |
| `DEVELOPER_ID_P12_PASSWORD` | `.p12` password |
| `DEVELOPER_ID_NAME` | `Developer ID Application: Full Name (TEAMID)` |
| `NOTARY_KEY_ID` | App Store Connect API key ID |
| `NOTARY_ISSUER_ID` | App Store Connect issuer ID |
| `NOTARY_KEY_P8` | `AuthKey_XXXX.p8` file, `base64` |
| `HOMEBREW_TAP_DEPLOY_KEY` | private SSH deploy key with write access to `mahiruslu/homebrew-tap` |

## Command line

A headless helper is included for testing models without the app:

```bash
swift run dictation-cli models
swift run dictation-cli transcribe audio.wav tr-en
```

## License

[MIT](LICENSE)
