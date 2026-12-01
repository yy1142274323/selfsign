import SwiftUI

struct LoginView: View {
    @EnvironmentObject var store: AppStore
    @State private var email = ""
    @State private var password = ""
    @State private var code2fa = ""
    @State private var isLoading = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 10) {
                Image(systemName: "signature")
                    .font(.system(size: 52, weight: .light))
                    .foregroundColor(.accentColor)
                Text("SelfSign")
                    .font(.largeTitle.weight(.semibold))
                Text("输入 Apple ID，把 IPA 装到这台设备上")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            .padding(.bottom, 36)

            VStack(spacing: 12) {
                TextField("Apple ID 邮箱", text: $email)
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                    .padding(14)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(10)

                SecureTextField(placeholder: "密码", text: $password)

                if store.needsTwoFactor {
                    TextField("双重认证验证码", text: $code2fa)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .padding(14)
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(10)
                }
            }
            .padding(.horizontal, 24)

            Button(action: {
                Task { await signIn() }
            }) {
                HStack(spacing: 8) {
                    if isLoading {
                        ProgressView().progressViewStyle(.circular)
                    }
                    Text(isLoading ? "登录中…" : (store.needsTwoFactor ? "验证" : "登录"))
                        .font(.body.weight(.medium))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(canSubmit ? Color.accentColor : Color.gray.opacity(0.35))
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            .disabled(!canSubmit || isLoading)
            .padding(.horizontal, 24)
            .padding(.top, 20)

            if let err = store.lastError {
                Text(err)
                    .font(.footnote)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
            }

            Spacer()

            Text("凭据只保存在本机钥匙串\n服务：ani.oooai.org")
                .font(.caption2)
                .foregroundColor(Color.gray.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.bottom, 24)
        }
    }

    private var canSubmit: Bool {
        if store.needsTwoFactor { return code2fa.count >= 6 }
        return email.contains("@") && password.count >= 1
    }

    private func signIn() async {
        isLoading = true
        defer { isLoading = false }
        await store.signIn(email: email, password: password, twoFactorCode: code2fa)
    }
}

/// iOS 15 下 SecureField 没有 textContentType 的便捷写法，这里包一层
private struct SecureTextField: View {
    let placeholder: String
    @Binding var text: String

    var body: some View {
        SecureField(placeholder, text: $text)
            .textContentType(.password)
            .padding(14)
            .background(Color(.secondarySystemBackground))
            .cornerRadius(10)
    }
}
