//
//  GasMonitorApp.swift
//  GasMonitorApp
//
//  Điểm khởi đầu của app: thiết lập SwiftData, tự động kết nối lại nếu đã
//  lưu Token trước đó, điều hướng giữa các tab.
//

import SwiftUI
import SwiftData

@main
struct GasMonitorApp: App {
    @StateObject private var store = DataStore()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([SensorReading.self, EventLogEntry.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        return try! ModelContainer(for: schema, configurations: [config])
    }()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
                .onAppear {
                    store.attach(context: sharedModelContainer.mainContext)
                    autoReconnectIfPossible()
                }
        }
        .modelContainer(sharedModelContainer)
    }

    private func autoReconnectIfPossible() {
        guard let token = UserDefaults.standard.string(forKey: "blynk_token"), !token.isEmpty else { return }
        let region = BlynkRegion(rawValue: UserDefaults.standard.string(forKey: "blynk_region") ?? "sgp1") ?? .sgp1
        store.connect(token: token, region: region)
    }
}

struct RootView: View {
    @EnvironmentObject var store: DataStore

    var body: some View {
        if store.isConfigured {
            TabView {
                DashboardView()
                    .tabItem { Label("Trạng thái", systemImage: "gauge.with.dots.needle.67percent") }

                HistoryView()
                    .tabItem { Label("Lịch sử", systemImage: "chart.xyaxis.line") }

                SettingsInsideAppView()
                    .tabItem { Label("Cài đặt", systemImage: "gearshape") }
            }
            .tint(Theme.safe)
        } else {
            SettingsView()
        }
    }
}

/// Bản rút gọn của màn hình cài đặt, dùng khi đã kết nối rồi nhưng muốn đổi/ngắt kết nối
struct SettingsInsideAppView: View {
    @EnvironmentObject var store: DataStore

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 16) {
                Text("Cài đặt").font(.title2.bold()).foregroundStyle(Theme.textPrimary)

                PanelCard {
                    Text("THIẾT BỊ ĐANG KẾT NỐI").font(.caption2.monospaced()).foregroundStyle(Theme.dimmer)
                    Text(store.token.isEmpty ? "—" : String(store.token.prefix(8)) + "••••••")
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(Theme.textPrimary)
                    Text("Vùng: \(store.region.displayName)")
                        .font(.caption).foregroundStyle(Theme.dim)
                }

                Button {
                    UserDefaults.standard.removeObject(forKey: "blynk_token")
                    store.disconnect()
                } label: {
                    Text("Ngắt kết nối / đổi thiết bị")
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(Theme.danger.opacity(0.15))
                        .foregroundStyle(Theme.danger)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.danger.opacity(0.4)))
                }

                Spacer()
            }
            .padding(20)
        }
    }
}
