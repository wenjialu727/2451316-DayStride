# Design: daystride-checkin-observation

## Context

`CheckIn` 的 `category: String?` 自交付起从未被写入，说明「多一个可选字段」这条路在存储层是通的：`JSONFileCheckInStore` 用 `JSONEncoder`/`JSONDecoder` 整体编解码，字段增删不需要改存储代码。`CheckInHistoryEntry` 是历史页的展示模型，已经把 `habitId` 解析成科目。

## Decisions

### 1. 场景标签落库用 `String`，不用 `SceneCategory`

`CheckIn.sceneTag` 是 `String?`，存 `SceneInsight.tag`（中文标签，例如「学习场景」「图书馆」）。

理由：`SceneCategory` 是 `String` 原始值的枚举，把它直接塞进 Codable 记录意味着「枚举一旦增删 case，旧数据就解不出来」——`decodeIfPresent` 只处理「键不存在」，处理不了「键存在但值不在枚举里」。存 `String` 后，枚举再怎么演进，历史记录都是纯文本，解码永远成功。代价是失去类型约束，但历史页只展示不比较，约束收益为零。

### 2. 可选字段 + 合成 Codable，不手写 CodingKeys

`CheckIn` 与 `CheckInDraft` 都只追加 `public let xxx: String?` 与默认 nil 的 init 参数，不写 `CodingKeys`、不写 `init(from:)`。

理由：Swift 合成的 `Codable` 对可选属性用 `decodeIfPresent`，旧 JSON 缺这两个键时解出 nil，不需要迁移脚本、不需要版本号。手写 `CodingKeys` 会把这个自动行为换成手写分支，一旦漏掉某个 case（例如只写了 `decode` 没写 `decodeIfPresent`）旧数据就会整条解码失败。`CheckIn` 手写的 `==` 与 `hash` 只比较 `id`，不受字段追加影响。

### 3. 只存摘录，不存全文

写进 `ocrExcerpt` 的是 `TextExcerptBuilder` 的产物（最多两行、40 字），不是 OCR 全文。

理由：打卡记录是要长期留存的，全文会让 `check-ins.json` 随照片文字线性膨胀，而历史页一行小字也放不下全文。摘录是「这张照片里有字，内容大致是这个」的证据，与需求的证明力一致。需要全文时再引一次 OCR，成本低于长期存储。

### 4. 幂等分支不覆盖，同日同习惯以首次为准

`record` 的幂等分支（同日同习惯已存在）直接返回既有记录，不做字段合并。

理由：一次打卡是一个既成事实，第二次点打卡不改变当时识别出什么。若在这里改字段，历史页会出现「文字是第一次的、场景是第二次的」这种自相矛盾的记录。要改就删了重打（当前批次没有删除入口，语义更简单）。

## Risks

- 手工改坏旧 JSON（例如把 `sceneTag` 写成数字）会导致整条记录解码失败，`JSONFileCheckInStore` 抛 `corruptFile`，App 侧降级为内存存储。
- 重复打卡只保留首条摘要：用户拍第二张更清晰的照片重打，历史页看到的仍是第一次的场景与摘录。
- 历史页每行多一行小字，行高变高，同样天数下需要更多滚动。

## Verification

- 旧数据兼容由 `testLegacyJSONWithoutObservationKeysDecodesToNil` 证明（手写无新键的 JSON）。
- 往返由 `testObservationKeysRoundTrip` 证明。
- 透传与幂等由 `testServicePassesObservationToStoredCheckIn`、`testIdempotentRecordKeepsFirstObservation` 证明。
- 摘要三种拼接由 `testObservationSummaryVariants` 证明。
