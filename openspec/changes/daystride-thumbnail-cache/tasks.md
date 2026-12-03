# Tasks: daystride-thumbnail-cache

## 1. Core：像素上限

- [x] 1.1 新增 `Sources/DayStrideCore/Photo/ThumbnailSizing.swift`：`maxPixelSize(pointSize:scale:)`
- [x] 1.2 新增 `Tests/DayStrideCoreTests/ThumbnailSizingTests.swift` 三条：132 / 44 / 1

## 2. App：解码缓存

- [x] 2.1 新增 `App/Photos/PhotoThumbnailCache.swift`：`NSCache`、`cachedImage`、`image(for:data:maxPixelSize:)`、唯一 `key` 拼接
- [x] 2.2 `AppEnvironment` 加 `import UIKit` 与 `photoThumbnail(for:pointSize:scale:)`

## 3. App：列表与详情

- [x] 3.1 `TodayView` 缩略图改用 `photoThumbnail`，新增 `displayScale`
- [x] 3.2 `HistoryView` 缩略图改用 `photoThumbnail`，行内 `.contentShape` + `.onTapGesture`，`.sheet(item:)` 弹详情
- [x] 3.3 新增 `App/Views/PhotoDetailSheet.swift`：大图 + 科目 + 备注 + 摘要 + 时间 + 完成

## 4. 验证

- [x] 4.1 `npx --no-install openspec validate daystride-thumbnail-cache --strict`
- [x] 4.2 `npx --no-install openspec validate --all --strict`（23 passed）
- [ ] 4.3 `swift test`：本机 Windows 无 Swift 工具链，未跑，由 CI `swiftpm` job 执行（预期 207）
- [ ] 4.4 `xcodebuild`：本机无 Xcode，未跑，由 CI `app` job 执行
- [ ] 4.5 滚动帧率、详情页大图清晰度、`NSCache` 在内存压力下的表现：需真机确认
