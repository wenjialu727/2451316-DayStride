# Design

## Context

参见 `proposal.md` — Why。既有契约：`CheckInStore` 注释明确「存储层不做业务去重，去重口径属于 CompletionCalculator」；`CheckIn.photoReference` 只存文件名；`PhotoStore` 提供 `save(data:createdAt:)` / `load` / `allRecords` / `delete`，错误为 `notFound / emptyData / ioFailure`。本批只消费这些 API，不修改任何已存在文件。

## Goals / Non-Goals

**Goals:**

- 把计划、打卡、照片三套存储串成一个同步用例层，可在 CI 离线验收。
- 幂等、回滚、撤回、概览四条规则明确且可测。
- 不改既有协议与类型，靠服务层与子协议叠加能力。

**Non-Goals:**

- 不写 UI、不接相机、不调用 OCR、不使用 async、不引入依赖。
- 不计算完成度（`recordCount` 只供 UI 展示，不替代 `CompletionCalculator`）。
- 不做跨设备同步、不做事务日志。

## Decisions

1. **幂等放服务层「先查后写」**
   - `record` 先按 `checkIns(onDay:calendar:)` 查当日同 `habitId` 的既有打卡；命中即返回 `wasCreated: false` 与原记录，不再写照片、不再追加。
   - 理由：`CheckInStore` 注释把去重口径归 `CompletionCalculator`，但「同日同习惯只允许一条」是打卡用例的业务规则，不属于存储层通用契约，改存储语义会影响其他调用方。放在服务层可显式表达且不破坏既有契约。

2. **照片与打卡一致性：先写照片 → 写打卡 → 失败回滚**
   - `append` 失败（含 `StoreError.duplicateId`）且本次确实新建了照片时，删除该照片后原样重抛原错误。
   - 回滚时 `delete` 抛 `notFound` 吞掉（文件已不存在，目标已达成）；抛 `ioFailure` 则抛出该错误覆盖原错误。
   - 取舍：孤儿文件比错误码失真更难排查（占空间、重扫时出现无主照片），因此宁可暴露存储异常也要保证不留孤儿；这一点在答辩时需说明是有意为之。

3. **undo 靠 `MutableCheckInStore` 子协议叠加写能力**
   - `CheckInStore` 无删除方法，且本批禁止给既有类型加 extension，因此新增 `public protocol MutableCheckInStore: CheckInStore { func remove(id: UUID) throws }`，`undo` 以 `any MutableCheckInStore` 为形参；`init` 仍只用 `any CheckInStore`，读路径不受影响。
   - 删除顺序：先删照片（`notFound` 视为已删除），再删记录；任一照片 `ioFailure` 直接抛出，避免删了记录留下孤儿照片。

4. **overview 只做投影**
   - 按 `plan(forDay:calendar:)` 返回顺序逐单元输出；每单元取当日同 `habitId` 的第一条打卡（存储顺序，不按时间排序）；无计划返回空数组。不排序、不补默认值、不算完成度。

5. **`recordCount` 为 UI 轻量统计**
   - `total` = 计划的去重单元数（`plan.count`），`checkedIn` = 其中当日已有打卡的单元数（按 `habitId` 去重取交集）。与 `CompletionCalculator` 口径一致但更轻，仅用于展示，避免 UI 层重复拼装。

6. **全部同步、无锁**
   - 服务本身无可变状态，存储实现各自保证线程安全；本批不引入 async 与 NSLock，避免并发语义复杂化。

## Risks / Trade-offs

- **回滚覆盖原错误** → 调用方看到的可能是 `ioFailure` 而非原始 `duplicateId`；已按需求选择「暴露存储异常优先」并在上文说明。
- **幂等只看当日同 habitId** → 跨日重复打卡属正常行为（每天都要打卡），不会误判。
- **overview 依赖存储顺序** → 若未来存储实现改变顺序，首条匹配可能变化；当前 `InMemoryCheckInStore` 与 `FilePhotoStore` 均保持插入顺序，行为确定。
- **Windows 无法本地编译** → 依赖 CI；提交前核对既有 API 签名（如 `checkIns(onDay:calendar:)` 非 throwing）。
