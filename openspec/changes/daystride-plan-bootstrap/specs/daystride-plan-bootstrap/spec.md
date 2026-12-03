# Spec Delta

## Purpose

Defines how DayStride turns an empty plan store into a usable week: a
deterministic default plan factory that builds validated habit units, a
bootstrapper that fills the next seven calendar days without overwriting
existing plans, and the settings entry point that lets the user trigger the
bootstrap from the app.

## ADDED Requirements

### Requirement: Deterministic default plan factory

`DefaultPlanFactory` SHALL expose `defaultSubjects` (`数学`, `英语`, `专业课`)
and `defaultSlots` (`早晨`, `上午`, `晚上`), and a throwing static function
`units(subjects:slots:)` that pairs the arrays positionally into at most three
`HabitUnit` values. It SHALL build every unit through `PlanValidator.validate`,
SHALL assign intensity 2 to the first two units and 1 to the third, SHALL throw
`ValidationError.emptySubject` when the subject array is empty and
`ValidationError.emptyTimeSlot` when the slot array is empty, and SHALL be
deterministic: two calls with the same input SHALL differ only in unit
identifiers.

#### Scenario: Default input produces three paired units

- **WHEN** `units(subjects:slots:)` is called with the default subjects and the default slots
- **THEN** it returns three units whose subjects are 数学, 英语, 专业课 and whose time slots are 早晨, 上午, 晚上

#### Scenario: Intensities follow the fixed schedule

- **WHEN** the default units are generated
- **THEN** their intensities are 2, 2, and 1 in order

#### Scenario: The shorter array bounds the unit count

- **WHEN** two subjects are paired with three slots
- **THEN** only two units are produced

#### Scenario: Empty input is rejected

- **WHEN** the subject array is empty
- **THEN** `units(subjects:slots:)` throws `ValidationError.emptySubject`
- **WHEN** the slot array is empty
- **THEN** `units(subjects:slots:)` throws `ValidationError.emptyTimeSlot`

#### Scenario: Generation is repeatable

- **WHEN** the same subjects and slots are used twice
- **THEN** the two results match on subject, time slot, and intensity, differing only in identifiers

### Requirement: Seven-day plan bootstrapping

`PlanBootstrapper` SHALL be a `Sendable` value initialized with a
`HabitPlanStore` and a `Calendar` (defaulting to `.current`), exposing
`defaultDayCount` equal to 7 and a non-throwing function
`bootstrap(from:overwrite:subjects:slots:)`. It SHALL cover the seven calendar
days starting at `calendar.startOfDay(for: start)`, SHALL skip days that already
hold a non-empty plan when `overwrite` is false, SHALL return the number of days
actually written, and SHALL write nothing at all — returning 0 — when unit
generation fails.

#### Scenario: An empty store receives a full week

- **WHEN** the store holds no plans
- **THEN** the bootstrap returns 7 and each of the seven consecutive days holds three units

#### Scenario: Existing days are preserved

- **WHEN** one of the seven days already holds a plan and `overwrite` is false
- **THEN** the bootstrap returns 6 and that day's unit identifiers are unchanged

#### Scenario: A second run writes nothing

- **WHEN** the bootstrap runs twice on the same store without `overwrite`
- **THEN** the second run returns 0

#### Scenario: Overwrite replaces existing plans

- **WHEN** the bootstrap runs with `overwrite` true on a store that already holds plans
- **THEN** it returns 7 and the previously written unit identifiers are all replaced

#### Scenario: Generation failure writes nothing

- **WHEN** unit generation fails because the subject or slot input is empty
- **THEN** the bootstrap returns 0 and no day receives a plan

### Requirement: Settings-triggered bootstrap

`AppEnvironment` SHALL expose a `bootstrapper` built from the resolved plan
store and a `bootstrapDefaultPlan()` method that runs the bootstrap from the
current date, refreshes the today summary, and sets `startupNotice` to
`已生成本周计划 (days) 天` when days were written or
`本周计划已存在，未覆盖` when none were. The settings screen SHALL add a plan
section with the explanatory sentence
`生成本周默认计划后，可在今日页逐项打卡。` and a
`生成本周默认计划` button, without toggles or overwrite confirmation. All new
user-facing text SHALL be Chinese without emoji.

#### Scenario: The settings button writes the week and reports it

- **WHEN** the user taps the bootstrap button on a device whose plan store is empty
- **THEN** seven days receive plans, the today summary refreshes, and the notice reports the number of written days

#### Scenario: An already populated week is reported as skipped

- **WHEN** the bootstrap finds every day already planned
- **THEN** no plan is replaced and the notice says the week already exists
