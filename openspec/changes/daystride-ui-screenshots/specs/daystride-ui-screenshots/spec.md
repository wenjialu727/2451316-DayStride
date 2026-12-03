# Spec Delta

## Purpose

Defines how DayStride gains a UI test target with one end-to-end journey that
captures the app's key screens as always-kept screenshot attachments, and how the
app provides a deterministic starting state for that journey through launch
arguments.

## ADDED Requirements

### Requirement: UI test target

The project specification SHALL declare a `DayStrideUITests` target of type
`bundle.ui-testing` on iOS whose sources are the `UITests` directory, which depends
on the `DayStride` target and sets its own bundle identifier, Swift version, test
target name, signing style, and device family. The existing application target and
its settings SHALL remain unchanged.

#### Scenario: The UI test bundle builds against the app

- **WHEN** the project is generated from the specification
- **THEN** a UI testing bundle target exists that targets `DayStride`

### Requirement: Deterministic launch state

`AppEnvironment` SHALL treat the launch argument `--uitest-reset` as a request to
use in-memory stores, SHALL NOT set the storage failure notice in that case, and
SHALL leave the default file-backed path and its failure notice unchanged when the
argument is absent. It SHALL additionally, when `--uitest-seed-plan` is present,
write three plans for today with subjects `编译原理`, `最优化`, and `分布式系统` at
intensities 60, 30, and 30, and refresh the today state.

#### Scenario: A reset launch starts empty

- **WHEN** the app launches with `--uitest-reset`
- **THEN** it uses in-memory stores and shows no storage failure notice

#### Scenario: A seeded launch starts with three plans

- **WHEN** the app launches with `--uitest-reset --uitest-seed-plan`
- **THEN** today's plan holds three units and the today counters reflect them

#### Scenario: A normal launch is unaffected

- **WHEN** the app launches with no arguments
- **THEN** it uses the file-backed stores and seeds nothing

### Requirement: Stable control identifiers

The today screen SHALL identify its AR button as `today-open-ar`, its plan edit
button as `today-edit-plan`, and each check-in button as `today-checkin`. The plan
editor SHALL identify its subject field as `plan-subject`, its time-slot field as
`plan-timeslot`, and its add button as `plan-add`. The check-in sheet SHALL
identify its note field as `checkin-note` and its save button as `checkin-save`. The
companion screen SHALL identify its input as `companion-input` and its send button
as `companion-send`. Copy, interaction order, and view structure SHALL otherwise
remain unchanged.

#### Scenario: The identifiers resolve to the intended controls

- **WHEN** the journey drives the plan editor and the check-in sheet
- **THEN** each control is found by its identifier rather than by visible copy

### Requirement: Journey screenshots

`DayStrideFlowScreenshots` SHALL launch the app with `--uitest-reset` and
`--uitest-seed-plan`, SHALL assert the app reaches the foreground, and SHALL run a
single journey that opens the plan editor, fills and adds a subject, closes the
editor, opens the check-in sheet, types a note, saves, opens the history tab, opens
a history detail, dismisses it, visits the review tab, sends a companion message,
and visits the settings tab. At each of these states it SHALL attach a full-screen
screenshot with `lifetime` set to keep the attachment always, named `01-today`
through `14-settings` in order. The journey SHALL NOT use performance measurement
or visual assertions.

#### Scenario: The journey produces fourteen ordered screenshots

- **WHEN** the single journey test completes
- **THEN** fourteen always-kept screenshot attachments named from `01-today` to `14-settings` are attached to the result

#### Scenario: The journey fails fast on a missing control

- **WHEN** an identified control does not appear within the wait timeout
- **THEN** the test fails at that step and subsequent screenshots are not produced
