# Spec Delta

## Purpose

Defines how DayStride captures a check-in photo with the system camera: a UIKit
controller wrapper that reports device camera availability, and a check-in sheet
path that funnels camera images through the same downscaling, scene
classification, and save flow as gallery picks.

## ADDED Requirements

### Requirement: System camera wrapper

`CameraCaptureView` SHALL be a `UIViewControllerRepresentable` over
`UIImagePickerController` with `sourceType` set to `.camera`, taking an
`onCapture` closure receiving a `UIImage` and an `onCancel` closure, plus a static
`isAvailable` property reporting whether the camera source type is available. It
SHALL set itself as the picker delegate through a coordinator that, on a
successful pick, hands the original image to `onCapture` and then invokes
`onCancel`, and that invokes `onCancel` on cancellation. The wrapper SHALL NOT use
the dismiss environment value and SHALL NOT print or log.

#### Scenario: A captured photo is handed back then the picker closes

- **WHEN** the user takes a photo in the system camera
- **THEN** the wrapper passes the original image to the capture closure and then signals cancellation so the presenter can close the sheet

#### Scenario: Cancelling the picker signals dismissal

- **WHEN** the user cancels the system camera
- **THEN** the cancel closure is invoked and no image is produced

#### Scenario: Camera availability is reported

- **WHEN** the camera source is unavailable, as on the simulator
- **THEN** `isAvailable` is false

### Requirement: Camera entry in the check-in sheet

The check-in sheet SHALL keep a sheet-presented camera state, SHALL render a
`拍照` button after the gallery picker when a camera is available, and SHALL render
`当前设备没有可用相机` as a caption in the secondary style when it is not. On capture
it SHALL convert the image to JPEG at full quality, downscale it with the existing
image payload helper, and hand the result to a shared photo-application step that
also serves gallery picks; when conversion or downscaling fails it SHALL show
`照片处理失败，请重拍一张`. The shared step SHALL set the photo data, clear the
photo error, and set or clear the scene hint through the classifier. Saving
behaviour, the save button's disabled condition, existing copy, and the gallery
change handler SHALL remain unchanged.

#### Scenario: A photographed image follows the gallery path

- **WHEN** a captured image is converted, downscaled, and applied
- **THEN** the photo data is set, any previous error is cleared, and the scene hint matches the classifier result

#### Scenario: A failed capture conversion reports a retry hint

- **WHEN** the captured image cannot be converted to JPEG or downscaled
- **THEN** the sheet shows `照片处理失败，请重拍一张` and keeps any previous photo untouched

#### Scenario: A device without a camera explains itself

- **WHEN** the sheet is shown on a device where the camera is unavailable
- **THEN** no capture button is rendered and the explanatory caption is shown instead
