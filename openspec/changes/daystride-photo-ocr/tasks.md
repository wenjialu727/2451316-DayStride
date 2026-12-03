# Tasks: daystride-photo-ocr

## 1. Core：摘句

- [x] 1.1 新增 `Sources/DayStrideCore/Photo/TextExcerptBuilder.swift`：`maxLines = 2`、`maxCharacters = 40`
- [x] 1.2 `excerpt(from:)`：过滤空白、置信度降序、顿号连接、超长截断加省略号

## 2. 单元测试

- [x] 2.1 新增 `Tests/DayStrideCoreTests/TextExcerptBuilderTests.swift` 五条：空数组、全空白、取最高两行、超长截断、恰好 40 字

## 3. App：Vision 实现

- [x] 3.1 新增 `App/Vision/VisionTextRecognizer.swift`：`VNRecognizeTextRequest`、`.accurate`、`["zh-Hans", "en-US"]`、语言校正
- [x] 3.2 取图失败抛 `emptyImage`；请求与 handler 失败映射为 `.unsupported`；每条路径只 resume 一次

## 4. App：表单展示

- [x] 4.1 `CheckInSheet` 新增 `ocrText` 状态
- [x] 4.2 `applyPhoto` 末尾识别并取摘录，失败清空
- [x] 4.3 场景提示之后插入「照片文字：」caption

## 5. 验证

- [x] 5.1 `npx --no-install openspec validate daystride-photo-ocr --strict`
- [x] 5.2 `npx --no-install openspec validate --all --strict`（19 passed）
- [ ] 5.3 `swift test`：本机 Windows 无 Swift 工具链，未跑，由 CI `swiftpm` job 执行（预期 188）
- [ ] 5.4 `xcodebuild`：本机无 Xcode，未跑，由 CI `app` job 执行
- [ ] 5.5 识别效果与耗时：需真机确认
