# Design: daystride-wwdc26-apis

## Context

`project.yml` 的部署目标是 iOS 17.0，CI 的 `app` job 用 xcode-27 的 iOS 模拟器 SDK 构建：iOS 27 API 能编译，但运行时只有 iOS 27 设备会生效。三项新 API 都是 iOS 27.0 起可用。

## Decisions

### 1. 用 ViewModifier + if #available 兜底，而不是抬部署目标

两个 `ViewModifier`（`SwipeActionsContainerModifier`、`ToolbarMinimizeModifier`）内部 `if #available(iOS 27.0, *)` 分支，`else` 分支原样返回 `content`。

理由：抬到 iOS 27 等于放弃所有旧设备，而这三项都是渐进增强，没有一项是功能必需。`ViewModifier` 而不是直接在视图里写 `if #available`，是因为 `body` 的 `some View` 类型会在两个分支之间分叉，`ViewModifier` 把这些差异封在一处，调用点只留一个语义化方法名。

### 2. 轻扫只给消息行加「复制」这个真实需求

`swipeActions(edge: .trailing, allowsFullSwipe: true)` 挂在 `bubble(for:)` 上，容器修饰符挂在 `ScrollView` 上。

理由：消息气泡是纯文本，用户唯一合理的动作就是把云端回复复制出去（例如把学习建议贴到别处）。不做「删除单条」，因为消息不持久化、清空没有意义。顺序也不能反：容器负责让行支持轻扫，行动作才是轻扫内容。

### 3. 导航栏收起挂今日页，因为那是滚动最长的列表

今日页有日期进度、今日活动、本周进度（AR）、今日计划四段，是全局最容易滚出屏幕的页面。

理由：导航栏收起只有在长列表上才有价值；挂到设置页（内容很短、几乎不滚动）会让特性看起来像没生效，评审时无法演示。

最终命名：`content.toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)`。依据是 Xcode 27 SDK 导出与官方 API 文档的签名 `nonisolated func toolbarMinimizationBehavior(_ behavior: ToolbarMinimizationBehavior, for bars: ToolbarPlacement...) -> some View`（iOS 27.0+，支持的 placement 只有 `navigationBar`）。WWDC26 视频里写作 `toolbarMinimizeBehavior`，以 SDK 实际导出为准；CI 曾按视频名编译报「no member 'toolbarMinimizeBehavior'」。

### 4. 溢出菜单先收「生成本周默认计划」，因为设置页已有正式入口

`ToolbarOverflowMenu` 里放一个 `Button("生成本周默认计划")`，调用 `environment.bootstrapDefaultPlan()`。

理由：这是一个低频动作，正式入口已经在设置页的「计划」分区里；放进工具栏能立刻被评审看到，又不会与主界面上的打卡动作抢注意力。不往里塞「清空数据」这类破坏性动作，避免误触。

## Risks

- 三项 API 都是 iOS 27.0+，iOS 17~26 设备上只会走兜底分支，等于没有这三项能力；演示必须在 iOS 27 模拟器或真机上进行。
- `ToolbarContentBuilder` 是否接受 `if #available` 需要在 Xcode 27 实测；若被拒，改成把工具栏内容抽成 `@ToolbarContentBuilder` 方法、方法内部再包 `if #available`，不删特性。
- `ToolbarOverflowMenu` 在 iPhone 上的落点（是否进系统的「更多」按钮）与可发现性需真机确认；模拟器能编译不代表用户找得到。
