# 输入与通信

## 第一版链路

```text
Apple Watch / Core Motion
  → 本地校准、死区、低通滤波
  → WatchConnectivity 即时消息
  → 配对 iPhone / WatchBridge
  → SnowWorld 雪球运动与碰撞
  → GameFeedback 回传 Watch 触觉反馈
```

WatchConnectivity 的通信对象是配对 iPhone 上的伴侣 App，不能直接把 WCSession 连接到 Mac 或浏览器。Mac 接收器是后续工作。

## MotionPacket

共享实现位于 `Shared/MotionPacket.swift`。发送字典为 property-list 类型：

```json
{"type":"motion","x":0.2,"y":-0.1,"brake":false,"sequence":42,"timestamp":1796169600.0}
```

- x 向右为正，y 向地图下方（世界 +z）为正。
- x / y 限幅至 [-1, 1]，入站非有限数值被拒绝。
- Watch 约 30Hz 采样、最高约 15Hz 发送，不对运动消息使用后台排队传输。
- Watch 刹车会维持约 0.45 秒；重新校准会短暂刹车。
- iPhone 使用本地收包时间判断新鲜度，0.5 秒断流后清零运动。重连允许序号重新开始。
- 应用退到后台时停止输入。iPhone 返回前台后需点击继续，Watch 重新进入时需校准。

反馈字典：

```json
{"type":"feedback","event":"gift","detail":"收集礼物 1/3"}
```

event 为 `collision`、`gift` 或 `secret`。Watch 端限制反馈频率，防止连续碰撞造成密集震动。

## 真机检查

首次 Xcode 构建后，重点实际检查：左右腕和表冠方向、舒适持腕姿势、连接延迟、断连 0.5 秒后停球、后台暂停、重新校准、刹车、礼物与秘密反馈。

浏览器预览的场景布局与原生版本分别实现，核心任务一致，渲染和操控不能作为原生性能或 Watch 通信证明。

## 官方文档

- [Core Motion / CMMotionManager](https://developer.apple.com/documentation/coremotion/cmmotionmanager)
- [WatchConnectivity](https://developer.apple.com/documentation/watchconnectivity)
- [设置 watchOS 工程](https://developer.apple.com/documentation/watchos-apps/setting-up-a-watchos-project)
- [单 Target watchOS 应用](https://developer.apple.com/documentation/watchkit/wkapplication)
- [SceneKit](https://developer.apple.com/documentation/scenekit)
