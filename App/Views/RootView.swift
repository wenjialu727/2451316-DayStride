import SwiftUI

/// 四个页面的容器。
struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack {
                TodayView()
            }
            .tabItem {
                Label("今日", systemImage: "calendar")
            }

            NavigationStack {
                ReviewView()
            }
            .tabItem {
                Label("复盘", systemImage: "chart.bar")
            }

            NavigationStack {
                HistoryView()
            }
            .tabItem {
                Label("记录", systemImage: "clock.arrow.circlepath")
            }

            NavigationStack {
                CompanionView()
            }
            .tabItem {
                Label("陪伴", systemImage: "bubble.left")
            }

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label("设置", systemImage: "gearshape")
            }
        }
    }
}
