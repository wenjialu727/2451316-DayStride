# Proposal: daystride-wwdc26-apis

## Why

课程 f 项要求「至少 3 项 2026 WWDC 新特性」。iOS 27 为 SwiftUI 带来了三项直接改善本 App 体验的能力，且都能落在已有页面上、不需要改架构：

- `swipeActionsContainer()`：让 `ScrollView` 里的自定义行也能轻扫，并保证全局只展开一行。陪伴页的消息气泡此前除了读没有别的操作。
- `toolbarMinimizationBehavior(_:for:)`：向下滚动时自动收起导航栏。今日页是列表最长、最需要屏幕空间的页面。
- `ToolbarOverflowMenu`：把次要动作收进工具栏溢出菜单，避免主界面按钮过多。

## What Changes

- 新增 `App/Views/AvailabilityModifiers.swift`：两个 `ViewModifier` 用 `if #available(iOS 27.0, *)` 包住新 API，低版本原样返回 `content`；对外只暴露 `daystrideSwipeActionsContainer()` 与 `daystrideMinimizingNavigationBar()`。
- 陪伴页：消息行挂 `swipeActions`（尾随「复制」），`ScrollView` 挂渲染容器，并补 `import UIKit` 以写剪贴板。
- 今日页：`navigationTitle` 后挂导航栏收起，新增工具栏溢出菜单（「生成本周默认计划」）。

## Impact

- 受影响能力：新增 `daystride-wwdc26-apis`。
- 受影响代码：`App/Views/AvailabilityModifiers.swift`（新增）、`App/Views/CompanionView.swift`、`App/Views/TodayView.swift`（修改）。
- 范围：只做 App 层 UI 增强。不动 Core、不加权限、不改部署目标（仍为 iOS 17.0）、不改任何既有测试。
- 不受影响：`Sources/**`、`Tests/**`、`AppEnvironment` 与其余视图、`Package.swift`、`project.yml`、CI 工作流。
