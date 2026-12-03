# Design

## Context

参见 `proposal.md` — Why。`CheckIn.photoReference` 自 foundation 起只保存文件名，本批在此基础上加照片文件管线。repo 只允许系统框架：Foundation（文件、日期）与 CryptoKit（SHA-256），不改 `Package.swift`、不加 SPM 依赖。开发机为 Windows，无 Swift 工具链；编译与单测在 GitHub Actions（`xcode-27` runner）执行。

## Goals / Non-Goals

**Goals:**

- 打卡记录与二进制解耦：记录只存文件名，文件由 `PhotoStore` 管理。
- 内容哈希去重：同内容只落一份文件，节省空间且便于人工排查（哈希即文件名前缀）。
- 尺寸与压缩参数为纯函数，可离线断言。
- 识别层只落抽象，真实 Vision 实现留待真机批次。

**Non-Goals:**

- 不写 UI、不接相机、不调用 `VNRecognizeTextRequest`、不建 pbxproj。
- 不做图片解码 / 缩放的实际像素操作（本批只算参数）。
- 不做云同步、不做加密存储。

## Decisions

1. **记录只存文件名，二进制独立管理**
   - `PhotoRecord` 不含图片数据；`CheckIn.photoReference` 保存 `filename`。避免打卡记录（需 Codable 落 JSON）与二进制耦合，删除照片不影响打卡文本。

2. **内容哈希去重 + 哈希前缀命名**
   - `save` 先算 SHA-256；若已有同哈希记录直接返回既有记录，不写第二个文件。
   - 文件名 `yyyyMMdd-HHmmss-<hash 前 8 位>.jpg`：日期段便于人工按时间浏览，哈希段便于核对内容；前缀相同（1/2^32 碰撞概率）时后写覆盖同名文件但内容哈希相同，语义安全。
   - 备选：UUID 文件名——无法人工核对内容且不能去重，排除。

3. **固定格式化时区，避免 CI 机器时区差异**
   - `DateFormatter` 固定 `en_US_POSIX` locale、gregorian 日历、`Asia/Shanghai` 时区，保证同一 `createdAt` 在任意机器生成同一文件名，单测可稳定断言格式与去重行为。

4. **启动扫描重建记录**
   - `init` 创建目录（不存在时）；已存在则枚举 `.jpg`，逐个重算哈希、取文件创建时间（缺失用当前时间）重建记录。这样进程重启后 store 仍能 load 既有照片。

5. **同步 API + 锁只在同步私有方法内**
   - 公开方法均为同步（`save` / `load` / `delete` / `allRecords`），内部用 `NSLock`，加锁逻辑包在同步私有方法里，规避 Swift 6 对 async 上下文 `NSLock.lock()` 的 `noasync` 限制。类标 `@unchecked Sendable`，由锁保证线程安全。

6. **尺寸与压缩为纯函数**
   - `thumbnailSize`：长边 > `maxEdge` 才按比例缩放并四舍五入、每边至少 1；否则原样返回（不放大）。
   - `compressionQuality`：`target/original` 比例后夹在 0.3...1.0；非正输入与目标 ≥ 原图分别返回 0.3 / 1.0。纯函数便于断言与复用。

7. **识别抽象与实现分离**
   - `TextRecognizing` 只有协议与错误类型；`RecognizedLine` 为值类型。真实 Vision 实现由真机批次提供，本批保证管线接口稳定、测试无需系统能力。

## Risks / Trade-offs

- **Windows 无法本地编译** → 依赖 CI；CryptoKit 在 macOS runner 可用，提交前核对 import。
- **扫描大目录耗时** → 当前照片量小；若增长可在后续批次加索引缓存，协议不变。
- **哈希前缀碰撞** → 8 位十六进制仅作可读前缀，去重判定用完整 64 位哈希，不受影响。
- **文件创建时间在部分文件系统不可用** → 回退当前时间，记录仍可重建（仅排序可能偏移）。
