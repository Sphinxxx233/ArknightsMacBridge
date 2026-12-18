# ArknightsMacBridge · 方舟直连

[简体中文](README.md) · [Download the macOS preview](https://github.com/Sphinxxx233/ArknightsMacBridge/releases/tag/v0.2.0-beta.1) · [Test report](docs/verification.md)

Connect [MAA for macOS](https://github.com/MaaAssistantArknights/MaaAssistantArknights/releases) to the [mainland Chinese iOS edition of Arknights](https://apps.apple.com/cn/app/id1454663939) installed from the Mac App Store. All three applications run on the same Apple Silicon Mac. The bridge implements the existing MacPlayTools protocol and requires macOS 14 or later.

This is an independent community preview. Only the CN client (`com.hypergryph.arknights`) is supported. The activity stage picker is a [separate MaaMacGui contribution](https://github.com/MaaAssistantArknights/MaaMacGui/pull/196).

![Recorded MAA resolution test on an earlier preview build showing a 1280 × 720 result](docs/media/connection.gif)

The recording shows an earlier paired preview. Game content has been removed. The standalone build adds client selection. See [the verification report](docs/verification.md) for the scope of each test.

## Getting started

1. Download the `macos-arm64.zip` archive from [Releases](https://github.com/Sphinxxx233/ArknightsMacBridge/releases), extract it and move 方舟直连.app to Applications. The preview is ad-hoc signed and has no Apple notarization. If Gatekeeper blocks it, build locally using the instructions below. Keep system security enabled.
2. Launch the game manually. Keep one landscape game window visible on the current desktop. Open the bridge and grant Screen Recording for window capture and Accessibility for gestures. Relaunch the bridge if macOS requests it.
3. Click **获取预览** to preview the game. Trim any borders or title bar using the crop controls. Verify that the image is close to 16∶9.
4. Check the selected MAA app. The bridge recognizes the signed distribution automatically. For a trusted custom build, click **选择…** to select the app for this session. Stop the bridge before switching clients. Close other copies of MAA and any previous bridge first.
5. Click **连接并打开 MAA** to start listening and open MAA, or **仅启动连接** to start the listener alone. Set the MAA client to CN Official, touch mode to `MacPlayTools`, address to `127.0.0.1:17179` and screenshot mode to **优化加速模式** (MacBGR). Disable automatic client launch and the Close Game task.
6. In MAA, select Utilities → Resolution Guide → Test. Expect a green success message and a 1280 × 720 screenshot. The test then disconnects. The bridge keeps listening for the next connection. Stop MAA tasks before clicking **停止连接**.

![Bridge window showing app selection, permissions, crop settings and start buttons](docs/media/bridge.png)

## Building and testing

Install Xcode Command Line Tools, then run the following commands in a native arm64 shell. The build downloads pinned dependencies and verifies their SHA-256 digests.

```sh
git clone https://github.com/Sphinxxx233/ArknightsMacBridge.git
cd ArknightsMacBridge
bash scripts/build.sh
open build/方舟直连.app
```

Run `bash scripts/test.sh` for isolated tests and `bash scripts/package.sh` to create a ZIP and checksum under `dist/`. The test fixture uses synthetic pixels and a temporary loopback port. It requires no game or privacy permissions.

## Scope and privacy

ScreenCaptureKit captures only the selected window. The bridge processes frames in memory and serves one local client. It checks the application path, bundle identifier, code signature digest and TCP socket ownership. Selecting a custom client grants that app access to the game image and control of gestures. Only select software you trust. Select the application again if it moves or changes.

Re-preview after resizing the window. Minimizing it or moving it between desktops or displays can interrupt capture. Single-touch input uses [private macOS interfaces](https://github.com/MaaXYZ/MaaFramework/pull/1558). Game and OS updates may affect it. Deployment position, facing direction and unattended runs remain unverified. Review game rules and automation risks before use.

The project started with [MAA PR #19664](https://github.com/MaaAssistantArknights/MaaAssistantArknights/pull/19664). Source is licensed under [AGPL-3.0-only](LICENSE). See [third-party notices](THIRD_PARTY.md) for library sources, licenses and media attribution.
