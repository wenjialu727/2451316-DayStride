# Spec Delta

## Purpose

Defines DayStride's check-in photo pipeline — photo records that keep only file
names, a file-backed store with content-hash de-duplication, deterministic
thumbnail and compression parameter calculations, and a replaceable text
recognition abstraction — so the photo path can be verified fully offline.

## ADDED Requirements

### Requirement: Photo record and store contract

`PhotoRecord` SHALL be a public `Codable`, `Sendable`, `Equatable`,
`Identifiable` value type with `id` (`UUID`), `filename` (`String` of the form
`20261203-101500-a1b2c3d4.jpg`), `createdAt` (`Date`), `byteSize` (`Int`), and
`contentHash` (`String`, lowercase SHA-256 hex, exactly 64 characters).
`PhotoStore` SHALL be a `Sendable` protocol exposing `save(data:createdAt:)`
returning a `PhotoRecord`, `load(filename:)` returning `Data`, `allRecords()`
returning `[PhotoRecord]`, and `delete(filename:)`. `PhotoStoreError` SHALL be a
public `Error`, `Equatable`, `Sendable` enum with the cases `notFound`,
`emptyData`, and `ioFailure`.

#### Scenario: A saved photo round-trips through load

- **WHEN** data is saved and then loaded by its returned filename
- **THEN** the loaded bytes equal the saved bytes exactly

#### Scenario: A record reports its size and hash

- **WHEN** data of a known length is saved
- **THEN** the record's byteSize equals that length and its contentHash is 64 lowercase hexadecimal characters

### Requirement: File-backed photo store with content de-duplication

`FilePhotoStore` SHALL be a public `@unchecked Sendable` final class initialized
with a directory URL that SHALL be created when missing; when the directory
already exists the store SHALL scan its `.jpg` files and rebuild records,
recomputing each content hash from file contents and using the file creation
date as `createdAt` (falling back to the current time when unavailable). Saving
SHALL reject empty data with `emptyData`, compute the SHA-256 of the content, and
return the existing record without writing a second file when a record with the
same hash already exists. The filename SHALL be
`yyyyMMdd-HHmmss-<first 8 hex chars of the hash>.jpg`, formatted with a fixed
calendar and the Asia/Shanghai time zone. `load` and `delete` SHALL raise
`notFound` when the file does not exist; write failures SHALL raise `ioFailure`.
`allRecords` SHALL return a copy sorted by `createdAt` ascending, breaking ties
by filename ascending. All public methods SHALL be synchronous and protect
shared state through locking confined to synchronous private helpers.

#### Scenario: Identical content is stored only once

- **WHEN** the same bytes are saved twice
- **THEN** only one file exists and the second save returns the same record id

#### Scenario: Different contents produce separate records

- **WHEN** two different byte sequences are saved
- **THEN** two files and two records exist

#### Scenario: Deleting removes both file and record

- **WHEN** a saved photo is deleted
- **THEN** its file no longer exists and its record is gone from allRecords

#### Scenario: Deleting a missing file raises notFound

- **WHEN** delete is called with a filename that does not exist
- **THEN** it raises `PhotoStoreError.notFound`

#### Scenario: Loading a missing file raises notFound

- **WHEN** load is called with a filename that does not exist
- **THEN** it raises `PhotoStoreError.notFound`

#### Scenario: Empty data is rejected

- **WHEN** save is called with empty data
- **THEN** it raises `PhotoStoreError.emptyData`

#### Scenario: A missing directory is created

- **WHEN** the store is initialized with a directory that does not exist
- **THEN** the directory exists afterward

#### Scenario: Reopening the store rebuilds records

- **WHEN** a new store instance is created over a directory containing saved photos
- **THEN** it reports those records with hashes identical to the original saves

#### Scenario: Records are ordered by creation time

- **WHEN** photos are saved with out-of-order creation dates
- **THEN** allRecords returns them sorted by createdAt ascending

#### Scenario: The filename follows the fixed pattern

- **WHEN** any photo is saved
- **THEN** its filename matches `yyyyMMdd-HHmmss-<8 hex>.jpg`

### Requirement: Thumbnail and compression parameters

`ImageSizing.thumbnailSize(width:height:maxEdge:)` SHALL scale the longer edge
down to `maxEdge` while preserving aspect ratio, rounding each side to an
integer with a minimum of 1, and SHALL return the original dimensions unchanged
when the longer edge is already at or below `maxEdge` (never upscaling).
`ImageSizing.compressionQuality(originalBytes:targetBytes:)` SHALL return 1.0
when the target is at least the original size, SHALL decrease as the target
shrinks, SHALL be clamped into the inclusive range 0.3 through 1.0, and SHALL
return 0.3 when either input is not positive. Both functions SHALL be pure.

#### Scenario: The long edge is scaled to the maximum

- **WHEN** a 4000 by 3000 image is sized with maxEdge 1200
- **THEN** the result is 1200 by 900

#### Scenario: Smaller images are not upscaled

- **WHEN** a 100 by 80 image is sized with maxEdge 1200
- **THEN** the result is 100 by 80

#### Scenario: Compression quality never exceeds one

- **WHEN** the target size is at least the original size
- **THEN** the returned quality is 1.0

#### Scenario: Compression quality has a lower bound

- **WHEN** the target size is extremely small relative to the original
- **THEN** the returned quality is 0.3

#### Scenario: A smaller target yields lower quality

- **WHEN** two descending target sizes are compared against the same original size
- **THEN** the smaller target produces a quality no greater than the larger target's

### Requirement: Text recognition abstraction

`RecognizedLine` SHALL be a public `Codable`, `Sendable`, `Equatable` value type
with `text` (`String`) and `confidence` (`Double`). `TextRecognizing` SHALL be a
`Sendable` protocol exposing `recognizeLines(in:) async throws -> [RecognizedLine]`.
`TextRecognitionError` SHALL be a public `Error`, `Equatable`, `Sendable` enum
with the cases `emptyImage` and `unsupported`. No concrete Vision implementation
SHALL be added in this batch.

#### Scenario: RecognizedLine round-trips through Codable

- **WHEN** a `RecognizedLine` is encoded and decoded back
- **THEN** the decoded value equals the original
