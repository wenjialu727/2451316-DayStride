# Spec Delta

## Purpose

Defines how DayStride lets users edit today's plan by hand: pure sanitising and
merging rules in the core package, two environment methods that read-modify-write
today's plan through the existing store, a plan editor sheet reachable from the
today screen, and a header entry point that opens it.

## ADDED Requirements

### Requirement: Plan editing rules

`PlanEditing` SHALL expose `maxSubjectLength` equal to 12, `maxTimeSlotLength`
equal to 8, `defaultIntensity` equal to 30, `intensityRange` equal to 10...180, and
`defaultTimeSlot` equal to `今天`. `sanitizedSubject` SHALL trim whitespace and
return nil for empty input, truncating longer input to the subject limit.
`sanitizedTimeSlot` SHALL trim whitespace, return the default time slot for empty
input, and truncate longer input to the time-slot limit. `clampedIntensity` SHALL
clamp its argument into the intensity range. `upserting` SHALL replace a unit with
the same identifier in place or append it otherwise. `removing(id:from:)` SHALL
drop the matching unit and return the input unchanged when the identifier is
absent. These functions SHALL NOT perform IO.

#### Scenario: Blank subjects are rejected

- **WHEN** the subject is only whitespace
- **THEN** `sanitizedSubject` returns nil
- **WHEN** the subject is `  编译原理  `
- **THEN** the result is `编译原理`

#### Scenario: Long subjects are truncated

- **WHEN** the subject is 15 characters
- **THEN** the result is exactly the first 12 characters

#### Scenario: Empty time slots fall back

- **WHEN** the time slot is empty
- **THEN** the result is `今天`
- **WHEN** the time slot is `  上午  `
- **THEN** the result is `上午`

#### Scenario: Intensity is clamped to the allowed range

- **WHEN** the intensity is -5
- **THEN** the result is 10
- **WHEN** the intensity is 500
- **THEN** the result is 180
- **WHEN** the intensity is 45
- **THEN** the result is 45

#### Scenario: Upsert replaces rather than duplicates

- **WHEN** a unit is upserted into an empty plan
- **THEN** the plan holds one unit
- **WHEN** a unit sharing an existing identifier is upserted with a different intensity
- **THEN** the plan still holds one unit carrying the new intensity

#### Scenario: Removal is identifier based

- **WHEN** one of two units is removed by identifier
- **THEN** only the other unit remains
- **WHEN** an absent identifier is removed
- **THEN** the array length is unchanged

### Requirement: Environment plan editing

`AppEnvironment` SHALL expose `addTodayUnit(subject:timeSlot:intensity:)` and
`removeTodayUnit(id:)`. The add method SHALL reject a blank subject by setting the
notice `先填写科目再加进计划` without writing, SHALL otherwise build a unit from the
sanitised subject, sanitised time slot, and clamped intensity, SHALL merge it into
today's plan through `upserting`, SHALL write the merged plan for today, and SHALL
refresh. The remove method SHALL read today's plan, SHALL return without writing
when no plan exists, SHALL otherwise write the plan minus that identifier and
refresh, allowing the plan to become empty.

#### Scenario: Adding a unit reaches the today list

- **WHEN** a non-blank subject is added with an empty time slot and an out-of-range intensity
- **THEN** today's plan gains one unit with the default time slot and a clamped intensity, and the today counters refresh

#### Scenario: A blank subject writes nothing

- **WHEN** the subject is blank
- **THEN** today's plan is unchanged and the notice asks the user to fill in a subject

#### Scenario: Removing the last unit empties the plan

- **WHEN** the only unit of today's plan is removed
- **THEN** today's plan becomes empty and the today screen shows its empty state

### Requirement: Plan editor entry and sheet

The today screen SHALL add a `编辑` button in the `今日计划` section header that
presents the editor, and the editor SHALL present, inside its own navigation stack,
a `今日已有` section listing today's units with a `删除` button per row (or the
empty-state text when none exist), a `新增一条` section with subject and time-slot
fields plus an intensity stepper from 10 to 180 in steps of 10, an `加入今日计划`
button disabled while the sanitised subject is nil, and a confirmation action
labelled `完成` that dismisses the sheet. Existing rows, date formatting, AR and
motion behaviour, and the toolbar SHALL remain unchanged. All new text SHALL be
Chinese without emoji.

#### Scenario: The editor can add a unit

- **WHEN** the user enters a subject, leaves the time slot empty, picks an intensity, and taps the add button
- **THEN** the unit appears in the editor list and in today's plan, and the input fields are cleared

#### Scenario: The add button waits for a subject

- **WHEN** the subject field is empty or whitespace
- **THEN** the add button is disabled

#### Scenario: The editor can delete a unit

- **WHEN** the user taps `删除` on a row
- **THEN** that unit disappears from the editor and from the today screen, and the today counters update
