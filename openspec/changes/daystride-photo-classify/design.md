# Design: daystride-photo-classify

## Context

打卡表单已经能把相册照片压成 JPEG 并写入记录，但图片内容是完全不透明的。Core 在 macOS 上编译（`swiftpm` job），Vision 只能在 App 层使用。

## Decisions

### 1. 用 Vision 内置分类器，免模型文件与下载

`VNClassifyImageRequest` 背后是系统自带的 CoreML 图像分类模型，调用方不需要提供 `.mlmodel`，也不需要联网。

理由：课程要求的是「端侧推理」，系统内置分类器就是真实的端侧 CoreML 推理；自训练模型需要数据、标注与训练流水线，是另一个批次的量级。不下载模型意味着离线可用、无需管理版本与缓存。

### 2. Core 只做标识符到中文的纯映射，便于单测

`SceneTagMapper.insight(identifier:confidence:)` 输入英文标识符与 0~1 置信度，输出 `SceneInsight`。

理由：分类器本身无法在 CI 里断言（模拟器结果不确定、真机才稳定），但「`library` 应该显示图书馆」「0.1 置信度应该走兜底」这些是可断言的规则。把规则抽到 Core，11 条单测覆盖关键词顺序、分类归属、阈值与大小写。

### 3. 置信度阈值 0.2 拒绝低把握结果

`minimumConfidence = 0.2`，低于阈值与空标识符都走「识别不出明确场景」的兜底文案。

理由：分类器对同义词会给出大量低分候选（0.05~0.15），这类结果没有展示价值，还会让用户误以为识别准确。阈值取 0.2 是在「宁可不说」与「尽量说点什么」之间的取舍；兜底文案明确告诉用户照片照样能当证据，不制造失败感。

### 4. 关键词按顺序匹配，避免 notebook 被 book 抢走

`studyKeywords` 中 `notebook` 排在 `book` 之前，`bookcase`、`bookshelf` 同样排在 `book` 之前；匹配用 `first(where: normalized.contains($0))`。

理由：`contains` 是子串匹配，「notebook」天然包含「book」，若 `book` 在前，笔记会被判成书架。关键词数组本身就是优先级列表，顺序即规则，单测 `testNotebookWinsOverBook` 锁死这一点。

## Risks

- 系统分类器的标签集是通用英文场景词，对「考研」「自习室桌面」这类中文学习场景覆盖不全，多数时候会落到「学习场景」或「书桌与电脑」这类粗粒度标签。
- 分类器首次调用需要加载模型，模拟器上尤其慢；本批不加加载态（既有 `isLoadingPhoto` 已覆盖整段异步流程），真实耗时只能在真机确认。
- 识别结果只展示不存储，换一张照片会覆盖上一次结论；保存后记录里不保留场景标签，复盘时无法回看。
