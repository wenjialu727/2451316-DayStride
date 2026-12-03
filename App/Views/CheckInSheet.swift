import DayStrideCore
import PhotosUI
import SwiftUI
import UIKit

/// 打卡表单：一句话说明 + 相册照片（可选），保存后写入打卡记录。
struct CheckInSheet: View {
    let unit: HabitUnit

    @Environment(AppEnvironment.self) private var environment
    @Environment(\.dismiss) private var dismiss

    @State private var note: String = ""
    @State private var pickerItem: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var isLoadingPhoto = false
    @State private var photoError: String?
    @State private var sceneText: String?
    @State private var sceneTag: String?
    @State private var ocrText: String?
    @State private var showCamera = false

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(unit.subject)
                        .font(.headline)
                    Text("\(unit.timeSlot) · 强度 \(unit.intensity)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                TextField("写一句今天的感受（可选）", text: $note, axis: .vertical)
                    .lineLimit(2...4)
                    .accessibilityIdentifier("checkin-note")
            }

            Section {
                PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                    Text(photoData == nil ? "选择打卡照片" : "重新选择照片")
                }

                if CameraCaptureView.isAvailable {
                    Button("拍照") {
                        showCamera = true
                    }
                } else {
                    Text("当前设备没有可用相机")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let photoData, let uiImage = UIImage(data: photoData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 160)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                if let sceneText {
                    Text(sceneText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let ocrText {
                    Text("照片文字：\(ocrText)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let photoError {
                    Text(photoError)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button("保存打卡") {
                    save()
                }
                .accessibilityIdentifier("checkin-save")
                .disabled(isLoadingPhoto || (photoData == nil && pickerItem != nil))
            }
        }
        .onChange(of: pickerItem) { _, newValue in
            Task { await loadPhoto(newValue) }
        }
        .sheet(isPresented: $showCamera) {
            CameraCaptureView(
                onCapture: { image in
                    showCamera = false
                    Task { await storeCaptured(image) }
                },
                onCancel: { showCamera = false }
            )
        }
    }

    private func save() {
        environment.checkIn(
            unitId: unit.id,
            text: note.isEmpty ? "完成" : note,
            photoData: photoData,
            sceneTag: sceneTag,
            ocrExcerpt: ocrText
        )
        dismiss()
    }

    private func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        isLoadingPhoto = true
        defer { isLoadingPhoto = false }

        guard let raw = try? await item.loadTransferable(type: Data.self) else {
            photoError = "照片读取失败，请重试"
            return
        }
        guard let jpeg = ImagePayload.downscaledJPEG(from: raw) else {
            photoError = "照片处理失败，请换一张"
            return
        }
        await applyPhoto(from: jpeg)
    }

    /// 相机拍到的图先转 JPEG，再走与相册相同的降采样与场景识别。
    private func storeCaptured(_ image: UIImage) async {
        guard let raw = image.jpegData(compressionQuality: 1.0),
              let jpeg = ImagePayload.downscaledJPEG(from: raw) else {
            photoError = "照片处理失败，请重拍一张"
            return
        }
        await applyPhoto(from: jpeg)
    }

    /// 落定照片并识别场景：相册与相机两条来源共用。
    private func applyPhoto(from jpeg: Data) async {
        photoData = jpeg
        photoError = nil

        if let image = UIImage(data: jpeg),
           let insight = await PhotoSceneClassifier.insight(for: image) {
            sceneTag = insight.tag
            sceneText = insight.headline
        } else {
            sceneTag = nil
            sceneText = nil
        }

        if let lines = try? await VisionTextRecognizer().recognizeLines(in: jpeg) {
            ocrText = TextExcerptBuilder.excerpt(from: lines)
        } else {
            ocrText = nil
        }
    }
}
