# Spec Delta

## Purpose

Defines how DayStride excerpts on-device text recognition results from a check-in
photo: a pure builder in the core package that selects and trims the most
confident lines, a Vision-backed recogniser in the app, and a caption in the
check-in sheet that shows the excerpt without blocking the save flow.

## ADDED Requirements

### Requirement: Excerpt builder

`TextExcerptBuilder` SHALL expose `maxLines` equal to 2 and `maxCharacters` equal
to 40, and a pure `excerpt(from:)` function that trims each recognised line,
ignores blank lines, orders the remaining lines by descending confidence, keeps at
most the first `maxLines`, joins them with `、`, and truncates the joined string to
`maxCharacters` characters appending `…` when it exceeds the limit. It SHALL return
nil when every line is blank or the input is empty.

#### Scenario: Empty input produces no excerpt

- **WHEN** the lines array is empty
- **THEN** the result is nil

#### Scenario: Blank lines produce no excerpt

- **WHEN** every line contains only spaces, tabs, or newlines
- **THEN** the result is nil

#### Scenario: The most confident two lines are joined in confidence order

- **WHEN** three lines carry confidences 0.4, 0.9, and 0.6 in that source order
- **THEN** the excerpt joins the 0.9 line and the 0.6 line with `、`, in that order, without an ellipsis

#### Scenario: Over-long text is truncated with an ellipsis

- **WHEN** the selected text exceeds 40 characters
- **THEN** the result is 40 characters followed by `…`, totalling 41 characters

#### Scenario: Text exactly at the limit is kept whole

- **WHEN** the selected text is exactly 40 characters
- **THEN** the result is those 40 characters with no ellipsis

### Requirement: Vision text recognition

`VisionTextRecognizer` SHALL conform to `TextRecognizing` and implement
`recognizeLines(in:) async throws -> [RecognizedLine]` using
`VNRecognizeTextRequest` with accurate recognition, Chinese and English language
hints, and language correction enabled. It SHALL throw
`TextRecognitionError.emptyImage` when the data cannot be decoded into an image
with a backing `CGImage`, SHALL map request and handler failures to
`TextRecognitionError.unsupported` without forwarding underlying error text,
SHALL return one line per observation using the top candidate's string and
confidence, and SHALL resume its continuation exactly once on every path. It
SHALL NOT print, log, take locks, or require a main-actor context.

#### Scenario: Recognised observations become lines

- **WHEN** the request returns observations with top candidates
- **THEN** each observation contributes one line carrying the candidate text and a `Double` confidence

#### Scenario: Undecodable data is rejected

- **WHEN** the data cannot be decoded into an image with a `CGImage`
- **THEN** the call throws `TextRecognitionError.emptyImage` before any request is made

#### Scenario: Recognition failure surfaces as unsupported

- **WHEN** the request reports an error or the handler throws
- **THEN** the call throws `TextRecognitionError.unsupported` exactly once

### Requirement: Excerpt caption in the check-in sheet

The check-in sheet SHALL keep an OCR state, SHALL set it from the excerpt builder
after recognising the applied photo, SHALL clear it when recognition fails, and
SHALL render `照片文字：(excerpt)` as a caption in the secondary style directly
below the scene hint when present. Saving behaviour, disabled conditions, camera
handling, and existing copy SHALL remain unchanged.

#### Scenario: A recognised photo shows its excerpt

- **WHEN** the applied photo yields at least one non-blank recognised line
- **THEN** the sheet shows the excerpt caption under the scene hint

#### Scenario: A failed recognition hides the caption

- **WHEN** recognition throws or yields no non-blank lines
- **THEN** no excerpt caption is rendered and no error is shown
