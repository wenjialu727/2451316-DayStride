# Tasks: daystride-photo-checkin

## 1. App：图片载荷

- [x] 1.1 新增 `App/ImagePayload.swift`：`maxEdge = 1440`、`targetBytes = 1_000_000`
- [x] 1.2 `downscaledJPEG(from:)`：`CGImageSourceCreateThumbnailAtIndex` 取缩略图，质量取 `ImageSizing.compressionQuality`，解码或编码失败返回 nil

## 2. App：打卡表单

- [x] 2.1 新增 `App/Views/CheckInSheet.swift`：科目与「时段 · 强度」标题区、可选说明输入、`PhotosPicker` 选图、照片预览、错误红字、保存按钮
- [x] 2.2 `onChange(of:)` 双参签名触发 `loadPhoto(_:)`，加载中用 `isLoadingPhoto` 禁用保存
- [x] 2.3 保存调用 `environment.checkIn(unitId:text:photoData:)` 后 `dismiss()`

## 3. App：环境与视图接线

- [x] 3.1 `AppEnvironment.checkIn(unitId:text:photoData:)` 带默认值；新增 `photoData(for:)` 只读方法
- [x] 3.2 `TodayView` 未打卡行改为弹出表单；已打卡行在有照片时显示 44pt 圆角缩略图
- [x] 3.3 `ReviewView` 本周分区末尾加一行「打卡照片可在今日页查看缩略图」

## 4. 验证

- [x] 4.1 `npx --no-install openspec validate daystride-photo-checkin --strict`
- [x] 4.2 `npx --no-install openspec validate --all --strict`（11 passed）
- [ ] 4.3 `xcodebuild`：本机无 Xcode，未验证，由 CI `app` job 执行
- [x] 4.4 Core 与 Tests 未改动，`swiftpm` 结果应与上批一致（140 tests, 0 failures）
