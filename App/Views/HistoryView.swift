import DayStrideCore
import SwiftUI
import UIKit

/// 记录：按天倒序列出历史打卡。
struct HistoryView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.displayScale) private var displayScale

    @State private var days: [CheckInHistoryDay] = []
    @State private var selectedEntry: CheckInHistoryEntry?

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    var body: some View {
        List {
            if days.isEmpty {
                Text("还没有打卡记录")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(days) { day in
                    Section(Self.dayFormatter.string(from: day.id)) {
                        ForEach(day.entries) { entry in
                            row(for: entry)
                        }
                    }
                }
            }
        }
        .navigationTitle("记录")
        .daystrideMinimizingNavigationBar()
        .task {
            days = environment.historyDays()
        }
        .sheet(item: $selectedEntry) { entry in
            PhotoDetailSheet(entry: entry)
        }
    }

    @ViewBuilder
    private func row(for entry: CheckInHistoryEntry) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.subject)
                Text(entry.text)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let summary = entry.observationSummary {
                    Text(summary)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
            Spacer()
            if let name = entry.photoReference,
               let uiImage = environment.photoThumbnail(for: name, pointSize: 44, scale: displayScale) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            Text(Self.timeFormatter.string(from: entry.checkedAt))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            selectedEntry = entry
        }
    }
}
