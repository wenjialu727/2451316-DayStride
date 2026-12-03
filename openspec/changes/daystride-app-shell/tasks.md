# Tasks

## 1. OpenSpec 规格

- [ ] 1.1 编写 `proposal.md`（Why / What Changes / Capabilities / Impact），声明新增能力 `daystride-app-shell`；验证能力名与 delta 路径一致
- [ ] 1.2 编写 `specs/daystride-app-shell/spec.md` delta（Purpose ≥50 字符，全部 ADDED，3 条 requirement 各带 `#### Scenario`）；验证 `npx --no-install openspec validate daystride-app-shell --strict` 通过
- [ ] 1.3 编写 `design.md`（Context / Goals-NonGoals / Decisions / Risks），写明 XcodeGen 替代 pbxproj、层边界、降级链、只接模板兜底四条口径
- [ ] 1.4 编写 `tasks.md`（本清单）；验证所有任务带复选框且含验证方式

## 2. 工程与忽略规则

- [ ] 2.1 新建 `project.yml`（iOS 17 应用 target、App 源码、本地包依赖 DayStrideCore、bundle id 与 Swift 6、Info.plist 属性）；验证字段与规格逐条一致
- [ ] 2.2 `.gitignore` 追加 `DayStride.xcodeproj/`、`App/Info.plist`、`DerivedData/`；验证 `git status --short` 不出现生成物

## 3. App 组装与视图

- [ ] 3.1 实现 `App/AppEnvironment.swift`（@MainActor @Observable、存储降级链、startupNotice、refresh、checkIn、App 内 InMemoryPhotoStore）；验证降级顺序与提示文案符合 spec
- [ ] 3.2 实现 `App/DayStrideApp.swift`（@main、@State environment、WindowGroup + .environment 注入）；验证入口可编译结构完整
- [ ] 3.3 实现 `App/Views/RootView.swift`（四 tab + NavigationStack，图标 calendar / chart.bar / bubble.left / gearshape）
- [ ] 3.4 实现 `App/Views/TodayView.swift`（日期、已完成 x/y、计划行、打卡按钮、已完成标记、空态文案）
- [ ] 3.5 实现 `App/Views/ReviewView.swift`（今日进度 + 占位句，无统计）
- [ ] 3.6 实现 `App/Views/CompanionView.swift`（消息列表、输入与发送、上下文组装、@MainActor 任务更新）
- [ ] 3.7 实现 `App/Views/SettingsView.swift`（版本号、存储说明、startupNotice，无清空按钮）

## 4. 自查与收尾

- [ ] 4.1 运行 `npx --no-install openspec validate daystride-app-shell --strict` 与 `--all --strict` 并贴原始输出；若报错按报错修改后重跑
- [ ] 4.2 对新增 .swift 与 `project.yml` 先剥离字符串字面量与注释、再做花括号 / 圆括号配平自查；写明检查方式与结果
- [ ] 4.3 人工列出所有用户可见中文文案确认无表情符号；grep `ARKit|CoreML|Vision|MLX|apiKey|sk-` App 确认为空；确认 `git status --short` 无生成物
- [ ] 4.4 用 `git diff --stat` 自查范围只含允许清单；声明本机无 Swift / Xcode / XcodeGen 未本地验证；精确 `git add` 本批允许文件并本地提交（不推送、不触发或等待 CI）
