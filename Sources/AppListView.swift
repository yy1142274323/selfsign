import SwiftUI
import UniformTypeIdentifiers

struct AppListView: View {
    @EnvironmentObject var store: AppStore
    @State private var showImporter = false
    @State private var showSettings = false

    var body: some View {
        NavigationView {
            Group {
                if store.apps.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationBarTitle("已签名", displayMode: .inline)
            .navigationBarItems(
                leading: Button(action: { showSettings = true }) {
                    Image(systemName: "gearshape")
                },
                trailing: Button(action: { showImporter = true }) {
                    Image(systemName: "plus")
                }
            )
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [UTType(filenameExtension: "ipa") ?? .data],
                allowsMultipleSelection: false,
                onCompletion: handleImport
            )
            .sheet(isPresented: $showSettings) {
                SettingsView().environmentObject(store)
            }
        }
        .navigationViewStyle(.stack)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "shippingbox")
                .font(.system(size: 46, weight: .light))
                .foregroundColor(.gray.opacity(0.5))
            Text("还没有应用")
                .font(.headline)
            Text("点右上角 + 选一个 IPA 文件")
                .font(.footnote)
                .foregroundColor(.secondary)
        }
    }

    private var list: some View {
        List {
            ForEach(store.apps) { app in
                AppRow(app: app)
            }
            .onDelete(perform: delete)
        }
        .listStyle(.plain)
    }

    private func delete(at offsets: IndexSet) {
        for i in offsets {
            store.remove(store.apps[i])
        }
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
                        .foregroundColor(.accentColor)
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(app.name)
                    .font(.body.weight(.medium))
                Text("\(app.bundleIdentifier) · v\(app.version)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Text(app.statusText)
                .font(.caption.weight(.medium))
                .foregroundColor(app.isExpiringSoon ? .orange : .green)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(
                    (app.isExpiringSoon ? Color.orange : Color.green).opacity(0.14)
                )
                .clipShape(Capsule())
        }
        .padding(.vertical, 4)
    }
}
