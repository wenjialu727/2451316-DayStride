# Spec Delta

## Purpose

Defines DayStride's iOS app shell — an observable environment that wires the
core stores, photo library, check-in service, and companion engine together,
plus four minimal screens (today, review, companion, settings) and a XcodeGen
project specification that derives the app from the SwiftPM package.

## ADDED Requirements

### Requirement: XcodeGen project specification

The repository SHALL provide a `project.yml` that declares the `DayStride` iOS
application target (deployment target iOS 17.0), sources under `App`, a package
dependency on the local `DayStrideCore` package product, and an app bundle
identifier `com.2451316.DayStride` with Swift 6.0. Generated artifacts
(`DayStride.xcodeproj/`, `App/Info.plist`) SHALL be git-ignored and SHALL NOT be
committed.

#### Scenario: The app target derives from the package

- **WHEN** XcodeGen generates the project from `project.yml`
- **THEN** the generated `DayStride` target depends on the `DayStrideCore` package product and compiles the `App` sources

#### Scenario: Generated artifacts are ignored

- **WHEN** the project and its Info.plist are generated locally
- **THEN** `.gitignore` excludes `DayStride.xcodeproj/`, `App/Info.plist`, and `DerivedData/`

### Requirement: App environment assembly and degradation

`AppEnvironment` SHALL be a `@MainActor` `@Observable` class holding a check-in
store, plan store, photo store, `CheckInService`, and `CompanionEngine`, plus
`startupNotice`, `todayItems`, `todayTotal`, and `todayCheckedIn`. On
initialization it SHALL attempt JSON file stores and a file photo store under
an application-support `DayStride` directory; if any of those fail it SHALL fall
back to in-memory check-in and plan stores with a photo store in a temporary
directory, and if that also fails to an in-memory photo store, setting
`startupNotice` to a Chinese message that data is memory-only. The companion
engine SHALL be built with an empty provider list and the template fallback so
no API key enters the app. `refresh()` SHALL recompute the day's overview and
record count; `checkIn(unitId:)` SHALL record a draft and refresh, writing a
Chinese error message into `startupNotice` on failure.

#### Scenario: The environment exposes a refresheable day summary

- **WHEN** `refresh()` runs
- **THEN** `todayItems`, `todayTotal`, and `todayCheckedIn` reflect the check-in service's overview and record count for the current day

#### Scenario: Recording a check-in updates the summary

- **WHEN** `checkIn(unitId:)` succeeds for a planned unit
- **THEN** the refreshed summary marks that unit as checked in

#### Scenario: Storage failure degrades with a notice

- **WHEN** the file-backed stores cannot be created
- **THEN** the environment uses in-memory implementations and sets `startupNotice` to a Chinese storage-fallback message

#### Scenario: The companion engine uses only the template fallback

- **WHEN** the environment is initialized
- **THEN** its companion engine has no cloud provider and therefore no API key

### Requirement: Four-tab application shell

The app SHALL open into a `TabView` with four tabs — today (calendar icon),
review (chart icon), companion (bubble icon), and settings (gear icon) — each
wrapped in a `NavigationStack`. The today screen SHALL show the current date in
Chinese with the Asia/Shanghai time zone, a completion line of the form
completed over total, one row per planned unit showing subject, time slot, and
intensity, a check-in button on unrecorded rows, a completed marker on recorded
rows, and an empty-state message when there is no plan. The review screen SHALL
show only today's progress plus a single placeholder sentence and SHALL NOT
compute weekly statistics. The companion screen SHALL send a user message
through the engine, building a context whose completion rate is nil when the
plan total is zero, whose streak is zero, and whose recent subjects are the
distinct planned subjects capped at five, appending the reply text to the
message list. The settings screen SHALL show the version, a storage note, and
the startup notice when present, with no destructive action. All user-facing
text SHALL be Chinese without emoji.

#### Scenario: The today screen reflects recorded and unrecorded units

- **WHEN** the today screen renders a plan where some units are checked in
- **THEN** recorded rows show the completed marker and unrecorded rows show a check-in button

#### Scenario: An empty plan shows the empty state

- **WHEN** the day has no planned units
- **THEN** the today screen shows the no-plan message

#### Scenario: The companion reply is appended to the conversation

- **WHEN** the user sends a non-empty message
- **THEN** the user message and the engine's reply text both appear in the message list

#### Scenario: Settings surfaces the storage fallback notice

- **WHEN** `startupNotice` is non-nil
- **THEN** the settings screen displays it
