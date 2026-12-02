# Spec Delta

## Purpose

Defines DayStride's core domain contract — habit-unit plans, daily check-ins,
calendar-day completion-rate calculation, and plan-input validation — the
behavioral foundation that every later feature (check-in capture, AI
classification, companion dialogue, weekly review) builds on.

## ADDED Requirements

### Requirement: Habit unit plan model

A `HabitUnit` SHALL represent one planned habit unit and SHALL expose `id`
(`UUID`), `subject` (a non-empty `String`), `timeSlot` (a non-empty `String`),
and `intensity` (an `Int` constrained to the inclusive range 1–3). The type
SHALL conform to `Codable`, `Sendable`, `Hashable`, and `Identifiable`, with
identity based on `id`.

#### Scenario: HabitUnit preserves its constructed field values

- **WHEN** a `HabitUnit` is constructed with an `id`, `subject`, `timeSlot`, and `intensity`
- **THEN** each stored field is readable and equals the value it was constructed with

#### Scenario: HabitUnit is Codable and round-trips with equality

- **WHEN** a `HabitUnit` is encoded and then decoded back into a `HabitUnit`
- **THEN** the decoded value is equal to the original

#### Scenario: HabitUnit identity is based on id

- **WHEN** two `HabitUnit` values that share the same `id` are inserted into a `Set`
- **THEN** the set retains exactly one element

### Requirement: Daily check-in model

A `CheckIn` SHALL represent one daily check-in record and SHALL expose `id`
(`UUID`), `habitId` (`UUID`), `date` (`Date`), `text` (a non-empty `String`),
`photoReference` (`String?` — a file-name reference only; no file is persisted
in this batch), and `category` (`String?`, where `nil` means uncategorized).
The type SHALL conform to `Codable`, `Sendable`, `Hashable`, and
`Identifiable`, with identity based on `id`.

#### Scenario: CheckIn preserves its constructed field values including optionals

- **WHEN** a `CheckIn` is constructed with values for every field, including `nil` for `photoReference` or `category`
- **THEN** each stored field is readable and equals the value it was constructed with

#### Scenario: CheckIn is Codable and round-trips with equality

- **WHEN** a `CheckIn` is encoded and then decoded back into a `CheckIn`
- **THEN** the decoded value is equal to the original

#### Scenario: CheckIn identity is based on id

- **WHEN** two `CheckIn` values that share the same `id` are inserted into a `Set`
- **THEN** the set retains exactly one element

### Requirement: Completion rate calculation

The system SHALL compute a daily completion rate as the count of habit units
planned for a given calendar day that have at least one check-in on that same
calendar day, divided by the count of habit units planned for that calendar
day. Calendar-day membership SHALL be decided with `Calendar.current`. A
planned habit unit SHALL be counted at most once per day even if it has
multiple check-ins that day. Check-ins whose `habitId` is not among the
planned units SHALL be excluded. The result SHALL be a `Double?` within the
range 0 through 1: when there are no planned units for the day the result
SHALL be `nil`; when there are planned units but none are checked in the
result SHALL be `0.0`; when every planned unit is checked in the result SHALL
be `1.0`.

#### Scenario: All planned units checked in yields full completion

- **WHEN** every habit unit planned for a day has at least one check-in on that same calendar day
- **THEN** the completion rate is `1.0`

#### Scenario: Partial completion reflects the checked-in fraction

- **WHEN** exactly 1 of 2 planned habit units has a check-in on that calendar day
- **THEN** the completion rate is `0.5`

#### Scenario: Planned units with no check-ins yields zero

- **WHEN** a day has planned habit units but none of them has a check-in on that calendar day
- **THEN** the completion rate is `0.0`

#### Scenario: No planned units yields nil

- **WHEN** a day has no planned habit units
- **THEN** the completion rate is `nil`, regardless of any check-ins

#### Scenario: Check-ins on a different calendar day are excluded

- **WHEN** a check-in's `date` falls on a calendar day other than the day being evaluated
- **THEN** that check-in does not contribute to the evaluated day's completion rate

#### Scenario: Repeated check-ins for the same unit count once

- **WHEN** a planned habit unit has multiple check-ins on the same calendar day
- **THEN** that unit contributes exactly 1 to the checked-in count

#### Scenario: Check-ins for unplanned habit ids are excluded

- **WHEN** a check-in references a `habitId` that is not among the day's planned units
- **THEN** that check-in does not contribute to the checked-in count

#### Scenario: Calendar-day comparison crosses a month boundary

- **WHEN** one check-in is dated December 31 and another is dated January 1 of the following year
- **THEN** they are treated as belonging to different calendar days

### Requirement: Plan validation rules

The system SHALL validate habit-unit plan input before acceptance. A `subject`
SHALL be rejected when it is empty after trimming whitespace, raising
`emptySubject`; a `timeSlot` SHALL be rejected when empty, raising
`emptyTimeSlot`; an `intensity` SHALL be rejected when outside the inclusive
range 1–3, raising `invalidIntensity`. Rejections SHALL surface as a distinct
error type whose cases are exactly `emptySubject`, `emptyTimeSlot`, and
`invalidIntensity`.

#### Scenario: Empty subject is rejected

- **WHEN** a plan is validated with an empty `subject`
- **THEN** validation raises the `emptySubject` error

#### Scenario: Whitespace-only subject is rejected

- **WHEN** a plan is validated with a `subject` that contains only whitespace
- **THEN** validation raises the `emptySubject` error

#### Scenario: Empty timeSlot is rejected

- **WHEN** a plan is validated with an empty `timeSlot`
- **THEN** validation raises the `emptyTimeSlot` error

#### Scenario: Intensity below the valid range is rejected

- **WHEN** a plan is validated with `intensity` equal to 0
- **THEN** validation raises the `invalidIntensity` error

#### Scenario: Intensity above the valid range is rejected

- **WHEN** a plan is validated with `intensity` equal to 4
- **THEN** validation raises the `invalidIntensity` error
