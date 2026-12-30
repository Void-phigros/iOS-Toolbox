# BanBan Toolbox / 板板工具箱

A lightweight SwiftUI iOS toolbox and creative workspace. The project is licensed under the MIT License.

## Features

- **Code Studio Pro** and **TXT word counter** (bundled local HTML tools)
- **Local music player** with AVAudioEngine spatial effects
- **Device inspection** for model identifier, OS/app version, display, battery and storage information
- **Holiday countdowns** plus user-defined countdowns
- **Appearance modes**: Light, Dark and Follow System
- **Theme store**: six built-in palettes, live accent-color switching, JSON theme import/export
- **Virtual chat**: editable participant names, local avatars, custom chat wallpaper, transparent PNG avatar frames, local message history, send-as-either-participant and delete/clear messages
- **Drawing studio** based on Apple's PencilKit: finger/Apple Pencil drawing, color/width, undo, clear and share/export

## Build an IPA with GitHub Actions

1. Create a **public** GitHub repository and push the complete contents of this folder, including `.github/workflows/build-ipa.yml`.
2. Open the repository's **Actions** tab and run **Build iOS IPA**, or push to `main`.
3. Download the `BanBanToolbox-unsigned-ipa` artifact from the workflow run.
4. To attach an IPA to a GitHub Release, push a version tag such as `v1.2.0`.

The workflow creates an **unsigned IPA**. Installing it on a physical iPhone/iPad still requires signing with an Apple development/distribution certificate or a compatible sideloading workflow. The workflow does not create an App Store-ready signed IPA.

## Theme pack format

Theme packs are JSON files. See [`Examples/theme-pack.example.json`](Examples/theme-pack.example.json). Color values are decimal RGB integers in the range `0...16777215` (equivalent to `0xRRGGBB`). The app validates imported IDs, names and color values before applying a theme.

## Dependencies and licenses

The app's chat, countdown, settings, device inspection, theme store and drawing features use native SwiftUI/UIKit/PencilKit APIs. No third-party runtime package is required. Code Studio Pro and the word counter are bundled local HTML resources. The project is licensed under MIT; Apple platform SDKs remain subject to Apple's own terms.

## Privacy

Chat content, names, avatar images, imported chat background/frame images, custom countdowns and imported theme data are stored locally on the device. Device details are read locally. No account or remote chat server is included; the virtual chat is a local conversation editor, not an internet messaging service.

## Verification status

Swift source syntax was checked with `swiftc -frontend -parse`. A full Xcode/iOS build and physical-device test must run on a macOS machine with Xcode; this Linux build environment cannot perform that verification. GitHub Actions is configured to perform the actual iOS build and publish the unsigned IPA artifact.
