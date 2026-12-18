# 方舟直连 · ArknightsMacBridge

[English](README_EN.md) · [下载 macOS 预发布版](https://github.com/Sphinxxx233/ArknightsMacBridge/releases/tag/v0.2.0-beta.1) · [演示与测试记录](docs/verification.md) · [更新日志](CHANGELOG.md)

在 Apple 芯片 Mac 上，让 [MAA](https://github.com/MaaAssistantArknights/MaaAssistantArknights/releases) 通过已有的 `MacPlayTools` 模式连接 [Mac App Store 安装的国服《明日方舟》](https://apps.apple.com/cn/app/id1454663939)。游戏、方舟直连和 MAA 运行在同一台 Mac 上，游戏仍从 App Store 更新。无需 PlayCover、IPA 或安卓模拟器。

这是独立维护的实验项目，仅支持 macOS 14 及以上的 Apple 芯片 Mac 和国服 iOS 客户端。桥接工具负责截图和单触点手势。活动关卡菜单由 [MaaMacGui 的另一项改动](https://github.com/MaaAssistantArknights/MaaMacGui/pull/196) 提供。

## 连接成功时会看到什么

![早期活动测试版的实机录屏，MAA 分辨率指南从等待测试变为成功，截图为 1280 × 720](docs/media/connection.gif)

上图取自早期配套测试版的真机录屏，已裁去游戏画面。MAA 收到的截图是 **1280 × 720**。独立版新增了客户端选择和启动按钮，[测试记录](docs/verification.md) 分开列出了两个版本的验证范围。

## 快速开始

1. 从 [Releases](https://github.com/Sphinxxx233/ArknightsMacBridge/releases) 下载以 `macos-arm64.zip` 结尾的文件，解压后把「方舟直连.app」放进「应用程序」。预发布包使用本地临时签名，未经 Apple 公证。若系统阻止打开，推荐按下方步骤从源码构建。请保留系统安全保护。
2. 手动打开国服《明日方舟》并进入主页，保留一个横向游戏窗口。打开方舟直连，按右侧提示授予「屏幕录制」和「辅助功能」权限。若系统提示，请退出并重新打开方舟直连。
3. 点击「获取预览」。确认画面完整、接近 16∶9，必要时调整上、下和两侧裁剪边距。检查右侧选中的 MAA，点击「连接并打开 MAA」。如果 MAA 已经打开，可点「仅启动连接」。
4. 在 MAA 里按下表配置。取消「一键长草 → 开始唤醒 → 自动启动客户端」和「关闭游戏」任务。游戏由你手动打开和退出。
5. 进入「实用工具 → 分辨率指南」，点「测试」。应显示绿色「成功！」和 1280 × 720。取图后方舟直连显示「等待 MAA 重新连接」属于正常现象。结束时先停 MAA 任务，再点「停止连接」。

| MAA 设置 | 选择或填写 |
| --- | --- |
| 游戏设置 → 客户端类型 | 官服 |
| 连接设置 → 触控模式 | `MacPlayTools` |
| 连接设置 → 连接地址 | `127.0.0.1:17179` |
| 连接设置 → 截图模式 | 优化加速模式 |

![独立版界面，左侧预览与裁剪，右侧权限与 MAA 选择，底部可启动连接](docs/media/bridge.png)

### 多个 MAA 版本

默认识别带有已知开发者签名的正式版。用自编译版时，先停止连接，点击「选择…」，选取你信任的 MAA 应用。选择仅在本次运行中有效。选中的客户端可读取游戏画面并控制游戏。更新或移动 MAA 后，需重新选择。切换版本前先退出其他 MAA 和旧桥接工具。

### 常见问题

- **连接失败**　检查是否已显示「等待 MAA 连接」，端口是否被旧桥接工具占用，以及正在运行的 MAA 是否与所选应用一致。选择「系统屏幕捕捉」会触发 PlayCover 相关逻辑，请改用「优化加速模式」再重新连接。
- **找不到游戏或点击偏移**　保持游戏在当前桌面，避免最小化、切换空间或跨屏移动。更改窗口大小后重新获取预览。裁剪边距以点计，输入坐标和截图使用相同区域。
- **能截图但不能操作**　检查「系统设置 → 隐私与安全性 → 辅助功能」里的应用是否为当前版本。换包或重新构建后，macOS 可能会要求重新授权。
- **怎样验证拖动**　手动打开游戏仓库「全部」页，用 MAA「实用工具 → 仓库材料」观察是否切到「养成材料」并横向翻页。[完整验收步骤](docs/verification.md)

## 自行构建

在 Apple 芯片 Mac 上安装 Xcode 命令行工具后执行以下命令。脚本从 GitHub 获取固定版本的依赖，校验 SHA-256 并在本机签名。

```sh
git clone https://github.com/Sphinxxx233/ArknightsMacBridge.git
cd ArknightsMacBridge
bash scripts/build.sh
open build/方舟直连.app
```

运行 `bash scripts/test.sh` 执行隔离测试，运行 `bash scripts/package.sh` 生成 ZIP 和校验文件。默认构建目录为 `build/`，打包目录为 `dist/`。缓存和应用输出路径可由 `BRIDGE_BUILD_DIR`、`BRIDGE_OUTPUT_DIR` 指定。

## 权限、实现与限制

方舟直连用 ScreenCaptureKit 按需读取指定的游戏窗口，在内存中裁剪后通过本机回环地址交给 MAA。应用不保存截图，不向远端上传游戏画面。手势由 MaaFramework 发送。一次只接受一个客户端，并检查所选应用的路径、标识符、签名摘要和 TCP 连接所属进程。手动选择应用代表你信任该应用，尤其请留意自编译版的来源。

手势依赖 [macOS 私有接口](https://github.com/MaaXYZ/MaaFramework/pull/1558)，系统和游戏更新可能影响操作。暂未验证战斗部署落点、朝向或长时间无人值守，使用前请自行了解游戏规则及自动化风险。

本项目源于 [MAA 草稿 PR #19664](https://github.com/MaaAssistantArknights/MaaAssistantArknights/pull/19664)，由社区独立维护。源码采用 [AGPL-3.0-only](LICENSE)，依赖及演示画面见 [第三方说明](THIRD_PARTY.md)。
