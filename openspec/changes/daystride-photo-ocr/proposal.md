# Proposal: daystride-photo-ocr

## Why

`TextRecognizing` 协议与 `RecognizedLine` 模型在照片批次就已交付，但一直没有实现：接口是空的，打卡照片里的笔记、板书、页码都读不出来。学习场景的打卡需要一个可读的证据，而不只是「这张图里像有书」。

## What Changes

- Core 新增 `TextExcerptBuilder`：把识别行过滤空白、按置信度降序取前两行、用顿号连接、超 40 字截断加省略号，纯函数、可单测。
- App 新增 `VisionTextRecognizer`：`VNRecognizeTextRequest` 实现既有的 `TextRecognizing` 协议，准确度模式、中英文优先、开启语言校正。
- 打卡表单在场景提示下面显示「照片文字：…」，识别失败不显示、不报错。

## Impact

- 受影响能力：新增 `daystride-photo-ocr`。
- 受影响代码：`Sources/DayStrideCore/Photo/TextExcerptBuilder.swift`、`Tests/DayStrideCoreTests/TextExcerptBuilderTests.swift`、`App/Vision/VisionTextRecognizer.swift`（新增）、`App/Views/CheckInSheet.swift`（修改）。
- 范围：只做「识别 + 展示摘录」。不写库、不做全文搜索、不做多语言扩展、不改打卡记录结构。
- 不受影响：`TextRecognizing.swift` 等既有照片文件、`PhotoSceneClassifier`、`AppEnvironment`、其余视图、`Package.swift`、`project.yml`、CI 工作流。
