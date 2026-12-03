import DayStrideCore
import SwiftUI
import UIKit

/// 打卡详情：大图 + 科目、备注、AI 观察摘要与时间。
struct PhotoDetailSheet: View {
    let entry: CheckInHistoryEntry

    @Environment(AppEnvironment.self) private var environment
    @Environment(\.dismiss) private var dismiss

    private static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
        formatter.dateFormat = "M月d日 HH:mm"
        return formatter
    }()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let name = entry.photoReference,
                       let data = environment.photoData(for: name),
                       let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else {
                        Text("这一条没有照片")
                            .foregroundStyle(.secondary)
                    }

                    Text(entry.subject)
                        .font(.headline)
                    Text(entry.text)
                    if let summary = entry.observationSummary {
                        Text(summary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text(Self.formatter.string(from: entry.checkedAt))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            .navigationTitle("打卡详情")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
