# Design: daystride-weekly-review

## Context

`daystride-adaptive` 交付了 `SubjectStat`、`WeeklyReviewComposer`、`PlanAdjuster` 与 `StreakCalculator`，但它们只在测试里被调用：生产代码中没有任何地方把「计划 + 打卡」折算成 `[SubjectStat]`，复盘页仍是一句占位文案。本批补上缺的那一环，让 F3 闭环。

## Decisions

### 1. 统计构建放在 Core，App 只做展示与触发

`WeekStatsBuilder` 是纯函数：输入两个存储、终点日、窗口天数与日历，输出 `[SubjectStat]`。它不读 UI 状态、不读当前时间、不写存储。

理由：统计口径是 F3 的核心事实，写进 Core 才能被单测逐条锁死；写进 View 或 AppEnvironment 就只能靠肉眼验收。App 侧因此只剩三件事：调 `WeekStatsBuilder`、调 `WeeklyReviewComposer`、把结果放进 `@Observable` 属性。

### 2. 完成度用窗口汇总口径，而不是日均

`completionRate = 窗口内已打卡单元数 / 窗口内计划单元总数`。

反例：一天 1/1、另一天 0/2。日均算法给 (1.0 + 0.0) / 2 = 0.5，看起来「一半达成」；汇总口径给 1/3 ≈ 0.33，如实反映「三天里只完成一天的量」。周复盘要回答的是「这周到底做了多少」，不是「有几天的完成度还不错」，所以取汇总口径。这一条也直接决定 `WeeklyReviewComposer` 的阈值（<0.5 降强度、>=0.8 升强度）在语义上对齐。

### 3. 排序确定性来自「完成度升序 + 科目升序」

`WeeklyReviewComposer` 内部按完成度升序挑建议，同值保持输入顺序；为了让「输入顺序」本身可复现，`WeekStatsBuilder` 必须给出全序：先按 `completionRate` 升序，相同再按 `subject` 字符串升序。这样同一份数据两次运行的建议顺序一致，测试可以直接断言数组。

不用字典遍历顺序（`Dictionary` 顺序不稳定），统一 `map` 出数组后显式 `sorted`。

### 4. 复盘页调强度只走 PlanAdjuster

页面按钮只调用 `AppEnvironment.applySuggestedIntensityToToday()`，后者只调用 `PlanAdjuster.adjust(plan:stats:)`。阈值 0.5 / 0.8 / 计划数 3 只存在于 `PlanAdjuster` 与 `WeeklyReviewComposer` 内部，App 与视图层不重复实现。

理由：一旦 UI 也写一套阈值，两处口径必然漂移——建议说「下调」而按钮算出来「不动」。复用同一个组件是最省的防漂移手段。

### 5. refresh() 与 refreshReview() 单向依赖

`refresh()` 末尾调用 `refreshReview()`；`refreshReview()` 绝不回调 `refresh()`。`applySuggestedIntensityToToday()` 按需求显式先 `refresh()` 再 `refreshReview()`（后者与前者内的调用重复一次，代价是多算一次纯函数，换来调用点自解释）。

理由：双向调用会形成刷新环，`@Observable` 属性写入又触发视图重建，最后表现为「点一下按钮，界面抖动数次」。单向依赖用类型系统之外的一条约定兜住，写进 spec 与 design 各一份。

## Risks

- `InMemoryHabitPlanStore.setPlan` 以 `Calendar.current.startOfDay` 作键、查询用传入 `calendar.isDate(inSameDayAs:)`；若测试传入的日历时区与运行环境差异过大，键与查询可能跨日。本批测试固定 `Asia/Shanghai`，并把计划写在正午时刻以避开该边界，不在本批修既有实现。
- 窗口按日历日回溯，不处理用户切换时区的历史数据；属既有数据模型约束，本批不引入时区快照。
- 同科目每天多单元时，计划单元总数会随天数线性增长，`completionRate` 的分母口径与小计划（每天 1 个单元）不同；这是汇总口径的必然结果，已由 spec 明确。
