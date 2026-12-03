# Spec Delta

## Purpose

Defines DayStride's weekly-review and plan-adaptation contract — per-subject
statistics, deterministic review-suggestion generation by fixed thresholds, and
intensity-only plan adjustment that preserves habit-unit identity — the pure
synchronous logic behind the weekly review feature.

## ADDED Requirements

### Requirement: Subject statistics and suggestion models

`SubjectStat` SHALL be a public `Codable`, `Sendable`, `Equatable` value type
with `subject` (`String`), `plannedUnitCount` (`Int`), `checkedInUnitCount`
(`Int`), and `completionRate` (`Double` in the range 0 through 1, supplied by
the caller using the same definition as completion-rate calculation).
`SuggestionKind` SHALL be a public `String`-backed `Codable`, `Sendable`,
`CaseIterable` enum with exactly the cases `reduceIntensity`, `keepSteady`,
`increaseIntensity`, `rerouteTimeSlot`, and `maintainStreak`.
`ReviewSuggestion` SHALL be a public `Codable`, `Sendable`, `Equatable` value
type with `kind` (`SuggestionKind`), `subject` (`String?`, `nil` meaning a
global suggestion), and `reason` (Chinese text citing only facts and numbers
present in the input, with no medical or psychological conclusions).
`WeeklyReview` SHALL be a public `Codable`, `Sendable`, `Equatable` value type
with `headline` (`String`) and `suggestions` (`[ReviewSuggestion]`).

#### Scenario: WeeklyReview and ReviewSuggestion round-trip through Codable

- **WHEN** a `WeeklyReview` containing suggestions with and without a subject is encoded and decoded back
- **THEN** the decoded value equals the original

#### Scenario: SuggestionKind exposes the five kinds

- **WHEN** `SuggestionKind.allCases` is inspected
- **THEN** it contains exactly reduceIntensity, keepSteady, increaseIntensity, rerouteTimeSlot, and maintainStreak

### Requirement: Deterministic weekly review composition

`WeeklyReviewComposer.compose(subjectStats:streakDays:maxSuggestions:)` SHALL
produce suggestions purely from fixed thresholds with no randomness and no
model involvement. For each subject stat: a `completionRate` below 0.5 SHALL
yield `reduceIntensity`; a rate at least 0.5 and below 0.8 SHALL yield
`rerouteTimeSlot`; a rate at least 0.8 with `plannedUnitCount` at least 3 SHALL
yield `increaseIntensity`; a rate at least 0.8 with `plannedUnitCount` below 3
SHALL yield `keepSteady`. When `streakDays` is at least 7 a global
`maintainStreak` suggestion with `subject` equal to `nil` SHALL be appended. The
returned suggestion count SHALL NOT exceed `maxSuggestions`; when truncation is
needed, global suggestions come first and subject suggestions are ordered by
ascending `completionRate`. With no subject stats the `headline` SHALL be
`本周还没有可复盘的计划` and `suggestions` SHALL be empty. Otherwise the
`headline` SHALL contain the count of distinct subjects present in the input,
computed by de-duplication without inventing subjects.

#### Scenario: A subject below 0.5 is told to reduce intensity

- **WHEN** a subject stat has `completionRate` 0.3
- **THEN** its suggestion kind is `reduceIntensity` and its subject is that subject

#### Scenario: A subject at the 0.5 lower bound is told to reroute its time slot

- **WHEN** a subject stat has `completionRate` exactly 0.5
- **THEN** its suggestion kind is `rerouteTimeSlot`

#### Scenario: A subject at 0.79 is told to reroute its time slot

- **WHEN** a subject stat has `completionRate` 0.79
- **THEN** its suggestion kind is `rerouteTimeSlot`

#### Scenario: A high-rate subject with at least three planned units is told to increase intensity

- **WHEN** a subject stat has `completionRate` 0.8 and `plannedUnitCount` 3
- **THEN** its suggestion kind is `increaseIntensity`

#### Scenario: A high-rate subject with fewer than three planned units keeps steady

- **WHEN** a subject stat has `completionRate` 0.9 and `plannedUnitCount` 2
- **THEN** its suggestion kind is `keepSteady`

#### Scenario: A streak of at least seven days appends a global suggestion

- **WHEN** `streakDays` is 7 or more and at least one subject stat exists
- **THEN** the suggestions include a `maintainStreak` suggestion whose subject is nil

#### Scenario: A shorter streak appends no global suggestion

- **WHEN** `streakDays` is below 7
- **THEN** no suggestion has a nil subject

#### Scenario: Truncation keeps global suggestions first

- **WHEN** more suggestions exist than `maxSuggestions` and a global suggestion is present
- **THEN** the returned list has exactly `maxSuggestions` entries and includes the global suggestion

#### Scenario: No subject stats yields an empty suggestion list

- **WHEN** `compose` is called with an empty subject stats array
- **THEN** the headline is non-empty and the suggestions array is empty

#### Scenario: Headline reports the de-duplicated subject count

- **WHEN** the input stats contain repeated subjects
- **THEN** the headline contains the number of distinct subjects

### Requirement: Intensity-only plan adjustment

`PlanAdjuster.adjust(plan:stats:)` SHALL return a plan of the same length and
order as the input, changing only `intensity`. For each unit, a matching
`SubjectStat` (by subject) SHALL be used: a `completionRate` below 0.5 lowers
`intensity` by 1; a rate at least 0.8 with `plannedUnitCount` at least 3 raises
`intensity` by 1; otherwise `intensity` is unchanged. Every adjusted intensity
SHALL stay within the inclusive range 1 through 3. A unit with no matching stat
SHALL be preserved unchanged; no unit SHALL be added or removed. An empty plan
SHALL yield an empty array. `id`, `subject`, and `timeSlot` SHALL never change.

#### Scenario: A low-completion subject lowers intensity by one

- **WHEN** a plan unit's subject has `completionRate` 0.3 and the unit intensity is 2
- **THEN** the adjusted unit has intensity 1

#### Scenario: A high-completion subject raises intensity by one

- **WHEN** a plan unit's subject has `completionRate` 0.9, `plannedUnitCount` 4, and the unit intensity is 2
- **THEN** the adjusted unit has intensity 3

#### Scenario: Intensity never drops below one

- **WHEN** a plan unit with intensity 1 has a low-completion subject
- **THEN** the adjusted unit keeps intensity 1

#### Scenario: Intensity never rises above three

- **WHEN** a plan unit with intensity 3 has a high-completion subject
- **THEN** the adjusted unit keeps intensity 3

#### Scenario: Units without matching stats are preserved unchanged

- **WHEN** the plan contains a unit whose subject has no matching stat
- **THEN** that unit keeps its id, subject, timeSlot, and intensity, and the overall order is unchanged
