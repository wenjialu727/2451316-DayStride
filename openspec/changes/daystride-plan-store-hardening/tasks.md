# Tasks: daystride-plan-store-hardening

## 1. 协议

- [x] 1.1 `HabitPlanStore` 新增 `setPlan(_:forDay:calendar:)` 与 `plan(forDay:calendar:)` 要求
- [x] 1.2 extension 给三参 `setPlan` 默认实现（转发两参）、给单参 `plan` 默认实现（传 `.current`）
- [x] 1.3 注释写明三参必须作为要求，否则经 existential 调用会静态派发到默认实现

## 2. 内存实现

- [x] 2.1 `InMemoryHabitPlanStore` 键改为 `calendar.startOfDay(for: day)`
- [x] 2.2 两参转发三参，三参为真逻辑；去重逻辑保持原样

## 3. 文件实现

- [x] 3.1 新增 `Sources/DayStrideCore/Storage/PlanEntry.swift`
- [x] 3.2 `JSONFileHabitPlanStore` 内部改存 `[PlanEntry]`，`persistLocked()` 编码 `entries` 并 `.atomic` 写入
- [x] 3.3 `init` 先解新格式，失败再摊平旧字典并按 date 升序；都失败抛 `corruptFile`；解码抽成静态方法
- [x] 3.4 同日条目原位替换，两参转发三参，`plan(forDay:calendar:)` 按 `entries` 匹配

## 4. 单元测试

- [x] 4.1 `Tests/DayStrideCoreTests/HabitPlanStoreHardeningTests.swift` 八条：深夜写入同日命中、跨日 nil、正午写入早晨命中、落盘为对象数组、旧字典可读、同日覆盖、同 id 去重、二次实例读同文件

## 5. 验证

- [x] 5.1 `npx --no-install openspec validate daystride-plan-store-hardening --strict`
- [x] 5.2 `npx --no-install openspec validate --all --strict`（16 passed）
- [ ] 5.3 `swift test`：本机 Windows 无 Swift 工具链，未跑，由 CI `swiftpm` job 执行
- [ ] 5.4 `xcodebuild`：本机无 Xcode，未跑，由 CI `app` job 执行
