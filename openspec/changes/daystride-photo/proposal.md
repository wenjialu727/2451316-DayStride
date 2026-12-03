# Proposal

## Why

规划第 2 节 F1 要求打卡支持照片，第 3.1 节技术项 e 要求具备图像管线能力。`daystride-foundation` 已把 `CheckIn.photoReference` 固定为「只存文件名」的契约，但仓库里没有任何照片数据与文件管线。本批补齐照片记录、内容去重的文件存储、缩略图与压缩参数计算，以及可离线验收的文字识别抽象，为后续接相机与真实 Vision 实现打地基。

## What Changes

- 新增 `daystride-photo` 能力：`PhotoRecord`（id / filename / createdAt / byteSize / contentHash）与 `PhotoStore` 协议、`PhotoStoreError`。
- 新增 `FilePhotoStore`：目录不存在自动创建；启动扫描既有 `.jpg` 重建记录；保存时先算 SHA-256，同哈希直接复用既有记录不写第二份文件（内容去重）；文件名固定 `yyyyMMdd-HHmmss-<hash 前 8 位>.jpg`；查询按 createdAt 升序；锁只放在同步私有方法内。
- 新增 `ImageSizing`：`thumbnailSize` 长边等比缩放、不放大、每边至少 1；`compressionQuality` 按目标字节比线性下降并夹在 0.3...1.0。
- 新增 `TextRecognizing` 抽象、`RecognizedLine` 与 `TextRecognitionError`；不写 Vision 实现。
- 配齐 red-green 单测 16 条，全部离线（临时目录），不依赖真实相机与系统识别。

## Capabilities

### New Capabilities

- `daystride-photo`: 日拱的打卡照片数据与文件管线契约——照片记录、内容去重的文件存储、缩略图与压缩参数计算、以及可替换的文字识别抽象。

### Modified Capabilities

<!-- 本批为全新能力，无现有能力被修改。 -->

## Impact

新增 `openspec/changes/daystride-photo/`（四件套 + delta）、`Sources/DayStrideCore/Photo/`（6 个文件）、`Tests/DayStrideCoreTests/` 下 3 个测试文件。仅使用 Foundation 与 CryptoKit 系统框架，不改 `Package.swift`、不加任何 SPM 依赖；不写 UI / 相机 / Vision 调用。
