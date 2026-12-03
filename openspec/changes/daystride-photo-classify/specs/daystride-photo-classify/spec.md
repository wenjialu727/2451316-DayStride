# Spec Delta

## Purpose

Defines how DayStride classifies a check-in photo on device: a pure mapping in the
core package that turns a classifier identifier and confidence into a Chinese
tag, scene category, and headline, plus a Vision-backed classifier in the app that
feeds the check-in sheet after a photo is chosen.

## ADDED Requirements

### Requirement: Scene insight mapping

`SceneTagMapper` SHALL expose `minimumConfidence` equal to 0.2, `unknownTag` equal
to `其他场景`, and ordered keyword lists for study, food, and outdoor scenes, and
SHALL provide `insight(identifier:confidence:)` returning a `SceneInsight` with a
tag, a `SceneCategory`, and a headline. It SHALL lowercase the identifier, SHALL
return the unknown insight with the headline
`识别不出明确场景，照片照样能当打卡证据` when the identifier is empty or the
confidence falls below the minimum, and otherwise SHALL match study keywords
first, then food keywords, then outdoor keywords, using substring containment in
list order. Study matches SHALL map to `笔记与资料`, `图书馆`, `书架`, or
`书桌与电脑` with the headline `识别为：(tag)（学习场景）`; food matches SHALL map
to `饮品与咖啡` for cafe, coffee, or cup keywords and `饮食` otherwise with the
headline `识别为：(tag)（饮食场景）`; outdoor matches SHALL use `户外` with the
headline `识别为：户外（户外场景）`; unmatched identifiers SHALL use `其他场景`
with the headline `识别为：其他场景`.

#### Scenario: A library identifier is a study scene

- **WHEN** the identifier is `library` with confidence 0.9
- **THEN** the tag is `图书馆`, the category is study, and the headline is `识别为：图书馆（学习场景）`

#### Scenario: Notebook is not stolen by book

- **WHEN** the identifier is `notebook` with confidence 0.7
- **THEN** the tag is `笔记与资料` rather than the shelf tag

#### Scenario: Shelf and desk identifiers map to their own tags

- **WHEN** the identifier is `bookcase` with confidence 0.8
- **THEN** the tag is `书架`
- **WHEN** the identifier is `desk` with confidence 0.6
- **THEN** the tag is `书桌与电脑`

#### Scenario: Food and drink identifiers differ

- **WHEN** the identifier is `food` with confidence 0.5
- **THEN** the tag is `饮食` and the category is food
- **WHEN** the identifier is `coffee` with confidence 0.4
- **THEN** the tag is `饮品与咖啡`

#### Scenario: Outdoor identifiers are recognised

- **WHEN** the identifier is `park` with confidence 0.5
- **THEN** the tag is `户外` and the category is outdoor

#### Scenario: Low confidence falls back

- **WHEN** the identifier is `library` but the confidence is 0.1
- **THEN** the tag is `其他场景`, the category is other, and the headline explains no clear scene was found
- **WHEN** the identifier is empty with confidence 0.9
- **THEN** the same fallback insight is returned

#### Scenario: Matching ignores case

- **WHEN** the identifiers `BOOKSHELF` and `bookshelf` are both mapped at confidence 0.9
- **THEN** both produce the identical insight

### Requirement: On-device photo classification

`PhotoSceneClassifier` SHALL expose
`insight(for image: UIImage) async -> SceneInsight?` which SHALL build a
`VNClassifyImageRequest`, run it through a `VNImageRequestHandler` over the
image's backing `CGImage`, and map the first `VNClassificationObservation` through
`SceneTagMapper`. It SHALL return nil when the image has no backing `CGImage`,
when the request reports an error, when results are missing or of the wrong type,
when no observation exists, or when the handler throws, and each continuation
SHALL resume exactly once. It SHALL NOT print, take locks, or require a main-actor
context.

#### Scenario: A photo with a clear scene yields an insight

- **WHEN** a decodable photo is classified on a device whose classifier returns at least one observation
- **THEN** the result is the mapper's insight for the top observation's identifier and confidence

#### Scenario: A photo without a backing image yields nil

- **WHEN** the image has no backing `CGImage`
- **THEN** the classifier returns nil without resuming more than once

### Requirement: Scene hint in the check-in sheet

The check-in sheet SHALL keep a scene hint state that is set from the classifier
after a photo is downscaled and SHALL clear it when classification returns nil. It
SHALL render that hint between the photo preview and the error line as a caption
in the secondary foreground style. Saving behaviour, disabled conditions, and
existing copy SHALL remain unchanged, and all new text SHALL be Chinese without
emoji.

#### Scenario: A classified photo shows the hint

- **WHEN** a chosen photo is downscaled and classified successfully
- **THEN** the sheet shows the Chinese scene hint under the preview

#### Scenario: An unclassifiable photo shows no hint

- **WHEN** classification returns nothing for the chosen photo
- **THEN** no hint line is rendered and the rest of the form is unaffected
