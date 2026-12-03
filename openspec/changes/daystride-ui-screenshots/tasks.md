# Tasks: daystride-ui-screenshots

## 1. 工程

- [x] 1.1 `project.yml` 新增 `DayStrideUITests`（`bundle.ui-testing`，sources `UITests`，依赖 `DayStride`），不动 `DayStride` target 与 `packages`，不加 `schemes:`

## 2. 确定性起点

- [x] 2.1 `AppEnvironment` 存储选择：`--uitest-reset` 时走内存存储且不设失败提示
- [x] 2.2 `AppEnvironment.init` 末尾：`--uitest-seed-plan` 时写入三条计划并 `refresh()`

## 3. 控件标识

- [x] 3.1 `TodayView`：`today-open-ar`、`today-edit-plan`、`today-checkin`
- [x] 3.2 `PlanEditorSheet`：`plan-subject`、`plan-timeslot`、`plan-add`
- [x] 3.3 `CheckInSheet`：`checkin-note`、`checkin-save`
- [x] 3.4 `CompanionView`：`companion-input`、`companion-send`

## 4. 旅程用例

- [x] 4.1 新增 `UITests/DayStrideFlowScreenshots.swift`：`setUpWithError` 启动两个参数并等待前台
- [x] 4.2 `testCaptureAllFlows` 走完七段流程，产出 `01-today` … `14-settings`
- [x] 4.3 `capture(_:)` 用 `XCTAttachment(screenshot:)` + `.keepAlways`

## 5. 验证

- [x] 5.1 `npx --no-install openspec validate daystride-ui-screenshots --strict`
- [x] 5.2 `npx --no-install openspec validate --all --strict`（24 passed）
- [ ] 5.3 UI 测试执行与截图导出：本机 Windows 无 Xcode，未跑；由助手在 CI `app` job 接入后验证
- [ ] 5.4 AR、相机、相册选图、计步四类流程：模拟器无法覆盖，需真机确认
