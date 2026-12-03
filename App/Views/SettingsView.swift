import SwiftUI

/// 设置：版本、存储说明、计划、云端陪伴与降级提示。
struct SettingsView: View {
    @Environment(AppEnvironment.self) private var environment

    @State private var keyDraft = ""

    private var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        List {
            Section("版本") {
                Text(versionText)
            }

            Section("存储") {
                Text("打卡、计划与照片保存在本应用的应用支持目录中。")
                    .foregroundStyle(.secondary)
            }

            Section("计划") {
                Text("生成本周默认计划后，可在今日页逐项打卡。")
                    .foregroundStyle(.secondary)
                Button("生成本周默认计划") {
                    environment.bootstrapDefaultPlan()
                }
                .buttonStyle(.borderedProminent)
            }

            Section("云端陪伴") {
                Text("密钥只保存在本机钥匙串，不写入仓库与构建产物。")
                    .foregroundStyle(.secondary)
                SecureField("DeepSeek 密钥", text: $keyDraft)
                Button("保存并启用") {
                    environment.saveCloudKey(keyDraft)
                    keyDraft = ""
                }
                if environment.cloudKeyPresent {
                    Text("云端陪伴已启用")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("关闭云端陪伴", role: .destructive) {
                        environment.clearCloudKey()
                    }
                } else {
                    Text("当前使用本地模板回复")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if let notice = environment.startupNotice {
                Section("提示") {
                    Text(notice)
                        .foregroundStyle(.orange)
                }
            }
        }
        .navigationTitle("设置")
    }
}
