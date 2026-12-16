# Speakeasy

Speak easy: a menu-bar dictation app for macOS that runs entirely on-device with [WhisperKit](https://github.com/argmaxinc/WhisperKit) (Whisper on CoreML).

It needs **no Accessibility permission**: the global shortcut uses Carbon hot keys, and the result is copied to the clipboard (press Cmd+V to paste). Only microphone access is required, which makes it usable on locked-down corporate Macs. It gets by without the permissions most dictation apps demand, hence the name.

## Features

- Hold the shortcut to talk, or tap to start and stop (default: Option+Space, configurable)
- Turkish, English, or automatic Turkish + English per recording; English technical terms inside Turkish speech are preserved
- Model manager: download, select and delete Whisper models from the settings window
- Toast at the bottom of the screen shows the copied text
- Optional launch at login

## Requirements

- macOS 14+, Apple Silicon recommended
- Xcode command line tools (Swift 5.10+)

## Build

```bash
./scripts/make-app.sh --install
```

This builds a release binary, assembles the app bundle, signs it with the first Apple Development identity found (ad-hoc otherwise) and copies it to `~/Applications`.

A headless helper is available as well:

```bash
swift run dictation-cli models
swift run dictation-cli transcribe audio.wav tr-en
```

The first launch downloads the default model (about 650 MB) from Hugging Face.

## License

MIT
