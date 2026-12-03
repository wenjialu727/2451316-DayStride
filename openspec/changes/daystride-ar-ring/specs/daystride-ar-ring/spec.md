# Spec Delta

## Purpose

Defines how DayStride turns this week's planned and completed unit counts into a
placeable augmented-reality ring: pure segment geometry in the core package, a
RealityKit ring of blocks anchored to a detected horizontal plane, and a today
screen entry point that stays disabled while the week has no plan.

## ADDED Requirements

### Requirement: Ring segment geometry

`RingGeometry` SHALL expose `defaultGapFraction` equal to 0.08 and
`minimumUsableRatio` equal to 0.1, plus `segments(planned:completed:gapFraction:)`
which returns an empty array when `planned` is not positive and otherwise
divides the circle into `planned` slots, placing each segment at
`index / planned` with a usable width of
`max(slot - gapFraction * slot, slot * minimumUsableRatio)` and marking the first
`min(max(0, completed), planned)` segments as filled. It SHALL also expose
`overallFraction(planned:completed:)` returning 0 when `planned` is not positive
and otherwise the completion ratio clamped into 0...1. Every segment SHALL have a
strictly positive width, consecutive segments SHALL leave a gap, and the final
segment SHALL NOT extend past the full circle.

#### Scenario: No planned units produce no segments

- **WHEN** `planned` is zero
- **THEN** the segment array is empty and the overall fraction is zero

#### Scenario: A fully completed single unit starts at zero

- **WHEN** one unit is planned and completed
- **THEN** the only segment starts at fraction zero and is filled

#### Scenario: Four units with two completed

- **WHEN** four units are planned and two are completed
- **THEN** four segments are produced with start fractions 0, 0.25, 0.5, and 0.75, and only the first two are filled

#### Scenario: Negative completions fill nothing

- **WHEN** the completed count is negative
- **THEN** every segment is unfilled

#### Scenario: Segments are separated but stay inside the circle

- **WHEN** the ring is generated for any positive plan count
- **THEN** each segment's end is greater than its start, each segment's end is less than the next segment's start, and the last end is at most one

#### Scenario: Overall fraction is clamped

- **WHEN** three of four units are completed
- **THEN** the overall fraction is 0.75
- **WHEN** the plan is empty
- **THEN** the overall fraction is zero
- **WHEN** more units are completed than planned
- **THEN** the overall fraction is one

### Requirement: AR ring rendering

`WeeklyRingARView` SHALL render an `ARView` driven by an explicit
`ARWorldTrackingConfiguration` with horizontal plane detection, SHALL anchor the
ring with `AnchorEntity(plane: .horizontal, minimumBounds:)` rather than manual
ray casting, and SHALL overlay a caption reading
`(completed)/(planned) 已完成，把手机对着桌面慢慢移动，圆环会自动落下` on a thin
material background. The ring entity SHALL build one box mesh per segment at
radius 0.12, colouring filled segments with the system blue accent and unfilled
segments with translucent system grey, positioning each block at the segment
mid-angle and orienting it tangentially, and SHALL return an empty entity when
there are no segments. The implementation SHALL NOT use `ARSCNView`, an AR
coaching overlay, AR delegate callbacks, locks, or printing.

#### Scenario: The ring is anchored to a detected table

- **WHEN** the AR view starts and a horizontal plane larger than the minimum bounds is detected
- **THEN** the ring entity appears on that plane without manual tapping to place it

#### Scenario: Filled and unfilled segments differ visually

- **WHEN** the ring renders a partially completed week
- **THEN** completed segments use the blue accent and remaining segments use translucent grey

#### Scenario: An empty plan renders no blocks

- **WHEN** no units are planned
- **THEN** the ring entity contains no block children

### Requirement: AR entry point on the today screen

The today screen SHALL add a week-progress AR section between the motion section
and the plan section, containing a `用 AR 查看本周计划环` button that presents the
AR view, disabled when the week's planned unit count is zero, plus a caption
reading `本周还没有计划，先生成默认计划` in that disabled case and
`扫描桌面即可放置圆环` otherwise. The week counts SHALL be summed from the review
statistics. All new text SHALL be Chinese without emoji.

#### Scenario: The button is unavailable without a plan

- **WHEN** the week holds no planned units
- **THEN** the AR button is disabled and the caption explains that a plan is needed first

#### Scenario: A planned week opens the AR ring

- **WHEN** the week holds planned units and the user taps the button
- **THEN** the AR view is presented with the week's completed and planned totals
