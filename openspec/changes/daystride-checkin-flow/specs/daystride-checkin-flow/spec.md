# Spec Delta

## Purpose

Defines DayStride's check-in orchestration — idempotent same-day recording,
photo-and-checkin consistency with rollback, undo that removes both photo and
record, and a day overview projection — the synchronous use-case layer that
stitches plans, check-ins, and photos together.

## ADDED Requirements

### Requirement: Check-in draft, result, and overview models

`CheckInDraft` SHALL be a public `Sendable`, `Equatable` value type with
`habitId` (`UUID`), `date` (`Date`), `text` (`String`), `photoData` (`Data?`),
and `category` (`String?`). `CheckInResult` SHALL be a public `Sendable`,
`Equatable` value type with `checkIn` (`CheckIn`), `wasCreated` (`Bool`), and
`photoFilename` (`String?`). `TodayOverviewItem` SHALL be a public `Sendable`,
`Equatable` value type with `unit` (`HabitUnit`), `checkIn` (`CheckIn?`), and
`photoFilename` (`String?`), and an `isCheckedIn` computed property equal to
`checkIn != nil`.

#### Scenario: isCheckedIn reflects the presence of a check-in

- **WHEN** an overview item is built with a nil check-in
- **THEN** `isCheckedIn` is false

#### Scenario: isCheckedIn is true when a check-in is present

- **WHEN** an overview item is built with a non-nil check-in
- **THEN** `isCheckedIn` is true

### Requirement: Idempotent record with photo rollback

`CheckInService` SHALL be a public `@unchecked Sendable` final class
initialized with a check-in store, a plan store, a photo store, and a calendar
(defaulting to `Calendar.current`), exposing synchronous throwing use cases.
`record(_:)` SHALL first look up existing check-ins on the draft's calendar day
for the same habit; when one exists it SHALL return that check-in with
`wasCreated` false and the existing photo filename, without writing another
photo or appending another record. Otherwise, when photo data is present and
non-empty it SHALL save the photo first, then append a check-in referencing the
saved filename. If the append fails after a photo was created by this call, the
service SHALL delete that photo and rethrow the original error; a deletion that
raises `notFound` SHALL be swallowed, but a deletion raising `ioFailure` SHALL
replace the original error. The successful result SHALL set `wasCreated` true and
carry the new photo filename when one was saved.

#### Scenario: Recording without a photo succeeds

- **WHEN** a draft with no photo data is recorded for an unchecked habit
- **THEN** the result has `wasCreated` true, a nil photo filename, and the store holds one check-in

#### Scenario: Recording with a photo stores a loadable file

- **WHEN** a draft with photo data is recorded
- **THEN** the result's photo filename is non-nil, the photo can be loaded back, and the check-in references that filename

#### Scenario: Recording the same habit twice in one day is idempotent

- **WHEN** the same habit is recorded twice on the same calendar day
- **THEN** the second result has `wasCreated` false and the original check-in id, and neither the record count nor the photo file count grows

#### Scenario: Different habits on the same day are both created

- **WHEN** two different habits are recorded on the same day
- **THEN** both results have `wasCreated` true and two check-ins exist

#### Scenario: The same habit on different days creates separate records

- **WHEN** the same habit is recorded on two different calendar days, each with a photo
- **THEN** two check-ins exist and each has its own loadable photo file

#### Scenario: A failing append rolls back the new photo

- **WHEN** the append throws after the service saved a new photo
- **THEN** the error is rethrown and no new photo file remains in the directory

#### Scenario: A failing append without a photo leaves no record

- **WHEN** the append throws for a photo-less draft
- **THEN** the error is rethrown and the store holds no new check-in

### Requirement: Undo via a mutable check-in store subprotocol

The `CheckInStore` protocol SHALL NOT be modified. Instead a public
`MutableCheckInStore` subprotocol SHALL add `remove(id:) throws`. `undo(habitId:on:in:)`
SHALL delete the photos referenced by every check-in of that habit on that day
(skipping nil references; treating `notFound` as already deleted), then remove
the check-in records, returning true when at least one check-in was removed and
false, without throwing, when there were none.

#### Scenario: Undo removes the record and its photo

- **WHEN** undo runs for a habit that has a check-in with a photo
- **THEN** it returns true, the check-in is gone, and the photo file is gone

#### Scenario: Undo with no check-ins returns false

- **WHEN** undo runs for a habit with no check-in on that day
- **THEN** it returns false without throwing

#### Scenario: Undo tolerates an already-deleted photo

- **WHEN** undo runs for a check-in whose photo was deleted externally
- **THEN** it still returns true and does not raise `notFound`

### Requirement: Day overview and record count

`overview(on:)` SHALL return an empty array when the day has no plan, otherwise
one item per planned unit in plan order, matching the first check-in for that
habit on that day (in store order, not sorted by time). `recordCount(on:)` SHALL
return the day's planned unit count as `total` (0 when no plan) and the number of
those units that have a check-in as `checkedIn`, and SHALL NOT be used in place
of completion-rate calculation.

#### Scenario: No plan yields an empty overview

- **WHEN** overview runs for a day with no plan
- **THEN** it returns an empty array

#### Scenario: An unrecorded plan yields unchecked items in plan order

- **WHEN** overview runs for a planned day with no check-ins
- **THEN** the item count equals the unit count and every item is unchecked

#### Scenario: A partially recorded day marks only the recorded units

- **WHEN** only some planned units have check-ins
- **THEN** only those items are checked in and the order matches the plan

#### Scenario: Record count reports planned and checked units

- **WHEN** a day has three planned units and two check-ins
- **THEN** `recordCount` returns total 3 and checkedIn 2
