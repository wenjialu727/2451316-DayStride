# Tasks: daystride-photo-classify

## 1. Core：场景模型

- [x] 1.1 `Sources/DayStrideCore/Vision/SceneInsight.swift`：`SceneCategory`（study / food / outdoor / other）、`SceneInsight`
- [x] 1.2 `Sources/DayStrideCore/Vision/SceneTagMapper.swift`：`minimumConfidence = 0.2`、`unknownTag`、三组关键词、`insight(identifier:confidence:)`、`studyTag(for:)`

## 2. 单元测试

- [x] 2.1 `Tests/DayStrideCoreTests/SceneTagMapperTests.swift` 十一条用例：图书馆、书架、notebook 优先、书桌、饮食、咖啡、户外、低置信度兜底、空标识符、大写归一、未命中

## 3. App：端侧分类

- [x] 3.1 `App/Vision/PhotoSceneClassifier.swift`：`VNClassifyImageRequest` + `VNImageRequestHandler`，`async -> SceneInsight?`
- [x] 3.2 取图失败、请求报错、结果缺失、`perform` 抛错四条失败路径都返回 nil，每条路径只 resume 一次

## 4. App：表单展示

- [x] 4.1 `CheckInSheet` 新增 `sceneText` 状态
- [x] 4.2 `loadPhoto` 末尾调用分类器并写入/清空 `sceneText`
- [x] 4.3 照片预览之后、错误提示之前插入 caption 文案

## 5. 验证

- [x] 5.1 `npx --no-install openspec validate daystride-photo-classify --strict`
- [x] 5.2 `npx --no-install openspec validate --all --strict`（15 passed）
- [ ] 5.3 `swift test`：本机 Windows 无 Swift 工具链，未跑，由 CI `swiftpm` job 执行
- [ ] 5.4 `xcodebuild`：本机无 Xcode，未跑，由 CI `app` job 执行
- [ ] 5.5 分类器真实输出：模拟器结果不稳定，需真机确认
