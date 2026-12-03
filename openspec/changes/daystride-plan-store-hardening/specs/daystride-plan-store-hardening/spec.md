# Spec Delta

## Purpose

Defines the hardened contract for habit plan storage: a calendar-aware write
requirement with a compatibility default, day keys normalised by the calendar the
caller supplies, and a JSON file format built from ordered plan entries that can
still read the legacy date-keyed dictionary.

## ADDED Requirements

### Requirement: Calendar-aware write requirement

`HabitPlanStore` SHALL require `setPlan(_:forDay:)`,
`setPlan(_:forDay:calendar:)`, and `plan(forDay:calendar:)`. It SHALL provide a
default implementation of the three-argument `setPlan` that forwards to the
two-argument form, and a default implementation of the single-argument `plan`
that uses the current calendar. Implementations that provide their own
calendar-aware logic SHALL implement the three-argument form directly and
forward the two-argument form to it, so that calls through an existential still
dispatch to the implementation's own logic.

#### Scenario: A two-argument-only implementation still conforms

- **WHEN** a store type implements only `setPlan(_:forDay:)` and `plan(forDay:calendar:)`
- **THEN** it satisfies the protocol through the default three-argument implementation

#### Scenario: Calendar logic is not bypassed through an existential

- **WHEN** both built-in stores are addressed as `any HabitPlanStore`
- **THEN** writes and reads use the calendar supplied by the caller rather than the default implementation

### Requirement: Calendar-normalised day keys

Both stores SHALL derive the stored day key as `calendar.startOfDay(for: day)`
using the calendar passed to the three-argument write, and SHALL match a stored
entry to a query day with `calendar.isDate(_:inSameDayAs:)` using the calendar
passed to the read. Duplicate unit identifiers within one day SHALL collapse to
the last occurrence, and a repeated write for the same day SHALL replace the
previous plan for that day.

#### Scenario: A late-night write is visible earlier the same day

- **WHEN** a plan is written at 23:30 and read at 00:10 of the same calendar day with the same calendar
- **THEN** the read returns that plan

#### Scenario: A morning write is visible at noon

- **WHEN** a plan is written at 12:00 and read at 08:00 of the same calendar day
- **THEN** the read returns that plan

#### Scenario: Adjacent days stay separate

- **WHEN** a plan is written at 23:30 and read at 00:10 of the next calendar day
- **THEN** the read returns nil

#### Scenario: Repeated writes keep the latest plan

- **WHEN** the same day is written twice with different plans
- **THEN** only the second plan is returned

#### Scenario: Duplicate identifiers keep the last unit

- **WHEN** a day is written with two units sharing one identifier
- **THEN** the read returns a single unit for that identifier carrying the later values

### Requirement: Entry-array persistence with legacy compatibility

`JSONFileHabitPlanStore` SHALL persist an ordered array of `PlanEntry` values,
each carrying a `date` and its `units`, writing the whole file atomically. Its
initializer SHALL decode the entry array first, SHALL fall back to the legacy
`[Date: [HabitUnit]]` dictionary form flattened into entries sorted by date, and
SHALL throw `StoreError.corruptFile` only when neither form decodes. A write for a
day already present SHALL replace that entry in place so the stored order stays
stable.

#### Scenario: The persisted file is an array of entry objects

- **WHEN** a plan is written and the file is parsed as JSON
- **THEN** the top level is an array of objects and each object carries a date and a units value

#### Scenario: A legacy dictionary file still loads

- **WHEN** the file was written in the legacy date-keyed dictionary form
- **THEN** initialization succeeds and the plan for that day can be read back

#### Scenario: A second store instance reads the same file

- **WHEN** a plan is written and a new store is created over the same file
- **THEN** it returns the same plan

#### Scenario: Corrupt data is reported

- **WHEN** the file content matches neither the entry array nor the legacy dictionary
- **THEN** initialization throws `StoreError.corruptFile`
