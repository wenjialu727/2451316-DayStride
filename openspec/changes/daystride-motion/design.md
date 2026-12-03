# Design: daystride-motion

## Context

App 已具备存储、打卡、复盘、照片与云端陪伴，唯独没有任何传感器输入。Core 包同时支持 macOS 14 与 iOS 17，CI 的 `swiftpm` job 在 macOS 上执行 `swift build && swift test`。

## Decisions

### 1. CoreMotion 只能放在 App 层

`CMPedometer`、`CMMotionActivityManager` 属 iOS-only 框架，Core 包在 macOS 上编译会直接失败。因此 Core 只放模型、纯函数与协议（`MotionSnapshot` / `MotionActivityKind` / `MotionSummary` / `MotionSummarizer` / `MotionProviding`），真实实现 `CoreMotionProvider` 落在 `App/Motion/`。

这条边界不是风格问题，是可编译性问题：`swiftpm` job 一旦在 Core 里看到 `import CoreMotion` 就是红色。

### 2. Core 只放模型与纯函数，便于单测

`MotionSummarizer.summarize(_:)` 是纯函数：输入快照、输出文案与 `encouragesCheckIn`，不查设备、不读时间。九个单测因此可以只构造快照，不需要模拟 CoreMotion。

### 3. 两个独立 CoreMotion 服务承担两类传感器

`CMPedometer` 负责步数（计步器），`CMMotionActivityManager` 负责活动类型（运动与健身）。两者是不同框架能力、不同授权、不同 API，各自 `isStepCountingAvailable()` / `isActivityAvailable()` 判断后查询，任一为 nil 时另一个仍可用。

把两者合成一个查询会同时丢掉两类传感器的独立性，也无法在只有其中一类可用的设备上给出部分结果。

### 4. 模拟器无计步能力，nil 走降级

`CMPedometer.isStepCountingAvailable()` 在模拟器返回 false，`CMMotionActivityManager.isActivityAvailable()` 亦然。两个查询都返回 nil 时 `todaySnapshot()` 返回 nil，今日页显示「这个设备暂时读不到步数」。

这条路径不是异常分支，而是模拟器与不支持设备上的正常路径，因此文案不写「失败」而写「暂时读不到」。

## Risks

- 缺 `NSMotionUsageDescription` 时，真机首次查询会直接崩（CoreMotion 对隐私描述的要求是强制的）。本批在 `project.yml` 补了该键，但 Info.plist 由 XcodeGen 生成，只有重新生成工程后才生效。
- 活动查询窗口只取最近 1 小时：用户两小时前走过路、之后一直静坐，读到的会是静坐；这是刻意的窗口选择（避免一整天历史的开销），不是 bug。
- 步数从本地零点累计，跨天不清零的前提是 App 重新查询；不后台采集，因此锁屏一夜后再打开，读到的是「今天到此刻」的真实值，但过程中不会实时更新。
