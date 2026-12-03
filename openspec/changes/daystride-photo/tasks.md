# Tasks

## 1. OpenSpec 规格

- [ ] 1.1 编写 `proposal.md`（Why / What Changes / Capabilities / Impact），声明新增能力 `daystride-photo`；验证能力名与 delta 路径一致
- [ ] 1.2 编写 `specs/daystride-photo/spec.md` delta（Purpose ≥50 字符，全部 ADDED，4 条 requirement 各带 `#### Scenario`）；验证 `npx --no-install openspec validate daystride-photo --strict` 通过
- [ ] 1.3 编写 `design.md`（Context / Goals-NonGoals / Decisions / Risks）；验证写明「只存文件名」「哈希去重」「识别抽象与实现分离」三条口径
- [ ] 1.4 编写 `tasks.md`（本清单）；验证所有任务带复选框且含验证方式

## 2. 单测（red：先写测试）

- [ ] 2.1 写 `PhotoStoreTests.swift`（临时目录 + 清理）：覆盖清单 1（存读字节一致）、2（byteSize 与 64 位哈希）、3（同内容去重、同 id）、4（不同内容两文件）、5（delete 清理）、6（delete 不存在 notFound）、7（load 不存在 notFound）、8（空数据 emptyData）、9（目录自动创建）、10（重开重建哈希一致）、11（按 createdAt 升序）、12（文件名格式）；验证 12 条用例齐全
- [ ] 2.2 写 `ImageSizingTests.swift`：覆盖清单 13（4000x3000 → 1200x900）、14（不放大 100x80）、15（1.0 / 0.3 / 单调下降）；验证 3 条用例齐全
- [ ] 2.3 写 `PhotoRecordTests.swift`：覆盖清单 16（RecognizedLine Codable 往返）；验证 1 条用例齐全

## 3. 实现（green：使测试通过）

- [ ] 3.1 实现 `PhotoRecord.swift`、`PhotoStore.swift`（协议）、`PhotoStoreError.swift`；验证字段与 case 与 spec 一致
- [ ] 3.2 实现 `FilePhotoStore.swift`（目录创建与扫描、SHA-256 去重、固定时区文件名、排序、锁在同步私有方法、同步公开方法）；验证覆盖 spec 全部 scenario
- [ ] 3.3 实现 `ImageSizing.swift`（等比缩放 / 不放大 / 每边至少 1；压缩质量夹 0.3...1.0）；验证覆盖 spec 全部 scenario
- [ ] 3.4 实现 `TextRecognizing.swift`（协议、RecognizedLine、TextRecognitionError）；验证不含任何 Vision 调用

## 4. 自查与收尾

- [ ] 4.1 运行 `npx --no-install openspec validate daystride-photo --strict` 并贴原始输出；若报错按报错修改后重跑
- [ ] 4.2 对本批全部新增 .swift 文件先剥离字符串字面量与注释、再逐文件做花括号 / 圆括号配平自查；写明检查方式与结果
- [ ] 4.3 自查无 UIKit / SwiftUI / Vision 导入、`Package.swift` 未改、无新增依赖；用 `git diff --stat` 自查改动范围只含允许清单
- [ ] 4.4 声明本机无 Swift 工具链未本地编译验证；精确 `git add` 本批允许文件并本地提交（不推送、不触发或等待 CI）
