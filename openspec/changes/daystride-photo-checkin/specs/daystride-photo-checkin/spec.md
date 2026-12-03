# Spec Delta

## Purpose

Defines how DayStride attaches a photo to a check-in: a payload helper that
downscales and re-encodes library images, a check-in sheet that collects a photo
and a one-line note, environment methods that persist the photo through the
existing check-in service, and the today and review screens that surface the
result.

## ADDED Requirements

### Requirement: Downscaled photo payload

`ImagePayload` SHALL expose `maxEdge` equal to 1440 points and `targetBytes`
equal to 1,000,000, and a function `downscaledJPEG(from:)` that builds an image
source with `CGImageSourceCreateWithData`, requests a thumbnail with
`kCGImageSourceCreateThumbnailFromImageAlways`,
`kCGImageSourceThumbnailMaxPixelSize` set to `maxEdge`,
`kCGImageSourceCreateThumbnailWithTransform`, and
`kCGImageSourceShouldCacheImmediately`, and encodes the result as JPEG through
`UIImage(cgImage:)`, using the quality returned by
`ImageSizing.compressionQuality(originalBytes:targetBytes:)`. It SHALL return nil
when the source or thumbnail cannot be created or when encoding fails, and SHALL
NOT special-case inputs already smaller than the target.

#### Scenario: A large photo is downscaled and compressed

- **WHEN** a library image larger than the byte target is passed in
- **THEN** the returned JPEG has a longest edge of at most 1440 pixels and was encoded at a quality below 1.0

#### Scenario: An unreadable payload yields nil

- **WHEN** the input bytes cannot be decoded into an image
- **THEN** `downscaledJPEG(from:)` returns nil

### Requirement: Check-in with photo and note

`AppEnvironment.checkIn(unitId:text:photoData:)` SHALL accept an optional note
defaulting to `完成` and optional photo bytes, SHALL record a draft carrying both
through `CheckInService`, SHALL refresh the today summary on success, and SHALL
keep the existing Chinese failure notice on error. `AppEnvironment` SHALL also
expose `photoData(for:)`, returning nil instead of throwing and never writing a
notice. `CheckInSheet` SHALL present the unit subject and its time slot with
intensity, a multi-line optional note field, a `PhotosPicker` limited to images,
a preview of the chosen photo when present, a red error line when loading fails,
and a `保存打卡` button disabled while a photo is loading or while a selection has
not finished processing. Choosing a photo SHALL load it through the picker,
downscale it with `ImagePayload`, and clear any previous error. Saving SHALL call
the environment and dismiss the sheet.

#### Scenario: Saving attaches the photo to the record

- **WHEN** the user picks a photo, writes a note, and saves
- **THEN** the check-in is recorded with that note and the downscaled JPEG, and the sheet closes

#### Scenario: Saving without a photo still records a note

- **WHEN** the user saves without choosing a photo
- **THEN** the check-in is recorded with the note and no photo reference

#### Scenario: A failed pick reports in place

- **WHEN** the picker payload cannot be read or processed
- **THEN** the sheet shows a Chinese red error line and keeps the save button disabled until a valid photo is processed

### Requirement: Photo thumbnails in the app

The today screen SHALL open `CheckInSheet` for an unchecked unit instead of
recording immediately, and SHALL render a 44-point rounded thumbnail beside the
completed marker when the check-in has a photo that the environment can load,
showing no placeholder otherwise. The review screen's week section SHALL end with
the caption `打卡照片可在今日页查看缩略图`. All new text SHALL be Chinese without
emoji.

#### Scenario: An unchecked row opens the sheet

- **WHEN** the user taps the check-in button of an unchecked unit
- **THEN** the sheet appears for that unit and no record is written until the sheet saves

#### Scenario: A photo-bearing record shows a thumbnail

- **WHEN** a checked row's record references a photo that can be loaded
- **THEN** the row shows a small rounded thumbnail beside the completed marker

#### Scenario: A photo-less record shows no placeholder

- **WHEN** a checked row's record has no photo reference
- **THEN** the row shows no thumbnail and no placeholder image
