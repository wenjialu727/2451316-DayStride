# Design: daystride-ui-screenshots

## Context

`project.yml` 目前只有一个 application target，没有 UI 测试 target，也没有 `schemes:` 段（XcodeGen 会自动生成 scheme，测试 action 由助手在 CI 配置里挂）。App 的存储默认落在应用支持目录的 JSON 文件，模拟器上会跨运行保留。

## Decisions

### 1. 单条旅程用例，而非多个独立用例

`testCaptureAllFlows` 从今日页一路走到设置页，中间不清场。

理由：XCUITest 的多个用例之间，App 进程会被重启但沙盒数据保留，用例执行顺序由系统决定。若把「打卡」与「记录页」拆成两个用例，第二次运行时记录页里已经躺着上一次的打卡，「02-plan-editor-empty」也不再是空表单——截图内容随运行次数漂移。单条用例内部可以精确控制顺序，且启动参数只在 `setUp` 生效一次，整段旅程共享同一份内存数据。

### 2. 启动参数重置为内存存储

`--uitest-reset` 让 `AppEnvironment` 走 `makeMemoryStores()`，并跳过「本地存储初始化失败」的提示。

理由：UI 测试进程不能直接写 App 沙盒，唯一能控制数据的方式是让 App 自己在启动时选择存储。用内存存储意味着每次 `app.launch()` 都是全空的起点，且不会污染用户手动跑过的文件数据。提示文案必须跳过，否则截图里会多出一条不该出现的红字说明。无参数启动时的行为完全不变。

### 3. 种子数据放 AppEnvironment

`--uitest-seed-plan` 在 `init` 末尾通过 `plans.setPlan` 写入三条计划，然后 `refresh()`。

理由：测试进程写不进 App 沙盒（不同进程、不同容器），只能由 App 自己在启动时写。放 `init` 末尾的好处是 `refresh()` 紧跟其后，`todayItems` 立刻反映三条计划，第一条截图就完整。写入走公开的 `HabitPlanStore` 接口，不碰存储实现。

### 4. 截图用 XCTAttachment(.keepAlways)，由 CI 统一导出

`capture(_:)` 取 `XCUIScreen.main.screenshot()`，命名 `01-today` … `14-settings`，`lifetime = .keepAlways`。

理由：默认的 `XCTAttachment` 生命周期是「失败时保留」，全绿的运行结果包里一张图都不会留。命名带两位序号，导出成 artifact 后按文件名排序就是演示顺序。导出步骤在 CI 里做，App 与用例都不写文件。

## Risks

- 模拟器没有 ARKit 会话、没有相机、没有计步：`today-open-ar` 按钮在有计划时可见但点进去只有黑屏或降级画面，用例不点它；相机入口显示「当前设备没有可用相机」；今日活动显示「这个设备暂时读不到步数」。三类能力在截图里的表现是降级态。
- iOS 27 工具栏溢出菜单的可点性未验证：用例不依赖 `ToolbarOverflowMenu` 里的「生成本周默认计划」，种子数据由启动参数提供。
- 按钮文案改名会导致标识失效：标识是字符串常量，与文案解耦，但若有人删掉标识或改标识名，用例会在 `waitForExistence` 处超时失败。维护点集中在 `today-checkin`、`today-edit-plan`、`plan-add`、`checkin-save`、`companion-send` 五个关键交互点。

## Verification

- 编译与非 UI 单测由 CI 的 `spec` 与 `swiftpm` job 验证（本批不改 Core 与单元测试，仍是 207 条）。
- UI 测试的执行与截图导出由助手在 CI 的 `app` job 接入后验证；本机 Windows 无 Xcode，跑不了。
