# Design: daystride-photo-checkin

## Context

`daystride-photo` 交付了 `PhotoStore` / `FilePhotoStore` / `ImageSizing` / `TextRecognizing`，`daystride-checkin-flow` 交付了带照片回滚的 `CheckInService.record`，但 App 侧打卡始终 `photoData: nil`：照片能力只存在于库代码与单测中。本批把最短的一条路径接上：今日页 → 打卡表单 → 选图 → 压缩 → 落盘 → 缩略图。

## Decisions

### 1. 缩放与压缩参数完全复用 ImageSizing

`ImagePayload` 只做三件事：解码（`CGImageSource`）、取缩略图、JPEG 编码。长边上限 1440 与目标字节 1,000,000 作为 App 侧常量传入 `ImageSizing.compressionQuality(originalBytes:targetBytes:)`，质量值本身由已测的纯函数给出，不在 App 里另写公式。

理由：压缩曲线属于可测逻辑，已经在 `ImageSizing` 里被单测覆盖（含 0.3...1.0 夹取与「目标不小于原图返回 1.0」）；在 App 里复制一份就会分叉。App 剩下的部分是 `UIImage`/`CGImageSource` 这类无法在 SwiftPM 单测里跑的胶水。

### 2. 选图用 PhotosPicker，不接相机

`PhotosPicker` 是进程外选择器，App 不申请相簿读权限，`NSPhotoLibraryUsageDescription` 只在保存到相簿时才需要，因此项目里既有的 Info.plist 文案足够；相机需要 `AVCaptureSession` 或 `UIImagePickerController`，涉及权限、会话生命周期与真机调试，本批不引入。

### 3. 失败不留照片文件，由 CheckInService 保证

`CheckInService.record` 已经实现「先写照片、追加打卡失败则回滚照片」，App 只负责把 `photoData` 传进去。

理由：这是既有契约，App 侧再包一层 try/catch 回滚就是第二套实现，且容易漏掉「追加成功但 UI 失败」这类假想分支。App 的失败处理保持一件事：把中文提示写进 `startupNotice`。

### 4. 缩略图只在有照片时显示

已打卡行先看 `photoFilename`，再读 `photoData(for:)`，都成功才插入 44pt 圆角缩略图；任何一环失败就不显示，不用灰色占位方块顶替。

理由：占位图会让用户以为照片丢了或被裁剪失败；没有图就是没有图，行内其余信息（科目、时段、强度、已完成）足以表达状态。读取失败不弹提示，因为缩略图是附属信息，失败不应该打断主流程。

### 5. 打卡入口改为表单，而非直接写入

未打卡行按钮从「立即 `checkIn`」改为弹出 `CheckInSheet`，保存后才写。

理由：本批开始打卡可能带说明与照片，一次点击直接落库会让用户没有输入机会；先表单后写入也让「取消」成为自然行为（不写任何东西）。

## Risks

- `downscaledJPEG` 在每次重绘/重算时不缓存，缩略图读取在 `body` 内同步执行；照片小（缩略后 44pt 显示）但列表滚动时会有磁盘读取，属可接受代价，后续批次可加缓存。
- `kCGImageSourceThumbnailMaxPixelSize` 以点数传入，与像素比无关：HiDPI 原图会被缩到 1440 像素长边，视觉上足够，但极大原图的细节有损。
- 表单保存后立即 `dismiss()`，不等待任何动画或二次确认；保存失败时提示落在今日页的 `startupNotice`（设置页可见），表单已关闭。
