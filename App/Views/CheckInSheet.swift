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
            }

            Section {
                PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                    Text(photoData == nil ? "选择打卡照片" : "重新选择照片")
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

                if let photoError {
                    Text(photoError)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button("保存打卡") {
                    save()
                }
                .disabled(isLoadingPhoto || (photoData == nil && pickerItem != nil))
            }
        }
        .onChange(of: pickerItem) { _, newValue in
            Task { await loadPhoto(newValue) }
        }
    }

    private func save() {
        environment.checkIn(
            unitId: unit.id,
            text: note.isEmpty ? "完成" : note,
            photoData: photoData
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
        photoData = jpeg
        photoError = nil

        if let image = UIImage(data: jpeg),
           let insight = await PhotoSceneClassifier.insight(for: image) {
            sceneText = insight.headline
        } else {
            sceneText = nil
        }
    }
}
