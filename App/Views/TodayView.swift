import DayStrideCore
import SwiftUI
import UIKit

/// 今日：日期、完成进度与计划列表。
struct TodayView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.displayScale) private var displayScale

    @State private var sheetUnit: HabitUnit?
    @State private var showARRing = false
    @State private var showPlanEditor = false

    private var weekPlanned: Int {
        environment.weekStats.reduce(0) { $0 + $1.plannedUnitCount }
    }

    private var weekCompleted: Int {
        environment.weekStats.reduce(0) { $0 + $1.checkedInUnitCount }
    }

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

            Section("今日活动") {
                if let summary = environment.motionSummary {
                    Text(summary.headline)
                    Text(summary.activity.map { "设备判断：\($0.label)" } ?? "设备暂时判断不出活动类型")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("这个设备暂时读不到步数")
                        .foregroundStyle(.secondary)
                }
            }

            Section("本周进度（AR）") {
                Button("用 AR 查看本周计划环") {
                    showARRing = true
                }
                .accessibilityIdentifier("today-open-ar")
                .disabled(weekPlanned == 0)
                Text(weekPlanned == 0 ? "本周还没有计划，先生成默认计划" : "扫描桌面即可放置圆环")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                if environment.todayItems.isEmpty {
                    Text("今天还没有计划")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(environment.todayItems, id: \.unit.id) { item in
                        row(for: item)
                    }
                }
            } header: {
                HStack {
                    Text("今日计划")
                    Spacer()
                    Button("编辑") {
                        showPlanEditor = true
                    }
                    .accessibilityIdentifier("today-edit-plan")
                    .font(.caption)
                }
            }
        }
        .navigationTitle("今日")
        .daystrideMinimizingNavigationBar()
        .onAppear {
            environment.refresh()
        }
        .toolbar {
            if #available(iOS 27.0, *) {
                ToolbarOverflowMenu {
                    Button("生成本周默认计划") {
                        environment.bootstrapDefaultPlan()
                    }
                }
            }
        }
        .sheet(item: $sheetUnit) { unit in
            CheckInSheet(unit: unit)
        }
        .task {
            await environment.loadMotion()
        }
        .sheet(isPresented: $showARRing) {
            WeeklyRingARView(planned: weekPlanned, completed: weekCompleted)
        }
        .sheet(isPresented: $showPlanEditor) {
            PlanEditorSheet()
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
                if let name = item.photoFilename,
                   let uiImage = environment.photoThumbnail(for: name, pointSize: 44, scale: displayScale) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 44, height: 44)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                Text("已完成")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Button("打卡") {
                    sheetUnit = item.unit
                }
                .accessibilityIdentifier("today-checkin")
                .buttonStyle(.borderedProminent)
            }
        }
    }
}
