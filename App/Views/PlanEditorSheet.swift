import DayStrideCore
import SwiftUI

/// 今日计划编辑器：列出今日单元可删除，并可新增一条。
struct PlanEditorSheet: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.dismiss) private var dismiss

    @State private var subject = ""
    @State private var timeSlot = ""
    @State private var intensity = PlanEditing.defaultIntensity

    var body: some View {
        NavigationStack {
            Form {
                Section("今日已有") {
                    if environment.todayItems.isEmpty {
                        Text("今天还没有计划")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(environment.todayItems, id: \.unit.id) { item in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.unit.subject)
                                    Text("\(item.unit.timeSlot) · 强度 \(item.unit.intensity)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("删除") {
                                    environment.removeTodayUnit(id: item.unit.id)
                                }
                                .buttonStyle(.borderless)
                                .foregroundStyle(.red)
                            }
                        }
                    }
                }

                Section("新增一条") {
                    TextField("科目，例如 编译原理", text: $subject)
                        .accessibilityIdentifier("plan-subject")
                    TextField("时段，留空为今天", text: $timeSlot)
                        .accessibilityIdentifier("plan-timeslot")
                    Stepper("强度 \(intensity) 分钟", value: $intensity, in: 10...180, step: 10)
                    Button("加入今日计划") {
                        environment.addTodayUnit(
                            subject: subject,
                            timeSlot: timeSlot,
                            intensity: intensity
                        )
                        subject = ""
                        timeSlot = ""
                    }
                    .accessibilityIdentifier("plan-add")
                    .disabled(PlanEditing.sanitizedSubject(subject) == nil)
                }
            }
            .navigationTitle("编辑今日计划")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
