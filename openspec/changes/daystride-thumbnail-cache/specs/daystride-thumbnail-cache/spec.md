# Spec Delta

## Purpose

Defines how DayStride decodes list thumbnails at their display size instead of
full resolution, caches them in memory keyed by file name and target pixel size,
and lets the history list open a detail sheet with the photo and the recorded
observations.

## ADDED Requirements

### Requirement: Thumbnail pixel sizing

`ThumbnailSizing` SHALL expose a pure `maxPixelSize(pointSize:scale:)` function
returning the product of the point size and the scale, treating each argument
below 1 as 1. It SHALL NOT depend on UIKit, ImageIO, or Vision.

#### Scenario: A three-times scale multiplies the point size

- **WHEN** the point size is 44 and the scale is 3
- **THEN** the result is 132

#### Scenario: A single scale keeps the point size

- **WHEN** the point size is 44 and the scale is 1
- **THEN** the result is 44

#### Scenario: Zero inputs fall back to one

- **WHEN** the point size and the scale are both 0
- **THEN** the result is 1

### Requirement: Thumbnail decoding cache

`PhotoThumbnailCache` SHALL keep an `NSCache` of decoded images keyed by file name
and integer target pixel size, built in a single key helper. It SHALL expose a
lookup that returns a cached image without touching disk, and a decode function
that returns the cached image when present, otherwise decodes through
`CGImageSourceCreateThumbnailAtIndex` with the always-create, transform, and max
pixel size options, stores the result, and returns nil when the source or the
thumbnail cannot be created. It SHALL NOT print or log.

#### Scenario: A second request reuses the cached image

- **WHEN** an image for a file name and pixel size was decoded once
- **THEN** a later lookup for the same pair returns the cached image

#### Scenario: Different sizes keep separate entries

- **WHEN** the same file is requested at two pixel sizes
- **THEN** each size has its own cache entry

#### Scenario: Undecodable data yields nil

- **WHEN** the data cannot produce an image source or a thumbnail
- **THEN** the decode function returns nil and caches nothing

### Requirement: Environment thumbnail access

`AppEnvironment` SHALL expose `photoThumbnail(for:pointSize:scale:)` that computes
the pixel size through `ThumbnailSizing`, returns a cached image when present
without reading from disk, and otherwise reads the photo data and decodes it
through the cache. `photoData(for:)` SHALL keep its existing behaviour.

#### Scenario: A cache hit avoids disk access

- **WHEN** the thumbnail for a file name and pixel size is already cached
- **THEN** the method returns it without loading photo data

#### Scenario: A cache miss reads then decodes

- **WHEN** no cached image exists but the photo data does
- **THEN** the method reads the data and returns a decoded thumbnail

### Requirement: History detail sheet

The today and history lists SHALL render their 44-point thumbnails through
`photoThumbnail` using the environment display scale. Each history row SHALL be
tappable across its full width and SHALL present `PhotoDetailSheet` for the
selected entry. The sheet SHALL show the full photo scaled to fit inside a 12-point
rounded rectangle, or `这一条没有照片` when the reference or data is missing, SHALL
show the subject as a headline, the note, the observation summary when present, and
the check-in time formatted as `M月d日 HH:mm` in the `zh_CN` locale and
`Asia/Shanghai` time zone, SHALL title itself `打卡详情`, and SHALL offer a `完成`
confirmation action that dismisses it. All new text SHALL be Chinese without emoji.

#### Scenario: Tapping a history row opens the detail sheet

- **WHEN** the user taps a history row
- **THEN** a sheet shows that entry's photo and details

#### Scenario: An entry without a photo explains itself

- **WHEN** the entry has no photo reference or the data cannot be loaded
- **THEN** the sheet shows `这一条没有照片` in place of the image

#### Scenario: The detail sheet can be dismissed

- **WHEN** the user taps `完成`
- **THEN** the sheet closes
