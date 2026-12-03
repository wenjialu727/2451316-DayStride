# Design: daystride-thumbnail-cache

## Context

`ImagePayload.downscaledJPEG` 已经把落盘照片压到长边 1440、约 1MB 以内，但那是「存储」维度的压缩。列表要的是 44pt × 3 倍 ≈ 132 像素，两者差一个数量级以上。当前代码用 `UIImage(data:)` 拿到的是全尺寸 `CGImage`，再交给 SwiftUI 缩到 44pt —— 解码成本按原图规模付，显示收益是零。

## Decisions

### 1. 像素上限计算放 Core 纯函数

`ThumbnailSizing.maxPixelSize(pointSize:scale:)` 只做 `max(pointSize, 1) * max(scale, 1)`。

理由：这条算式要写进缓存键，算错会导致同一张图在同一尺寸下反复解码（键漂移）或不同尺寸共用一份错误缓存。它是纯算术，`swiftpm` job 能跑，三条用例锁死 132 / 44 / 1 三个边界，不需要真机屏幕。

### 2. 解码走 CGImageSourceCreateThumbnailAtIndex

不用 `UIImage(data:)`，用 `CGImageSourceCreateWithData` + `CGImageSourceCreateThumbnailAtIndex`，选项开 `CreateThumbnailFromImageAlways`、`WithTransform`、`ThumbnailMaxPixelSize`。

理由：`UIImage(data:)` 先按原图尺寸解码出完整位图，再让 SwiftUI 缩放；1400 万像素的照片在 44pt 的行里要吃掉几十 MB 峰值内存。`CGImageSourceCreateThumbnailAtIndex` 在解码阶段就按目标像素抽样，峰值内存与目标尺寸同阶。`WithTransform` 保证 EXIF 方向被应用，手机竖拍的图不会横着。

### 3. 缓存键带目标像素

键是 `"\(filename)#\(Int(maxPixelSize))"`，只在 `key(for:maxPixelSize:)` 一处拼接。

理由：同一张照片在今日页（44pt）与详情页（原图）尺寸不同，只用文件名做键会让后一次请求拿到前一次的尺寸。把尺寸编进键后，同一文件可以有多个尺寸的缓存条目，互不覆盖；键的拼写在唯一一处，避免两处格式不一致导致永远不命中。

### 4. 命中判断前移到 AppEnvironment

`photoThumbnail` 先 `cachedImage` 查缓存，未命中才 `photoData(for:)` 读盘，再交给 `PhotoThumbnailCache.image`。

理由：如果只在 `image(for:data:)` 内部查缓存，调用方必须先读盘才有 `data` 可传，缓存只省解码不省 IO。前移之后命中路径是一次字典查找，零 IO。`cachedImage` 仍然保留在缓存类型上，让「查缓存」这个动作可以被单独调用。

## Risks

- `NSCache` 在内存压力下会被系统清空：清空后下一次请求重新解码，结果正确，只是那一刻变慢。
- 缓存不随照片删除失效：本批没有删除照片的入口，`FilePhotoStore.delete` 只在打卡失败回滚时调用，且那条记录不会进入列表。将来加删除功能时需要同时 `removeObject`。
- 详情页仍同步读原图：`photoData(for:)` + `UIImage(data:)` 解的是 1440 长边的全图，进入详情的瞬间有一次可感知的等待，退出时内存才释放。

## Verification

- `ThumbnailSizing` 三条边界由 `ThumbnailSizingTests` 证明。
- 缓存命中与解码路径在真机上观察滚动帧率与内存占用；CI 只验证编译。
