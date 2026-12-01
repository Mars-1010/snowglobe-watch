# 参考项目

于 **2026-12-02** 从 GitHub API 核实星数、许可证和最近推送时间。星数会变化。

本轮没有找到同时覆盖「Apple Watch 体感控制 + 童话 3D 雪林 + 撞树彩蛋」的高星完整项目；以下分别参考控制、探索氛围和滚球手感。

| 仓库 | Stars | 许可 | 参考部分 | 维护情况 |
|---|---:|---|---|---|
| [brunosimon/folio-2019](https://github.com/brunosimon/folio-2019) | 4,743 | MIT | 小车探索微缩世界，镜头、碰撞反馈、场景引导 | 未存档；最近推送 2024-05-25 |
| [brunosimon/folio-2025](https://github.com/brunosimon/folio-2025) | 2,085 | MIT | 童话探索氛围，天气、雪、轨迹、互动点 | 未存档；最近推送 2026-11-04 |
| [HackerPoet/MarbleMarcher](https://github.com/HackerPoet/MarbleMarcher) | 2,558 | GPL-2.0 | 滚球运动、障碍与逐关解锁 | 原 README 说明不再计划主要开发；最近推送 2021-06-13 |
| [umarz317/WatchPointer](https://github.com/umarz317/WatchPointer) | 573 | MIT | Watch 体感控制 Mac、校准、滤波、蓝牙链路 | 未存档；最近推送 2026-11-07 |
| [robreuss/VirtualGameController](https://github.com/robreuss/VirtualGameController) | 471 | MIT | 多设备游戏控制器、手表运动输入和双向消息 | 未存档；最近推送 2018-11-30；架构较旧 |
| [Vanilagy/MarbleBlast](https://github.com/Vanilagy/MarbleBlast) | 202 | MIT（仓库代码） | 网页滚球、宝石拾取、关卡、移动设备输入 | 未存档；最近推送 2026-10-24 |
| [at0m-b0mb/TiltMaze](https://github.com/at0m-b0mb/TiltMaze) | 3 | 未声明 | 手腕倾斜滚球、碰撞与触觉反馈 | 未存档；最近推送 2026-10-03 |

可直接体验 [Bruno Simon 的作品](https://bruno-simon.com) 和 [Marble Blast Web](https://marbleblast.vaniverse.io)。

## 选取方向

Snowglobe 参考 Folio 2025 的微缩世界感和持续探索体验，以及 WatchPointer 的体感控制思路。当前代码、几何场景与图标为本项目独立实现，没有拷入这些参考仓库的代码或素材。

WatchPointer 的链路是 Watch 作为 BLE central，Mac 作为 peripheral；Mac 接收器再注入系统鼠标事件。其网页小游戏没有直接通过 WebBluetooth 连接 Watch。后续 Snowglobe 的 Mac 版可以研究其传输与平滑思路，并把输入直接接到游戏内部。

原参考视频：[小红书 · 这个圣诞，让雪球滚起来](https://www.xiaohongshu.com/explore/6b046380000000002501c86d)。
