# Spec Delta

## Purpose

Defines how DayStride summarises the last seven days of plans and check-ins per
subject, and how the review screen turns that summary into visible advice plus a
one-tap intensity adjustment for the current day, completing the weekly-review
and self-adaptation feature.

## ADDED Requirements

### Requirement: Deterministic per-subject window statistics

`WeekStatsBuilder` SHALL expose `defaultWindowDays` equal to 7 and a static
function `subjectStats(plans:checkIns:endingOn:windowDays:calendar:)` that walks
the window of `windowDays` calendar days ending on the day of `endingOn`
(inclusive), deriving each day with `calendar.startOfDay(for:)` followed by
`calendar.date(byAdding:.day, value: -offset)` rather than fixed 24-hour
arithmetic, and skipping days with no plan. For each subject it SHALL report the
total planned units in the window, the number of those units that have at least
one check-in with the same habit identifier on the same day (counted once),
and a completion rate computed from those window totals rather than by
averaging daily rates. Check-ins whose habit identifier is not part of that
day's plan SHALL NOT be counted. The result SHALL be sorted by completion rate
ascending and then by subject ascending, SHALL be empty when no day in the
window holds a plan or when `windowDays` is not positive, and SHALL be identical
across repeated calls with the same input.

#### Scenario: A single day with partial completion

- **WHEN** one day plans three units and two of them are checked in
- **THEN** the result holds one stat with three planned units, two checked units, and a rate of two thirds

#### Scenario: The same unit checked in twice counts once

- **WHEN** a planned unit receives two check-ins on the same day
- **THEN** the subject's checked unit count increases by one

#### Scenario: Check-ins outside the plan are ignored

- **WHEN** a check-in on a window day references a habit identifier that is not in that day's plan
- **THEN** it does not affect any subject's counts

#### Scenario: The window bounds the aggregation

- **WHEN** a plan exists on a day older than `windowDays` before `endingOn`
- **THEN** that day's units are excluded from the statistics

#### Scenario: Rates use window totals

- **WHEN** one day completes one of one unit and another day completes zero of two
- **THEN** the rate is one third, not the average of the two daily rates

#### Scenario: Ordering is stable and deterministic

- **WHEN** several subjects have different rates, and two share the same rate
- **THEN** the lower rate sorts first and the tied pair sorts by subject ascending

### Requirement: Review state in the app environment

`AppEnvironment` SHALL expose read-only `weekStats`, `streakDays`, and
`weeklyReview` state, together with `refreshReview()` and
`applySuggestedIntensityToToday()`. `refreshReview()` SHALL compute the window
statistics through `WeekStatsBuilder`, compute the streak through
`StreakCalculator` over all stored check-ins, compose the review through
`WeeklyReviewComposer`, and SHALL NOT modify `startupNotice`.
`applySuggestedIntensityToToday()` SHALL read today's plan, SHALL set a Chinese
notice and stop when the plan is missing or empty, and otherwise SHALL adjust the
plan through `PlanAdjuster`, write it back through `HabitPlanStore`, refresh both
the today summary and the review, and report a Chinese success notice.
`refresh()` SHALL call `refreshReview()` at its end, and `refreshReview()` SHALL
NOT call `refresh()`.

#### Scenario: Refreshing the summary also refreshes the review

- **WHEN** `refresh()` runs
- **THEN** the window statistics, streak, and weekly review are recomputed without touching `startupNotice`

#### Scenario: Adjusting without a plan reports why

- **WHEN** `applySuggestedIntensityToToday()` runs on a day with no plan
- **THEN** no plan is written and the notice says the day has no plan

#### Scenario: Adjusting a planned day rewrites intensities only

- **WHEN** today has a plan and review statistics exist
- **THEN** the stored plan keeps identifiers, subjects, and time slots while intensities may change by at most one step

### Requirement: Review screen

The review screen SHALL remain a `List` titled `复盘` and SHALL show three
parts: a week section with the review headline (falling back to
`本周还没有可复盘的计划`) and a line reading `已连续打卡 (n) 天`; a suggestions
section listing each suggestion as a title line combining a Chinese kind label
with the subject (or `整体` when the subject is absent) plus a caption reason
line, or `暂无建议，先按当前计划执行` when there are none; and an action section
with a `按建议调整今日强度` prominent button and the caption
`只调整强度，不改科目与时段。`. The kind labels SHALL be `下调强度`,
`维持强度`, `提升强度`, `调整时段`, and `保持连续`. Refreshing on appearance
SHALL call both the today summary refresh and the review refresh. All text SHALL
be Chinese without emoji.

#### Scenario: Suggestions render with kind labels

- **WHEN** the review holds suggestions of any kind
- **THEN** each row shows the mapped Chinese kind label, the subject or the overall marker, and the reason in caption style

#### Scenario: An empty review shows the fallback text

- **WHEN** the review holds no suggestions
- **THEN** the suggestions section shows the no-suggestion sentence

#### Scenario: The adjustment button delegates to the environment

- **WHEN** the user taps the adjustment button
- **THEN** the environment performs the intensity adjustment and the screen reflects the refreshed summary on its next appearance
