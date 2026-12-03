# Design: daystride-camera-capture

## Context

打卡表单已有相册选图链路：`loadTransferable` → `ImagePayload.downscaledJPEG` → 场景识别 → 赋 `photoData`。`project.yml` 的 Info.plist 已含 `NSCameraUsageDescription`。模拟器没有相机，CI 只能验证编译。

## Decisions

### 1. 用 UIImagePickerController，不自建 AVFoundation 会话

`CameraCaptureView` 包装 `UIImagePickerController`，`sourceType = .camera`，由系统提供取景、快门、取消与重拍。

理由：自建 `AVCaptureSession` 要自己处理预览层、设备切换、方向、闪光灯、权限拒绝、会话中断，是完整相机的规模；本批要的是「拍一张照片当作打卡证据」，系统相机足够且零维护。`isAvailable` 用 `UIImagePickerController.isSourceTypeAvailable(.camera)` 判断，调用方据此决定显示按钮还是说明。

### 2. 相机图与相册图共用同一套降采样与场景识别

拍到的 `UIImage` 先 `jpegData(compressionQuality: 1.0)` 转成原始 JPEG，再交给既有的 `ImagePayload.downscaledJPEG(from:)`；落定与识别统一走新增的 `applyPhoto(from:)`。

理由：两条来源如果各写一套压缩与识别，参数必然漂移（一张长边 1440、另一张 4032），落盘体积与缩略图表现就不一致。共用一处也意味着场景识别失败时的清空逻辑只有一份。

### 3. 关闭相机页由父视图 @State 控制

`CameraCaptureView` 不用 `@Environment(\.dismiss)`，只暴露 `onCapture` / `onCancel` 两个闭包；父视图持有 `showCamera` 并在两个闭包里置 false。

理由：`UIViewControllerRepresentable` 里拿 SwiftUI 的 dismiss 环境值去关一个 UIKit 模态，语义会分裂（谁承载了 presentation）。父视图用 `.sheet(isPresented:)` 呈现，就由父视图负责收起；`didFinish` 里先回调图片再回调关闭，保证图片先到、页面后关。

### 4. 无相机设备显示说明，而不是隐藏整段

`if CameraCaptureView.isAvailable { Button("拍照") ... } else { Text("当前设备没有可用相机") }`。

理由：模拟器上直接隐藏会让「为什么表单里没有拍照」变成不可诊断的问题；显示说明既告诉用户原因，也让模拟器截图能证明这段代码被执行到。

## Risks

- 模拟器没有相机，CI 只能证明编译通过；真实取景、快门、权限弹窗必须 SE2 真机确认。
- `Coordinator` 持有 `onCapture` / `onCancel` 两个闭包，闭包又捕获父视图的 `showCamera` 与 `Task`；若将来把这两个闭包换成捕获 `self` 的强引用链，可能形成引用环。当前实现是值捕获的 `@escaping` 闭包，父视图随 sheet 一起释放，没有环。
- 相机照片的 `imageOrientation` 在转成 JPEG 时可能被烘焙或丢失，导致预览与缩略图方向不对；`ImagePayload` 走的是 `CGImageSourceCreateThumbnail` + `kCGImageSourceCreateThumbnailWithTransform`，理论上按 EXIF 校正，但必须真机确认。
