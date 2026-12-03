# Spec Delta

## Purpose

Defines how DayStride presents check-in history: a pure builder in the core
package that groups check-ins by calendar day in descending order, orders entries
by time within each day, resolves each entry's subject from that day's plan, and
caps the number of days, plus a read-only history tab that renders the result.

## ADDED Requirements

### Requirement: History building rules

`CheckInHistoryBuilder` SHALL expose `defaultLimit` equal to 30 and
`fallbackSubject` equal to `已删除的计划`, and a pure
`build(checkIns:plansByDay:calendar:limit:)` function returning
`[CheckInHistoryDay]`. It SHALL return an empty array when `limit` is not
positive or no check-ins exist, SHALL group check-ins by
`calendar.startOfDay(for:)`, SHALL order days descending, SHALL order entries
within a day by `date` descending, SHALL resolve each entry's subject from the
plan units of that day matching `habitId` falling back to `fallbackSubject`, and
SHALL keep at most `limit` days. It SHALL NOT perform IO.

#### Scenario: Empty input produces no days

- **WHEN** no check-ins are supplied
- **THEN** the result is an empty array

#### Scenario: Days are ordered descending

- **WHEN** check-ins fall on December 2 and December 3
- **THEN** two days are returned with the December 3 midnight first

#### Scenario: Entries within a day are ordered by time descending

- **WHEN** one day holds check-ins at 08:10, 13:00, and 21:30
- **THEN** a single day is returned whose entries are ordered 21:30, 13:00, 08:10

#### Scenario: Subjects resolve from the day's plan

- **WHEN** a check-in's identifier matches a unit in that day's plan
- **THEN** the entry carries that unit's subject
- **WHEN** a check-in's identifier matches no unit
- **THEN** the entry carries `已删除的计划`

#### Scenario: The limit keeps the most recent days

- **WHEN** check-ins span two days and the limit is one
- **THEN** only the most recent day is returned

### Requirement: History data assembly

`AppEnvironment` SHALL expose
`historyDays(limit:) -> [CheckInHistoryDay]` that collects the plans for the most
recent `limit` days keyed by calendar day, reads all check-ins from the store, and
delegates ordering and subject resolution to `CheckInHistoryBuilder`.

#### Scenario: Plans are collected per day before building

- **WHEN** history is requested for the default limit
- **THEN** each of the last 30 days with a plan contributes its units to the subject lookup

### Requirement: History tab rendering

The app SHALL add a `记录` tab labelled with `clock.arrow.circlepath` placed after
the review tab, showing a `HistoryView` inside a navigation stack. `HistoryView`
SHALL render a title `记录`, SHALL show `还没有打卡记录` when there are no days,
SHALL otherwise render one section per day titled with the Chinese date format
`M月d日 EEEE`, SHALL render each entry with subject, text, time in `HH:mm`, and a
44-point rounded thumbnail when a photo reference resolves to data, SHALL
minimise the navigation bar on scroll, and SHALL load its days once through a task
modifier without a duplicate appearance reload. Dates SHALL be formatted with the
`zh_CN` locale and the `Asia/Shanghai` time zone. All new text SHALL be Chinese
without emoji.

#### Scenario: An empty history explains itself

- **WHEN** no check-ins exist
- **THEN** the view shows the empty-state line instead of any section

#### Scenario: A history entry renders its details

- **WHEN** a day holds entries with photos
- **THEN** each row shows the subject, text, time, and a rounded thumbnail

#### Scenario: Days reload when the tab appears

- **WHEN** the history tab is shown
- **THEN** the day list is assembled once from the environment
