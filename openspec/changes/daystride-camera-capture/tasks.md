# Tasks: daystride-camera-capture

## 1. 相机封装

- [x] 1.1 新增 `App/Camera/CameraCaptureView.swift`：`UIViewControllerRepresentable` + `UIImagePickerController`，`sourceType = .camera`
- [x] 1.2 `static var isAvailable` 用 `UIImagePickerController.isSourceTypeAvailable(.camera)`
- [x] 1.3 `Coordinator` 实现 `didFinishPickingMediaWithInfo`（先回传图片再关闭）与 `imagePickerControllerDidCancel`

## 2. 打卡表单

- [x] 2.1 新增 `@State private var showCamera`
- [x] 2.2 抽出 `applyPhoto(from:)`，`loadPhoto` 末尾改为调用它
- [x] 2.3 相册选择器之后插入「拍照」按钮或「当前设备没有可用相机」说明
- [x] 2.4 新增 `.sheet(isPresented: $showCamera)` 与 `storeCaptured(_:)`
- [x] 2.5 `save()`、禁用条件、既有文案、`onChange(of: pickerItem)` 原样保留

## 3. 验证

- [x] 3.1 `npx --no-install openspec validate daystride-camera-capture --strict`
- [x] 3.2 `npx --no-install openspec validate --all --strict`（18 passed）
- [ ] 3.3 `xcodebuild`：本机无 Xcode，未跑，由 CI `app` job 执行
- [ ] 3.4 真机取景、快门、权限弹窗、照片方向与缩略图：模拟器无相机，需 SE2 真机确认
