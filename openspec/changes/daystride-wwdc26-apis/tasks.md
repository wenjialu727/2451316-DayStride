# Tasks: daystride-wwdc26-apis

## 1. 可用性封装

- [x] 1.1 新增 `App/Views/AvailabilityModifiers.swift`：`SwipeActionsContainerModifier`（`content.swipeActionsContainer()`）
- [x] 1.2 `ToolbarMinimizeModifier`（`content.toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)`）
- [x] 1.3 两个 `View` 扩展：`daystrideSwipeActionsContainer()`、`daystrideMinimizingNavigationBar()`

## 2. 陪伴页

- [x] 2.1 补 `import UIKit`
- [x] 2.2 消息行挂 `.swipeActions(edge: .trailing, allowsFullSwipe: true)` + 「复制」写剪贴板
- [x] 2.3 `ScrollView` 挂 `.daystrideSwipeActionsContainer()`

## 3. 今日页

- [x] 3.1 `.navigationTitle("今日")` 后挂 `.daystrideMinimizingNavigationBar()`
- [x] 3.2 `.toolbar` 内 `if #available(iOS 27.0, *)` 包 `ToolbarOverflowMenu`，内含「生成本周默认计划」
- [x] 3.3 既有 `.onAppear`、两个 `.sheet`、`.task` 全部保留

## 4. 三项特性对应的 WWDC26 session

- [x] 4.1 `swipeActionsContainer()`：WWDC26「What's new in SwiftUI」中的自定义行轻扫段落
- [x] 4.2 `toolbarMinimizationBehavior(_:for:)`：同场 session 的导航栏与工具栏段落；修饰符名以官方 API 文档 `toolbarMinimizationBehavior(_:for:)` 为准，视频里的 `toolbarMinimizeBehavior` 是字幕写法
- [x] 4.3 `ToolbarOverflowMenu`：同场 session 的工具栏溢出菜单段落

## 5. 验证

- [x] 5.1 `npx --no-install openspec validate daystride-wwdc26-apis --strict`
- [x] 5.2 `npx --no-install openspec validate --all --strict`（17 passed）
- [ ] 5.3 `xcodebuild`：本机无 Xcode，未跑，由 CI `app` job 编译验证三项 iOS 27 API
- [ ] 5.4 轻扫、导航栏收起、溢出菜单表现：需 iOS 27 真机或模拟器人工确认
