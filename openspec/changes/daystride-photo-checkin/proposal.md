# Proposal: daystride-photo-checkin

## Why

照片管线（`PhotoStore` / `FilePhotoStore` / `ImageSizing`）与打卡编排（`CheckInService.record`）都已交付并单测覆盖，但 App 侧打卡一律不带照片：`AppEnvironment.checkIn(unitId:)` 只写文字，今日页也不展示任何缩略图。照片能力在界面上完全不可见。

## What Changes

- 新增 `ImagePayload`：把相册取到的原始图片解码、按长边上限缩放，再用 `ImageSizing.compressionQuality` 算出的质量编码为 JPEG。
- 新增 `CheckInSheet`：打卡表单，一句话说明 + 相册选图 + 预览 + 保存。
- `AppEnvironment.checkIn` 增加 `text` 与 `photoData` 参数（带默认值，旧调用语义不变），新增只读的 `photoData(for:)`。
- 今日页未打卡行改为弹出打卡表单；已打卡行在有照片时显示缩略图。
- 复盘页本周分区补一行说明，指向今日页查看缩略图。

## Impact

- 受影响能力：新增 `daystride-photo-checkin`。
- 受影响代码：`App/ImagePayload.swift`、`App/Views/CheckInSheet.swift`（新增）、`App/AppEnvironment.swift`、`App/Views/TodayView.swift`、`App/Views/ReviewView.swift`（修改）。
- 不受影响：`Sources/DayStrideCore/**`、`Tests/**`、`Package.swift`、`project.yml`、CI 工作流、其余视图。本批不接相机、不做 OCR、不新增依赖。
