# Design

## Context

参见 `proposal.md` — Why。Core 已提供 `CheckInService(checkIns:plans:photos:calendar:)`、`CompanionEngine(providers:fallback:)`、`TemplateFallbackProvider()`、`JSONFileCheckInStore` / `JSONFileHabitPlanStore` / `FilePhotoStore`、`InMemoryCheckInStore` / `InMemoryHabitPlanStore`。开发机为 Windows，无 Swift 工具链、Xcode 与 XcodeGen；App 的生成与构建由助手在 CI 的 app job 验证。

## Goals / Non-Goals

**Goals:**

- 用 `project.yml` 代替手写 pbxproj，工程规格可 diff、可生成。
- App 侧完成依赖注入与四页最小可用界面，可直接演示打卡与陪伴。
- 存储初始化失败时降级到内存实现并提示用户，不静默丢数据。

**Non-Goals:**

- 不写相机、AR、CoreML / MLX、通知；不接云端 provider。
- 不改 Core 任何 API，不把 Core 源码并入 App target。
- 不提供清空数据等破坏性操作、不做周复盘统计。

## Decisions

1. **XcodeGen 规格代替手写 pbxproj**
   - Windows 上无法运行 Xcode，手写 pbxproj 既无法本地验证也极易损坏；`project.yml` 是纯文本、可 review、CI 可现场生成。生成物 `DayStride.xcodeproj/` 与 `App/Info.plist` 一律 gitignore。

2. **App 只通过 package 依赖消费 Core**
   - `project.yml` 用本地包依赖引用 `DayStrideCore` 产品，App target 只编译 `App/` 源码。层边界清晰：Core 可继续在 SwiftPM 单测中验证，App 只是组装与展示。

3. **@MainActor @Observable 环境对象**
   - `AppEnvironment` 用 iOS 17 的 Observation 框架，通过 `.environment(environment)` 注入；所有存储与服务在初始化时一次性解析，视图只读状态并调用用例方法。UI 状态（今日条目、计数、提示）由 `refresh()` 统一重算，避免视图各自拼装。

4. **存储降级链：文件 → 临时目录照片 → 全内存**
   - 依次尝试 Application Support 下的 JSON 存储与照片目录；任一失败整体切到内存打卡 / 计划 + 临时目录照片；照片仍失败则用 App 内 `InMemoryPhotoStore`。降级时把中文提示写入 `startupNotice`，由设置页展示。取舍：宁可功能降级也要保证应用可用，且明确告知用户数据不持久。

5. **陪伴只接模板兜底**
   - `CompanionEngine(providers: [], fallback: TemplateFallbackProvider())`。本批不注入云端 provider，密钥一律不进仓库、不进 App 包；离线也能对话。

6. **视图保持最小**
   - 今日页：日期（zh_CN、Asia/Shanghai）+ 完成数 + 计划行（科目 / 时段 / 强度）+ 打卡按钮。
   - 复盘页：只展示今日进度与一句占位说明，不做统计。
   - 陪伴页：TextField + 发送，`CompanionContext` 按当前今日状态组装（total 为 0 时完成度为 nil，streak 填 0，科目去重取前 5）；`Task { @MainActor in ... }` 内 await 后更新消息数组。
   - 设置页：版本、存储说明、降级提示，无破坏性按钮。

## Risks / Trade-offs

- **Windows 无法本地验证** → 依赖 CI 的 app job；`project.yml` 字段与依赖声明需逐条对照。
- **@Observable + Swift 6 并发** → 环境标 `@MainActor`，视图内异步任务显式 `@MainActor`，避免跨隔离更新状态。
- **降级后数据不持久** → 通过 `startupNotice` 明确告知，不做静默处理。
- **无云端 provider** → 陪伴回复为模板文案，表达有限；这是本批的安全取舍。
