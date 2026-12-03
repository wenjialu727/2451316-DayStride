# Proposal: daystride-checkin-observation

## Why

端侧识别目前只在打卡表单里活一次：表单关掉，场景标签与照片文字摘录就丢了。记录页回看只剩文字与缩略图，答辩时说「这张照片被端侧模型认出是学习场景」，屏幕上没有任何可查的证据，也没有任何数据能证明模型真跑过。

## What Changes

- `CheckIn` 追加两个可选字段 `sceneTag`、`ocrExcerpt`，`init` 末尾追加两个默认 nil 参数；不写 `CodingKeys`、不写自定义 `init(from:)`，旧 JSON 缺键由合成 `decodeIfPresent` 解出 nil。
- `CheckInDraft` 同步追加两个可选字段与默认 nil 参数。
- `CheckInService.record(_:)` 构造 `CheckIn` 时透传两项；幂等分支与照片回滚不动。
- `CheckInHistoryEntry` 追加两项与计算属性 `observationSummary`，历史页每条记录下方多一行小字。
- `AppEnvironment.checkIn` 追加两个默认 nil 参数并透传；打卡表单保存时传入表单里已算好的 `sceneTag` 与 `ocrText`。

## Impact

- 受影响能力：新增 `daystride-checkin-observation`。
- 受影响代码：`CheckIn.swift`、`CheckInDraft.swift`、`CheckInService.swift`、`CheckInHistoryBuilder.swift`、`App/AppEnvironment.swift`、`App/Views/CheckInSheet.swift`、`App/Views/HistoryView.swift`（修改）、`Tests/DayStrideCoreTests/CheckInObservationTests.swift`（新增）。
- 范围：只做「存 + 历史展示」。不做历史页筛选 / 搜索 / 全文检索，不把识别结果回填到复盘或陪伴。
- 不受影响：`Storage/**`（落盘结构随 Codable 自动扩展）、`Vision/**`、`SceneCategory` 枚举本身、其余视图、`Package.swift`、`project.yml`、CI 工作流。
