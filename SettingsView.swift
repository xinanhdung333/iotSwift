//
//  SettingsView.swift
//  GasMonitorApp
//
//  Màn hình nhập Auth Token + chọn vùng máy chủ để kết nối Blynk.
//  Token lưu trong Keychain đơn giản qua UserDefaults (đủ an toàn cho app cá nhân,
//  không public cho ai khác dùng).
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: DataStore
    @State private var tokenInput: String = UserDefaults.standard.string(forKey: "blynk_token") ?? ""
    @State private var regionInput: BlynkRegion = BlynkRegion(rawValue: UserDefaults.standard.string(forKey: "blynk_region") ?? "sgp1") ?? .sgp1
    @State private var errorText: String? = nil
    @State private var isChecking = false

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Trạm giám sát khí gas")
                            .font(.title2.bold())
                            .foregroundStyle(Theme.textPrimary)
                        Text("Nhập Auth Token của thiết bị Blynk để kết nối. Thông tin chỉ lưu trên máy của bạn.")
                            .font(.footnote)
                            .foregroundStyle(Theme.dim)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("AUTH TOKEN")
                            .font(.caption.monospaced())
                            .foregroundStyle(Theme.dimmer)
                        TextField("nJCgzAcOksUIy0XUARgUYqVULxQ96TR8", text: $tokenInput)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.system(.body, design: .monospaced))
                            .padding(12)
                            .background(Theme.bg)
                            .foregroundStyle(Theme.textPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("VÙNG MÁY CHỦ")
                            .font(.caption.monospaced())
                            .foregroundStyle(Theme.dimmer)
                        Picker("Vùng máy chủ", selection: $regionInput) {
                            ForEach(BlynkRegion.allCases) { r in
                                Text(r.displayName).tag(r)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(Theme.textPrimary)
                        .padding(12)
                        .background(Theme.bg)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.line))
                    }

                    Button {
                        Task { await connect() }
                    } label: {
                        HStack {
                            if isChecking { ProgressView().tint(.black) }
                            Text(isChecking ? "Đang kiểm tra kết nối…" : "Kết nối")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(14)
                        .background(Theme.safe)
                        .foregroundStyle(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .disabled(tokenInput.isEmpty || isChecking)

                    if let errorText {
                        Text(errorText)
                            .font(.footnote)
                            .foregroundStyle(Theme.danger)
                            .padding(12)
                            .background(Theme.danger.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }

                    Text("Vùng máy chủ hiện ở góc dưới bên phải trang blynk.cloud (ví dụ Region: SGP1). Chọn sai vùng sẽ không kết nối được.")
                        .font(.caption)
                        .foregroundStyle(Theme.dimmer)
                }
                .padding(20)
            }
        }
    }

    private func connect() async {
        errorText = nil
        isChecking = true
        let api = BlynkAPI(token: tokenInput, region: regionInput)
        do {
            _ = try await api.isHardwareConnected()
            UserDefaults.standard.set(tokenInput, forKey: "blynk_token")
            UserDefaults.standard.set(regionInput.rawValue, forKey: "blynk_region")
            store.connect(token: tokenInput, region: regionInput)
        } catch {
            errorText = "Không kết nối được: \(error.localizedDescription)"
        }
        isChecking = false
    }
}
