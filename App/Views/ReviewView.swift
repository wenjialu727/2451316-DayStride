import SwiftUI

/// 复盘：本批只展示今日进度与占位说明。
struct ReviewView: View {
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        List {
            Section("今日进度") {
                Text("已完成 \(environment.todayCheckedIn)/\(environment.todayTotal)")
            }

            Section {
                Text("周复盘将在复盘页接入后展示")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("复盘")
        .onAppear {
            environment.refresh()
        }
    }
}
