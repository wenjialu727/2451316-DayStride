# Proposal: daystride-camera-capture

## Why

课程 e 项的采集部分目前是缺的：打卡照片只能从相册选，App 从未真正调用过相机。SE2 真机演示时，要先解锁、翻相册、找到一张合适的照片，才触发得了打卡流程；拍照入口能把这段变成一步。

## What Changes

- 新增 `App/Camera/CameraCaptureView.swift`：`UIImagePickerController` 的 `UIViewControllerRepresentable` 包装，`sourceType = .camera`，回传 `UIImage`，并提供 `isAvailable` 供调用方判断设备能力。
- 打卡表单新增「拍照」按钮；有相机时点开系统相机，无相机时显示说明；拍到的图转 JPEG 后走与相册完全相同的降采样、场景识别与保存链路。
- 表单里把「落定照片 + 识别场景」抽成 `applyPhoto(from:)`，两条来源共用。

## Impact

- 受影响能力：新增 `daystride-camera-capture`。
- 受影响代码：`App/Camera/CameraCaptureView.swift`（新增）、`App/Views/CheckInSheet.swift`（修改）。
- 范围：只做「拍一张进当前表单」。不做多张连拍、不做视频、不做自定义相机 UI、不接 `AVFoundation` 会话。
- 不受影响：`project.yml`（相机权限文案已有）、`App/ImagePayload.swift`、`App/Vision/**`、其余视图、`Sources/**`、`Tests/**`、CI 工作流。
