# Proposal: daystride-photo-classify

## Why

课程 b 项要求「AI 端侧模型」。当前 App 的 AI 只有云端 DeepSeek 通道，端侧没有任何推理能力；打卡照片也只是被压缩存盘，没有任何内容层面的解读。用系统内置的图像分类器对打卡照片做一次端侧识别，既满足课程要求，也让照片从「一张图」变成「有场景语义的证据」。

## What Changes

- Core 新增 `SceneCategory` / `SceneInsight`（模型）与 `SceneTagMapper`（英文标识符 + 置信度 → 中文标签、场景大类、提示文案），纯映射、无平台框架。
- App 新增 `PhotoSceneClassifier`：`VNClassifyImageRequest` + `VNImageRequestHandler`，对给定 `UIImage` 做端侧分类，返回 Core 的 `SceneInsight`。
- 打卡表单在照片预览下方展示识别结果，读不到则不显示。

## Impact

- 受影响能力：新增 `daystride-photo-classify`。
- 受影响代码：`Sources/DayStrideCore/Vision/SceneInsight.swift`、`SceneTagMapper.swift`、`Tests/DayStrideCoreTests/SceneTagMapperTests.swift`、`App/Vision/PhotoSceneClassifier.swift`（新增）、`App/Views/CheckInSheet.swift`（修改）。
- 范围：只在选完照片后即时识别并展示。不写库、不做云端调用、不下载模型、不接自定义 `.mlmodel`。
- 不受影响：`AppEnvironment`、`ImagePayload`、其余视图、Core 既有文件与既有测试、`Package.swift`、`project.yml`、CI 工作流。
