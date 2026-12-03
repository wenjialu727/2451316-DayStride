# Design: daystride-photo-ocr

## Context

`Sources/DayStrideCore/Photo/TextRecognizing.swift` 定义了 `RecognizedLine`、`TextRecognitionError` 与 `TextRecognizing` 协议，注释写着「真实 Vision 实现留待真机批次」。Core 在 macOS 上编译（`swiftpm` job），Vision 只能在 App 层。

## Decisions

### 1. Vision 只能放 App 层，因为 Core 在 macOS 编译

`VisionTextRecognizer` 落在 `App/Vision/`，Core 只有摘句的纯函数。

理由：`swiftpm` job 在 macOS 上跑 `swift build && swift test`，`import Vision` 一出现在 Core 里就编译失败。这条边界不是风格问题，是可编译性问题。

### 2. 摘句规则放 Core 做纯函数，以便单测

`TextExcerptBuilder.excerpt(from:)` 输入识别行、输出可展示字符串。

理由：识别质量无法在 CI 里断言，但「取几行、按什么排序、超长怎么截」全是确定规则，可以写 5 条单测锁死。实现里先算 `cleaned` 判空、再单独筛一次用于排序，是因为「判断有没有内容」与「取前两行」是两个不同的中间结果，混用会把空白行的数量算进截断。

### 3. 只取置信度最高的两行且限 40 字，避免刷屏

`maxLines = 2`、`maxCharacters = 40`，超长截断后追加省略号。

理由：打卡表单是一个窄表单，识别结果只是辅助信息。整段 OCR 会把「保存打卡」按钮推到屏幕外，且用户要的是「这张照片里有字」这个信号，不是全文。两行 40 字足够展示一条笔记标题或一页板书的关键句。

### 4. 识别失败静默，不回写错误

`if let lines = try? ... { ocrText = excerpt } else { ocrText = nil }`，没有错误文案。

理由：OCR 是附加信息，不是主流程。照片本身可以正常保存、场景提示已经给了内容层面的反馈；把「识别失败」写成红字会让用户以为打卡出了问题。`TextRecognitionError` 只在内部用于类型映射，不展示给用户。

## Risks

- 中文手写体与低光照照片的识别率不稳，可能识别出乱码或整行为空；`excerpt` 对空白行做了过滤，但识别错的字符会原样展示。
- 识别在场景分类之后串行执行，选图后的反馈时间叠加两次 Vision 推理；表单的 `isLoadingPhoto` 仍覆盖整段，但等待感会变长。
- 模拟器能编译、能跑 Vision，但真实拍摄照片的识别质量只能真机确认；CI 的 `app` job 不做运行时验证。
