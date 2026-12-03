# Spec Delta

## Purpose

Defines how DayStride persists the on-device observations taken at check-in time —
the scene label and the photo text excerpt — inside the check-in record itself, so
history can show evidence that recognition ran, while keeping previously stored
records decodable without migration.

## ADDED Requirements

### Requirement: Observation fields on check-in records

`CheckIn` SHALL carry two optional fields, `sceneTag` and `ocrExcerpt`, appended
after `category`, with initialiser parameters defaulting to nil. `CheckInDraft`
SHALL carry the same two optional fields with initialiser parameters defaulting to
nil. Both types SHALL rely on synthesised `Codable` conformance without custom
`CodingKeys` or a custom `init(from:)`, so records written before these fields
existed decode with both values nil. The identity semantics of `CheckIn` SHALL
remain equality and hashing on `id` alone.

#### Scenario: Legacy records decode without the new keys

- **WHEN** a stored record JSON omits `sceneTag` and `ocrExcerpt`
- **THEN** decoding succeeds with both values nil and the remaining fields intact

#### Scenario: New observations survive a round trip

- **WHEN** a record carrying `学习场景` and `第三章极限` is encoded and decoded
- **THEN** both values are preserved exactly

### Requirement: Observations are written through the check-in service

`CheckInService.record(_:)` SHALL copy `sceneTag` and `ocrExcerpt` from the draft
into the newly created record. Its idempotent branch for an existing record of the
same habit on the same day SHALL keep returning that record without overwriting
either observation, and the photo rollback path SHALL remain unchanged.

#### Scenario: A recorded draft stores its observations

- **WHEN** a draft carrying a scene tag and an excerpt is recorded
- **THEN** the stored record carries both values

#### Scenario: A repeated check-in keeps the first observations

- **WHEN** the same habit is recorded twice on one day with different observations
- **THEN** the second call reports that nothing was created and the stored record still holds the first values

### Requirement: History exposes an observation summary

`CheckInHistoryEntry` SHALL carry optional `sceneTag` and `ocrExcerpt` values
defaulting to nil and SHALL expose `observationSummary`, which returns the tag and
the excerpt joined by ` · ` when both exist, the tag alone when only it exists,
`照片文字 ` followed by the excerpt when only the excerpt exists, and nil when
neither exists. `CheckInHistoryBuilder.build` SHALL pass both values from each
check-in into the entry.

#### Scenario: Both observations produce a joined summary

- **WHEN** an entry holds a scene tag and an excerpt
- **THEN** the summary joins them with ` · `

#### Scenario: A single observation is shown alone

- **WHEN** only the scene tag exists
- **THEN** the summary is the tag
- **WHEN** only the excerpt exists
- **THEN** the summary is `照片文字 ` followed by the excerpt

#### Scenario: No observations produce no summary

- **WHEN** neither value exists
- **THEN** the summary is nil

### Requirement: App wiring for observations

`AppEnvironment.checkIn` SHALL accept optional `sceneTag` and `ocrExcerpt`
parameters defaulting to nil and SHALL forward them into the draft it records,
keeping its existing success refresh and failure notice. The check-in sheet SHALL
keep a scene-tag state alongside the existing scene text, SHALL set both from the
classifier result and clear both when classification yields nothing, and SHALL
pass the tag and the OCR excerpt when saving. `HistoryView` SHALL render the
summary beneath the entry text as a tertiary caption when present. Existing copy,
disabled conditions, photo handling, and recognition logic SHALL remain unchanged.

#### Scenario: Saving a recognised photo stores both observations

- **WHEN** the user saves a check-in whose photo produced a scene tag and an OCR excerpt
- **THEN** the record stores both values

#### Scenario: The history row shows the summary

- **WHEN** a history entry carries observations
- **THEN** the row shows the summary beneath its text in a tertiary caption
