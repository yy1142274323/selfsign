import SwiftUI

/// iOS 15 兼容的「左标题 右值」行
private struct InfoRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundColor(.secondary)
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("账号")) {
                    if let acc = store.account {
                        InfoRow(title: "Apple ID", value: acc.email)
                        InfoRow(title: "团队", value: acc.teamName.isEmpty ? acc.teamID : acc.teamName)
                    } else {
                        Text("未登录").foregroundColor(.secondary)
                    }
                }

                Section(header: Text("服务")) {
                    InfoRow(title: "anisette", value: store.anisetteURL)
                    Text("已内置，无需手动配置")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section(header: Text("续签")) {
                    InfoRow(title: "自动续签", value: "到期前 24 小时")
                    Text("需要保持后台刷新权限，系统会在合适时机唤醒")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section {
                    Button(action: {
                        store.signOut()
                        dismiss()
                    }) {
                        Text("退出登录").foregroundColor(.red)
                    }
                }

                Section(header: Text("关于")) {
                    InfoRow(title: "版本", value: "0.1.0")
                    InfoRow(title: "构建", value: "dev")
                }
            }
            .navigationBarTitle("设置", displayMode: .inline)
            .navigationBarItems(trailing: Button("完成") { dismiss() })
        }
        .navigationViewStyle(.stack)
    }
}
