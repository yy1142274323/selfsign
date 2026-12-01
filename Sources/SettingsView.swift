import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("账号") {
                    if let acc = store.account {
                        LabeledContent("Apple ID", value: acc.email)
                        LabeledContent("团队", value: acc.teamName.isEmpty ? acc.teamID : acc.teamName)
                    } else {
                        Text("未登录").foregroundStyle(.secondary)
                    }
                }

                Section("服务") {
                    LabeledContent("anisette", value: store.anisetteURL)
                    Text("已内置，无需手动配置")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("续签") {
                    LabeledContent("自动续签", value: "到期前 24 小时")
                    Text("需要保持后台刷新权限，系统会在合适时机唤醒")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button("退出登录", role: .destructive) {
                        store.signOut()
                        dismiss()
                    }
                }

                Section("关于") {
                    LabeledContent("版本", value: "0.1.0")
                    LabeledContent("构建", value: "dev")
                }
            }
            .navigationTitle("设置")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
