import SwiftUI

/// 自定义行的轻扫容器：iOS 27 起可用，低版本保持原样。
private struct SwipeActionsContainerModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 27.0, *) {
            content.swipeActionsContainer()
        } else {
            content
        }
    }
}

/// 导航栏随下滑收起：iOS 27 起可用，低版本保持原样。
///
/// 修饰符名以 SDK 导出为准：WWDC26 视频里写作 `toolbarMinimizeBehavior`，
/// SDK 实际导出为 `toolbarMinimizationBehavior`。
private struct ToolbarMinimizeModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 27.0, *) {
            content.toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)
        } else {
            content
        }
    }
}

extension View {
    /// 让容器内的行支持 `swipeActions`，并保证全局同时只展开一行。
    func daystrideSwipeActionsContainer() -> some View {
        modifier(SwipeActionsContainerModifier())
    }

    /// 向下滚动时自动收起导航栏。
    func daystrideMinimizingNavigationBar() -> some View {
        modifier(ToolbarMinimizeModifier())
    }
}
