# Proposal: daystride-thumbnail-cache

## Why

两处体验问题都在缩略图上：

1. 今日页与记录页的行内缩略图都是「`photoData(for:)` 同步读盘 → `UIImage(data:)` 全图解码 → 缩到 44pt」。`UIImage(data:)` 按原图尺寸解码，一张 1440 长边的照片解码后占几 MB，列表每次重算 body 都重走一遍，记录累积后滚动明显掉帧。
2. 记录页的缩略图只是装饰：点不开，用户看得到「有照片」却看不到照片内容，也没有地方确认当时识别出的场景与摘录。

## What Changes

- Core 新增 `ThumbnailSizing.maxPixelSize(pointSize:scale:)`：点尺寸乘屏幕倍率的纯函数，对零与负值兜底。
- App 新增 `PhotoThumbnailCache`：`NSCache` 按「文件名 + 目标像素」缓存，未命中时用 `CGImageSourceCreateThumbnailAtIndex` 按目标像素解码。
- `AppEnvironment` 新增 `photoThumbnail(for:pointSize:scale:)`：先查缓存，命中时连读盘都省。
- 今日页与记录页的缩略图改用 `photoThumbnail`；记录页行可点击，弹出 `PhotoDetailSheet` 显示大图、科目、备注、观察摘要与时间。

## Impact

- 受影响能力：新增 `daystride-thumbnail-cache`。
- 受影响代码：`Sources/DayStrideCore/Photo/ThumbnailSizing.swift`、`Tests/DayStrideCoreTests/ThumbnailSizingTests.swift`、`App/Photos/PhotoThumbnailCache.swift`、`App/Views/PhotoDetailSheet.swift`（新增）、`App/AppEnvironment.swift`、`App/Views/TodayView.swift`、`App/Views/HistoryView.swift`（修改）。
- 范围：内存缓存 + 按需求解码 + 一个详情页。不做磁盘缓存、不做异步加载队列、不做缩放手势。
- 不受影响：`photoData(for:)` 的行为、`Photo/**` 既有文件、存储格式、其余视图、`Package.swift`、`project.yml`、CI 工作流。
