# Spec Delta

## Purpose

Defines DayStride's storage and statistics contract — check-in and habit-plan
stores (with in-memory and JSON-file implementations), consecutive-day streak
calculation, and weekly completion summaries — the persistence and aggregation
foundation that check-in capture and weekly review features build on.

## ADDED Requirements

### Requirement: Check-in store contract

A `CheckInStore` SHALL be a `Sendable` protocol exposing `append(_:)` (throws
on a duplicate `id`), `checkIns(onDay:calendar:)` (returning check-ins whose
date falls on the same calendar day, defaulting to `Calendar.current`), and
`allCheckIns()`. The store SHALL NOT deduplicate by `habitId` or day: multiple
check-ins with different ids but the same `habitId` on the same calendar day
SHALL all be stored; deduplication is the concern of completion-rate
calculation, not the store.

#### Scenario: An appended check-in is returned by same-day query

- **WHEN** a check-in is appended and then queried with `checkIns(onDay:)` using a date in the same calendar day
- **THEN** the result includes that check-in

#### Scenario: Appending a duplicate id is rejected

- **WHEN** a check-in whose `id` already exists in the store is appended
- **THEN** `append` raises `StoreError.duplicateId` and the store is unchanged

#### Scenario: Check-ins on different calendar days do not mix in same-day query

- **WHEN** check-ins exist on two different calendar days and `checkIns(onDay:)` is queried for one of them
- **THEN** the result contains only the check-ins from that calendar day

#### Scenario: An empty store returns no check-ins for a day query

- **WHEN** a store has no check-ins and `checkIns(onDay:)` is called for any day
- **THEN** the result is an empty array

#### Scenario: Same habitId, same day, different ids are both stored

- **WHEN** two check-ins share a `habitId` and a calendar day but have different `id`s and are both appended
- **THEN** both are stored and both appear in the same-day query

### Requirement: Habit plan store contract

A `HabitPlanStore` SHALL be a `Sendable` protocol exposing `setPlan(_ units:forDay:)`
(which deduplicates units by `id`, keeping the latest occurrence) and
`plan(forDay:calendar:)` returning `[HabitUnit]?` (`nil` when no plan was set
for that calendar day). Re-setting the plan for a day SHALL replace the
previous plan for that day.

#### Scenario: A plan set for a day can be queried back

- **WHEN** `setPlan` is called with units for a day and `plan(forDay:)` is queried with a date in the same calendar day
- **THEN** the returned units equal the units that were set

#### Scenario: Re-setting the plan for a day returns the latest plan

- **WHEN** `setPlan` is called twice for the same calendar day with different units
- **THEN** `plan(forDay:)` returns the units from the second call

### Requirement: JSON file persistence

`JSONFileCheckInStore` and `JSONFileHabitPlanStore` SHALL persist their contents
as a `Codable` array (or equivalent collection) to an injected file URL, fully
overwriting the file on every write. Loading from a URL whose file does not
exist SHALL yield an empty store without error. Loading from a URL whose file
contains unparseable JSON SHALL raise `StoreError.corruptFile`. Read and write
operations SHALL be guarded by a lock so the stores are safe to call
concurrently.

#### Scenario: A JSON check-in store round-trips through a fresh instance

- **WHEN** a check-in is appended to a `JSONFileCheckInStore` and a new instance is loaded from the same file URL
- **THEN** the new instance's `allCheckIns()` equals the original appended check-ins

#### Scenario: Loading a corrupt JSON file raises corruptFile

- **WHEN** a file at the store's URL contains invalid JSON and a `JSONFileCheckInStore` is initialized from it
- **THEN** initialization raises `StoreError.corruptFile`

#### Scenario: Concurrent appends do not lose data

- **WHEN** many check-ins are appended concurrently to a store
- **THEN** `allCheckIns()` afterward contains exactly the number appended (no loss and no duplicates beyond those appended)

### Requirement: Streak calculation

`StreakCalculator` SHALL compute the consecutive-day check-in streak ending at
(and including) a given end date, counting calendar days that have at least one
check-in. If the end date itself has no check-in, counting SHALL begin at the
day before the end date (so an incomplete current day does not break the
streak). A calendar day with no check-in breaks the streak. With no check-ins
at all the result SHALL be `0`.

#### Scenario: Three consecutive days including the end date yields a streak of 3

- **WHEN** check-ins exist on the end date and the two preceding calendar days
- **THEN** the streak is 3

#### Scenario: No check-in on the end date but two preceding consecutive days yields 2

- **WHEN** the end date has no check-in but the two calendar days before it each have at least one
- **THEN** the streak is 2

#### Scenario: No check-ins yields a streak of 0

- **WHEN** there are no check-ins at all
- **THEN** the streak is 0

#### Scenario: A one-day gap resets the streak

- **WHEN** check-ins exist on day -1 and day -3 relative to the end date but not on day -2
- **THEN** the streak counts only the run up to the first gap from the end

### Requirement: Weekly summary

`WeeklySummaryCalculator` SHALL, for a week starting at an injected start date
(defaulting to a 7-day span using `Calendar.current`), produce a per-day
completion rate for each day (reusing `CompletionCalculator`, `nil` for days
with no plan) plus aggregate totals including the number of days that have a
plan and the total count of checked-in units across the week. The summary
SHALL be exposed as a public `Codable` value type.

#### Scenario: The summary reports a completion rate for each of the seven days, with nil on unplanned days

- **WHEN** a week is summarized where some days have a plan and others do not
- **THEN** the summary contains one completion rate per day (7 entries), with `nil` on days that have no plan

#### Scenario: The summary reports the correct planned-day count and checked-in unit total

- **WHEN** a week is summarized with a known number of planned days and checked-in units
- **THEN** the summary's planned-day count and total checked-in unit count match the expected values
