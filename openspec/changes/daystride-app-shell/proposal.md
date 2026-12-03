# Proposal

## Why

Core 层已完成模型、完成度、存储、统计、陪伴对话抽象、网络、照片与打卡编排，但仓库里没有任何可运行的 App。规划要求交付一个可编译、可演示的 iOS 应用骨架：用 XcodeGen 从 SwiftPM 包派生工程，把「存储 + 照片 + 陪伴 + 打卡服务」在 App 侧组装起来，并提供今日 / 复盘 / 陪伴 / 设置四个最小可用页面。本批不写相机、AR、CoreML/MLX 与通知，也不改任何 Core 代码。

## What Changes

- 新增 `daystride-app-shell` 能力：App 组装层（`AppEnvironment`）、四页视图与 XcodeGen 工程规格。
- 新增 `project.yml`：由 XcodeGen 从根目录 SwiftPM 包派生 `DayStride` iOS 应用 target，App 只通过 package 依赖消费 `DayStrideCore`。
- 新增 `App/` 下入口、环境与四个视图（RootView / TodayView / ReviewView / CompanionView / SettingsView），中文文案、无 emoji。
- `.gitignore` 追加 `DayStride.xcodeproj/`、`App/Info.plist`、`DerivedData/`，避免提交生成物。
- App 初始化时优先使用 JSON 文件存储与文件照片库；任一失败整体降级为内存实现并给出中文提示，不静默丢数据。

## Capabilities

### New Capabilities

- `daystride-app-shell`: 日拱 iOS 应用骨架的组装与页面契约——依赖注入的 App 环境、今日打卡与进度、复盘占位、陪伴对话、设置页与存储降级提示。

### Modified Capabilities

<!-- 本批为全新能力，无现有能力被修改。 -->

## Impact

新增 `openspec/changes/daystride-app-shell/`（四件套 + delta）、`project.yml`、`App/` 下 7 个 Swift 文件；修改 `.gitignore` 追加 3 行忽略规则。不改 `Package.swift`、不改 `Sources/DayStrideCore/**` 与 `Tests/**`、不引入第三方依赖、不 import UIKit。
