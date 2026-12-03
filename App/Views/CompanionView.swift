import DayStrideCore
import SwiftUI
import UIKit

/// 陪伴：输入消息并显示模板兜底回复。
struct CompanionView: View {
    @Environment(AppEnvironment.self) private var environment

    @State private var draft: String = ""
    @State private var messages: [Message] = []
    @State private var isSending = false

    private struct Message: Identifiable {
        let id = UUID()
        let text: String
        let isUser: Bool
        /// 非用户消息的来源说明；用户消息为 nil。
        let layerLabel: String?
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    if messages.isEmpty {
                        Text(environment.cloudKeyPresent ? "直接问我今天怎么安排。" : "未配置密钥，先用本地模板陪你聊。")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    ForEach(messages) { message in
                        bubble(for: message)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button("复制") {
                                    UIPasteboard.general.string = message.text
                                }
                            }
                    }
                }
                .padding()
            }
            .daystrideSwipeActionsContainer()

            HStack(spacing: 8) {
                TextField("说点什么", text: $draft)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("companion-input")
                Button("发送") {
                    send()
                }
                .accessibilityIdentifier("companion-send")
                .disabled(
                    isSending || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                )
            }
            .padding()
        }
        .navigationTitle("陪伴")
        .onAppear {
            environment.refresh()
        }
    }

    @ViewBuilder
    private func bubble(for message: Message) -> some View {
        VStack(alignment: message.isUser ? .trailing : .leading, spacing: 2) {
            Text(message.text)
                .padding(10)
                .background(
                    message.isUser
                        ? Color.accentColor.opacity(0.15)
                        : Color.secondary.opacity(0.12)
                )
                .clipShape(RoundedRectangle(cornerRadius: 10))
            if let layerLabel = message.layerLabel {
                Text(layerLabel)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: message.isUser ? .trailing : .leading)
    }

    private func send() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending else { return }

        messages.append(Message(text: text, isUser: true, layerLabel: nil))
        draft = ""
        isSending = true

        let context = makeContext()
        let engine = environment.companion
        Task { @MainActor in
            let reply = await engine.reply(to: context, userMessage: text)
            let label = reply.layer == .cloud ? "云端回复" : "本地模板回复"
            messages.append(Message(text: reply.text, isUser: false, layerLabel: label))
            isSending = false
        }
    }

    private func makeContext() -> CompanionContext {
        let total = environment.todayTotal
        let checkedIn = environment.todayCheckedIn
        let rate: Double? = total == 0 ? nil : Double(checkedIn) / Double(total)

        var seen: Set<String> = []
        var subjects: [String] = []
        for item in environment.todayItems where !seen.contains(item.unit.subject) {
            seen.insert(item.unit.subject)
            subjects.append(item.unit.subject)
            if subjects.count == 5 { break }
        }

        return CompanionContext(
            todayCompletionRate: rate,
            streakDays: 0,
            plannedUnitCount: total,
            checkedInUnitCount: checkedIn,
            recentSubjects: subjects
        )
    }
}
