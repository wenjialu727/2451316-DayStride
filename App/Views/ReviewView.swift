import DayStrideCore
import SwiftUI

/// 复盘：本周完成情况、复盘建议与今日强度调整入口。
struct ReviewView: View {
    @Environment(AppEnvironment.self) private var environment

    private var suggestions: [ReviewSuggestion] {
        environment.weeklyReview?.suggestions ?? []
    }

    var body: some View {
        List {
            Section("本周") {
                Text(environment.weeklyReview?.headline ?? "本周还没有可复盘的计划")
                Text("已连续打卡 \(environment.streakDays) 天")
                    .foregroundStyle(.secondary)
                Text("打卡照片可在今日页查看缩略图")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("建议") {
                if suggestions.isEmpty {
                    Text("暂无建议，先按当前计划执行")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(suggestions.indices, id: \.self) { index in
                        suggestionRow(for: suggestions[index])
                    }
                }
            }

            Section {
                Button("按建议调整今日强度") {
                    environment.applySuggestedIntensityToToday()
                }
                .buttonStyle(.borderedProminent)
                Text("只调整强度，不改科目与时段。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("复盘")
        .onAppear {
            environment.refresh()
            environment.refreshReview()
        }
    }

    @ViewBuilder
    private func suggestionRow(for suggestion: ReviewSuggestion) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(kindLabel(for: suggestion.kind)) · \(suggestion.subject ?? "整体")")
            Text(suggestion.reason)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func kindLabel(for kind: SuggestionKind) -> String {
        switch kind {
        case .reduceIntensity:
            return "下调强度"
        case .keepSteady:
            return "维持强度"
        case .increaseIntensity:
            return "提升强度"
        case .rerouteTimeSlot:
            return "调整时段"
        case .maintainStreak:
            return "保持连续"
        }
    }
}
