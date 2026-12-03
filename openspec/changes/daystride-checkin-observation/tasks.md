# Tasks: daystride-checkin-observation

## 1. Core：字段与透传

- [x] 1.1 `CheckIn` 追加 `sceneTag`、`ocrExcerpt` 与两个默认 nil 的 init 参数（不写 `CodingKeys` / `init(from:)`）
- [x] 1.2 `CheckInDraft` 同步追加两个可选字段与默认 nil 参数
- [x] 1.3 `CheckInService.record` 构造 `CheckIn` 时透传两项，幂等与回滚不动

## 2. Core：历史展示模型

- [x] 2.1 `CheckInHistoryEntry` 追加两项与 `observationSummary`
- [x] 2.2 `build` 透传 `checkIn.sceneTag`、`checkIn.ocrExcerpt`

## 3. 单元测试

- [x] 3.1 新增 `Tests/DayStrideCoreTests/CheckInObservationTests.swift` 五条：旧 JSON 兼容、往返、服务透传、幂等不覆盖、摘要三种拼接

## 4. App：接线

- [x] 4.1 `AppEnvironment.checkIn` 追加两个默认 nil 参数并透传
- [x] 4.2 `CheckInSheet` 新增 `sceneTag` 状态，`applyPhoto` 同时赋值，`save()` 传入两项
- [x] 4.3 `HistoryView` 行内追加摘要小字

## 5. 验证

- [x] 5.1 `npx --no-install openspec validate daystride-checkin-observation --strict`
- [x] 5.2 `npx --no-install openspec validate --all --strict`（22 passed）
- [ ] 5.3 `swift test`：本机 Windows 无 Swift 工具链，未跑，由 CI `swiftpm` job 执行（预期 204）
- [ ] 5.4 `xcodebuild`：本机无 Xcode，未跑，由 CI `app` job 执行
- [ ] 5.5 真机上已有 `check-ins.json` 的迁移表现：需真机确认
