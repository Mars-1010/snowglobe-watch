# Snowglobe · 雪球漫游

用 Apple Watch 轻轻倾斜手腕，在 iPhone 的微缩雪林里滚动一颗雪球。撞落树上的雪，收集冬日礼物，唤醒藏在森林里的小屋。

**Prototype / 原型阶段** · SwiftUI + SceneKit + Core Motion + WatchConnectivity · MIT

[![Build](https://github.com/Mars-1010/snowglobe-watch/actions/workflows/check.yml/badge.svg)](https://github.com/Mars-1010/snowglobe-watch/actions/workflows/check.yml)

按 [游戏开发流程](docs/game-plan.md) 分阶段推进：确定玩法 → 可玩原型 → 手感与美术 → 接入手表 → 测试发布。当前先确认核心玩法与首关范围，利用现有原型逐步试玩和迭代。

![浏览器玩法预览实机画面](docs/images/gameplay.jpg)

## 现在就玩

双击 **`打开玩法预览.command`**。也可以在项目目录运行：

```sh
python3 Scripts/preview.py
```

脚本在本机开启临时端口并打开浏览器，关闭终端服务即停止。预览依赖已打包，无需 npm 安装或远程资源。

- 方向键 / WASD，或者拖动右下角摇杆控制方向。
- 空格或「按住刹车」减速。
- 撞挂彩带的三棵树，再滚过去拾取礼物。
- 分三次撞击金色神秘树，打开隐藏小屋；带着礼物拜访小屋。
- 「追随萤火，寻找彩蛋」会自动操控雪球探索，经过真实移动、碰撞和拾取；体验操控手感时请手动游玩。
- 右上角可暂停、继续或重新开始。

**浏览器版本用于体验玩法，目前使用键盘／拖动操控。它尚未接入 Apple Watch，也不是原生 iPhone App 的运行截图。**

## 在 iPhone 和 Apple Watch 上运行

需要完整 Xcode 15 或更新版本、iOS 17+、watchOS 10+，以及已配对的 iPhone 和 Apple Watch。

1. 打开 `Snowglobe.xcodeproj`。工程已经生成，不需要 XcodeGen 或 CocoaPods。
2. 在两个 Target 的 Signing & Capabilities 选择自己的开发团队。
3. 将 iOS Bundle ID 改成自己的唯一标识。Watch Bundle ID 应为同一前缀加 `.watchkitapp`，同时修改 `Configuration/WatchApp-Info.plist` 的 `WKCompanionAppBundleIdentifier`。
4. 选择 `Snowglobe` Scheme，在 iPhone 上运行；选择 `SnowglobeWatch` Scheme，在配对的 Apple Watch 上运行。
5. 两端保持前台。在 iPhone 点击「去雪林看看」；手腕放在舒适姿势，在 Watch 点击「校准」，然后轻轻倾斜。

手机虚拟摇杆可以独立控制。Watch 向右倾斜对应地图向右；前后轴以手表校准后的自然屏幕方向为准。真机需要验证左右腕和佩戴朝向，必要时调整轴映射。

原生版有普通树掉雪、礼物树掉礼物、星星树三次碰撞唤醒小屋，包含雪球惯性、增长、雪痕、触觉反馈、暂停和重置。

## 当前验证边界

- 已通过所有 Swift 源码语法解析、共享通信协议的编译与可执行检查、JavaScript 语法检查。
- 浏览器 WebGL 真实运行已检查移动、撞树、三份礼物、三次神秘树碰撞、隐藏小屋、完成提示、暂停、继续、重置，以及手机尺寸布局。
- **已通过 GitHub Actions 的完整 iOS / watchOS 模拟器 SDK 未签名构建。** [查看首版构建记录](https://github.com/Mars-1010/snowglobe-watch/actions/runs/46667714667)。尚未完成原生模拟器内试玩、签名真机安装和手表通信验证。
- SceneKit 用于快速验证 iPhone 原型。Apple 已在新 SDK 中弃用 SceneKit；后续正式渲染实现应评估迁移 RealityKit。手表只运行控制界面和传感器采样，不渲染 3D 世界。
- 当前没有 Mac 原生接收器、联网多人、音效或跨设备存档。

## 结构

```text
Snowglobe.xcodeproj/   iOS + 单 Target watchOS 工程及共享 Schemes
iOSApp/               3D 世界、SwiftUI 界面、手表消息接收
WatchApp/             体感采样、校准、控制界面、触觉反馈
Shared/               双端共享消息格式
Configuration/        两端 Info.plist
Resources/            应用图标
Preview/              可离线运行的 Three.js 玩法预览
Tests/Protocol/       通信格式的可执行检查
docs/                 参考项目和开发说明
```

## 开发检查

```sh
bash Scripts/check.sh

# 完整 Xcode 环境下编译 iPhone / 嵌入的 Watch App
xcodebuild -project Snowglobe.xcodeproj -scheme Snowglobe \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

GitHub Actions 会执行以上检查与未签名构建，实际结果见仓库的 Actions 页面。

## 下一步

先按 [游戏开发流程](docs/game-plan.md) 确认核心玩法，再用键盘或触屏原型验收第一分钟的操控与探索。后续分别完善原创美术与音效、接入真实手表、测试和发布；各阶段完成标准见流程文档。

美术标杆与样片标准见 [docs/art-direction.md](docs/art-direction.md)，参考项目见 [docs/references.md](docs/references.md)，消息和输入行为见 [docs/development.md](docs/development.md)。欢迎通过 Issues 反馈玩法、设备型号与操作手感。

项目代码采用 [MIT License](LICENSE)。Three.js 的许可保留在 `Preview/vendor/LICENSE`，详见 [第三方声明](THIRD_PARTY_NOTICES.md)。
