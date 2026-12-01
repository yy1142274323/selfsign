import SwiftUI
import UniformTypeIdentifiers

struct AppListView: View {
    @EnvironmentObject var store: AppStore
    @State private var showImporter = false
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            Group {
                if store.apps.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("已签名")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showImporter = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [UTType(filenameExtension: "ipa") ?? .data],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result)
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "shippingbox")
                .font(.system(size: 46, weight: .light))
                .foregroundStyle(.tertiary)
            Text("还没有应用")
                .font(.headline)
            Text("点右上角 + 选一个 IPA 文件")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var list: some View {
        List {
            ForEach(store.apps) { app in
                AppRow(app: app)
            }
            .onDelete { indexSet in
                for i in indexSet { store.remove(store.apps[i]) }
            }
        }
        .listStyle(.plain)
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            Task { await store.importIPA(from: url) }
        case .failure(let error):
            store.lastError = error.localizedDescription
        }
    }
}

struct AppRow: View {
    let app: SignedApp

    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.accentColor.opacity(0.18))
                .frame(width: 46, height: 46)
                .overlay(
                    Text(String(app.name.prefix(1)))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.tint)
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(app.name)
                    .font(.body.weight(.medium))
                Text("\(app.bundleIdentifier) · v\(app.version)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Text(app.statusText)
                .font(.caption.weight(.medium))
                .foregroundStyle(app.isExpiringSoon ? .orange : .green)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(
                    (app.isExpiringSoon ? Color.orange : Color.green)
                        .opacity(0.14)
                )
                .clipShape(Capsule())
        }
        .padding(.vertical, 4)
    }
}
