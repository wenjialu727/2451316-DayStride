import DayStrideCore
import SwiftUI

/// 今日：日期、完成进度与计划列表。
struct TodayView: View {
    @Environment(AppEnvironment.self) private var environment

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter
    }()

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(Self.dateFormatter.string(from: Date()))
                        .font(.headline)
                    Text("已完成 \(environment.todayCheckedIn)/\(environment.todayTotal)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Section("今日计划") {
                if environment.todayItems.isEmpty {
                    Text("今天还没有计划")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(environment.todayItems, id: \.unit.id) { item in
                        row(for: item)
                    }
                }
            }
        }
        .navigationTitle("今日")
        .onAppear {
            environment.refresh()
        }
    }

    @ViewBuilder
    private func row(for item: TodayOverviewItem) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.unit.subject)
                Text("\(item.unit.timeSlot) · 强度 \(item.unit.intensity)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if item.isCheckedIn {
                Text("已完成")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Button("打卡") {
                    environment.checkIn(unitId: item.unit.id)
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
}
