# 演示与测试记录

[返回首页](../README.md) · [查看连接录屏](https://github.com/Sphinxxx233/ArknightsMacBridge/releases/download/v0.2.0-beta.1/connection-demo-zh.mp4) · [自动构建记录](https://github.com/Sphinxxx233/ArknightsMacBridge/actions/workflows/build.yml)

## 早期版本的真机演示

![MAA 分辨率指南显示成功，窗口 1478 × 863，内容 1478 × 831，截图 1280 × 720](media/result.png)

录屏来自 2026 年 12 月 16 日的活动关卡测试版和当时配套的桥接程序。视频前半段展示三项连接设置，约第 17 秒出现成功提示。公开片段保留 MAA 界面，遮去游戏内容。它只展示连接和取图，未开始作战。

| 真机环境 | 观察到的结果 |
| --- | --- |
| macOS 26.5.1、国服 2.8.01、MAA v6.23.4 与早期桥接版 | 分辨率测试及开始唤醒通过。仓库材料识别自动切换标签并横向翻页 |
| 同一台 Mac 上的活动关卡测试版与早期配套桥接版 | 分辨率指南两次取图成功。窗口为 1478 × 863 点，内容为 1478 × 831 点，返回图像为 1280 × 720 像素 |

## v0.2.0-beta.1 独立版验证

2026 年 12 月 17 日在 Apple 芯片 Mac、macOS 26.5.1、Swift 6.3.2、MaaFramework v6.1.0-rc.1 上执行。下列测试把真实的客户端代码接到模拟游戏窗口，使用合成的红蓝图像记录输入事件。新版尚未单独完成真机战斗验收。

| 检查项 | 结果 |
| --- | --- |
| 本地构建和打包 | Debug 构建通过。Release ZIP 解压后通过深度签名校验，仅为 ad-hoc 签名 |
| 客户端选择 | 自动识别 MAA v6.23.4，手动选择流程可识别本地活动关卡版应用包 |
| 进程与路径 | 拒绝无关进程、第二个并发客户端，以及签名和应用标识相同却位于另一目录的副本 |
| MacPlayTools v3 | 分段握手、窗口边界、裁剪映射、RGBA 与 BGR 通道顺序、断开重连通过 |
| MaaCore v6.23.4 | 正式版及本地测试版自带的 MaaCore 均在 MacBGR、CompatMac 模式读到 2,764,800 字节 BGR 图像，并完成模拟点击 |
| MaaMacGui 分辨率指南 | 用原始客户端代码请求协议版本、窗口尺寸和 BGR 截图，得到 1280 × 720 |
| 手势与错误处理 | 模拟拖动坐标限制在图像内，连接中断时释放触点，拒绝非法长度和不支持的截图模式 |

### 复现协议测试

在仓库根目录运行以下命令。第一条无需游戏或录屏、辅助功能授权。第二条额外载入已安装 MAA 的 MaaCore，使用单独的临时目录。测试仅连接动态分配的本机端口，不会向游戏发送手势。

```sh
bash scripts/test.sh
BRIDGE_MAA_APP=/Applications/MAA.app BRIDGE_EXPECT_OFFICIAL=1 bash scripts/test.sh
```

还可以提供 [MaaMacGui 源码](https://github.com/MaaAssistantArknights/MaaMacGui/tree/14b6f4db6da4d95ef1deea1b143eac30fc44188a)。脚本会将该版本的 MaaToolsClient、TCPConnection 和 ByteReader 编入临时测试应用，依次尝试未选择和已选择的两份副本。请仅使用信任的源码。

```sh
git clone https://github.com/MaaAssistantArknights/MaaMacGui.git build/MaaMacGui
git -C build/MaaMacGui checkout --detach 14b6f4db6da4d95ef1deea1b143eac30fc44188a
MAA_GUI_SOURCE="$PWD/build/MaaMacGui" bash scripts/test.sh
```

### 在自己的 Mac 上复测

1. 按[快速开始](../README.md#快速开始)设置连接。MAA 的分辨率指南应返回绿色「成功！」、1280 × 720 和当前游戏截图。测试断开后再点一次，确认能重新连接。
2. 手动进入游戏仓库「全部」页，在 MAA 的「实用工具 → 仓库材料」开始识别。观察是否自动切换到「养成材料」。如果物品超过一页，确认能横向翻页并显示新材料。完成后停止任务。
3. 停止连接，调整窗口大小，重新预览和测试。出现偏移时先检查标题栏、黑边和裁剪边距。请避免最小化窗口、切换桌面或移动到另一块屏幕。

上述复测只需截图与仓库操作。战斗中的部署落点、朝向选择、长时间运行及其他区服仍待验证。反馈问题时请附系统版本、游戏版本、MAA 版本及复现步骤，遮去昵称、UID 和账号信息。
