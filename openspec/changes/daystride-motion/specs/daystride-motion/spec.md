# Spec Delta

## Purpose

Defines how DayStride reads two independent CoreMotion sensors — step counting
and activity classification — into a platform-neutral snapshot, summarises that
snapshot deterministically into a headline and an encouragement flag, and
surfaces the result on the today screen while degrading gracefully on devices
without sensor support.

## ADDED Requirements

### Requirement: Platform-neutral motion model

`Sources/DayStrideCore/Motion` SHALL provide `MotionActivityKind` (cases
`stationary`, `walking`, `running`, `cycling`, `automotive`, `unknown`, with a
Chinese `label` mapping to `静坐`, `步行`, `跑步`, `骑行`, `乘车`, `活动`),
`MotionSnapshot` (`steps`, `activity`, `capturedAt`), and `MotionProviding`
declaring `todaySnapshot() async -> MotionSnapshot?`. These core types SHALL NOT
import or reference CoreMotion, UIKit, or any other Apple sensor framework.

#### Scenario: The core package stays platform-neutral

- **WHEN** the core sources are compiled on macOS
- **THEN** no file under `Sources/DayStrideCore` imports or names CoreMotion, CMPedometer, or UIKit

#### Scenario: Activity kinds map to Chinese labels

- **WHEN** the label of `walking` is read
- **THEN** it is `步行`, and the label of `unknown` is `活动`

### Requirement: Deterministic motion summary

`MotionSummarizer` SHALL expose `dailyStepGoal` equal to 6000 and
`encourageThreshold` equal to 3000, and a pure `summarize(_:)` function that
clamps negative step counts to zero and produces one of three headlines: at or
above the goal, `今天已走 (steps) 步，活动量达标`; at or above the encouragement
threshold, `今天已走 (steps) 步，再走一走就达标`; otherwise
`今天只走了 (steps) 步，起来动一动`. It SHALL set `encouragesCheckIn` when the
activity is walking, running, or cycling, or when the step count reaches the
encouragement threshold.

#### Scenario: Steps below the threshold use the low tier

- **WHEN** the snapshot carries 2999 steps and no activity
- **THEN** the headline names the low tier and the summary does not encourage a check-in

#### Scenario: Threshold boundaries are inclusive

- **WHEN** the snapshot carries 3000 steps
- **THEN** the middle headline is produced and the summary encourages a check-in
- **WHEN** the snapshot carries 5999 steps
- **THEN** the middle headline is still produced
- **WHEN** the snapshot carries 6000 steps
- **THEN** the goal headline is produced

#### Scenario: Negative steps clamp to zero

- **WHEN** the snapshot carries a negative step count
- **THEN** the summary reports zero steps and the low-tier wording for zero

#### Scenario: Active motion alone encourages a check-in

- **WHEN** the snapshot carries 10 steps with the walking activity
- **THEN** the summary encourages a check-in
- **WHEN** the snapshot carries 10 steps with the stationary activity
- **THEN** the summary does not encourage a check-in

### Requirement: Two independent CoreMotion queries

`CoreMotionProvider` SHALL query `CMPedometer` for the steps between the start of
the current day and now, and `CMMotionActivityManager` for the activity over the
last hour, as two independent queries guarded by
`CMPedometer.isStepCountingAvailable()` and
`CMMotionActivityManager.isActivityAvailable()`. It SHALL return nil when both
queries yield nothing, otherwise a snapshot whose missing step count defaults to
zero. Each continuation SHALL resume exactly once, and callbacks SHALL NOT take
locks.

#### Scenario: A device with both sensors returns a full snapshot

- **WHEN** both sensors are available and report data
- **THEN** the snapshot carries the day's step count and the most recent activity kind

#### Scenario: A device without sensors returns nil

- **WHEN** neither sensor is available, as on the simulator
- **THEN** `todaySnapshot()` returns nil

### Requirement: Motion section on the today screen

`AppEnvironment` SHALL expose a `motion` provider and an optional
`motionSummary`, and `loadMotion()` SHALL read the snapshot asynchronously and
store its summarised form. The today screen SHALL add a motion section before the
plan section showing the summary headline, a caption naming the activity
(`设备判断：(label)`) or `设备暂时判断不出活动类型` when the kind is absent, and
`这个设备暂时读不到步数` when no summary exists; it SHALL trigger the read with a
task modifier while keeping the existing refresh on appearance. All new text SHALL
be Chinese without emoji.

#### Scenario: A summary renders with its activity caption

- **WHEN** a motion summary exists
- **THEN** the section shows the headline and a caption with the Chinese activity label

#### Scenario: No summary renders the fallback line

- **WHEN** no summary can be produced
- **THEN** the section shows the unavailable line instead of a step count
