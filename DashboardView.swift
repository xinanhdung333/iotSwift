//
//  DashboardView.swift
//  GasMonitorApp
//
//  Màn hình chính: đồng hồ khí gas thời gian thực + các thẻ điều khiển.
//

import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var store: DataStore
    @State private var thresholdInput: String = ""

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 14) {

                    let snap = store.current
                    let isWarn = (snap?.gas ?? 0) > (snap?.threshold ?? 9999)

                    HazardTape(alarm: isWarn)
                        .padding(.top, 4)

                    header

                    heroCard(snap: snap, isWarn: isWarn)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        modeCard(snap: snap)
                        relayCard(snap: snap)
                        windowCard(snap: snap)
                        thresholdCard(snap: snap)
                    }

                    statsRow

                }
                .padding(16)
            }
        }
        .onAppear {
            if let snap = store.current { thresholdInput = String(snap.threshold) }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Trạm giám sát khí gas")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(store.lastUpdated.map { "Cập nhật: \($0.formatted(date: .omitted, time: .standard))" } ?? "Chưa có dữ liệu")
                    .font(.caption.monospaced())
                    .foregroundStyle(Theme.dimmer)
            }
            Spacer()
            HStack(spacing: 6) {
                Circle()
                    .fill(store.isOnline ? Theme.safe : Theme.danger)
                    .frame(width: 8, height: 8)
                Text(store.isOnline ? "Online" : "Offline")
                    .font(.caption.monospaced())
                    .foregroundStyle(Theme.dim)
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(Theme.panel)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Theme.line))
        }
    }

    // MARK: - Hero (gauge)

    private func heroCard(snap: BlynkSnapshot?, isWarn: Bool) -> some View {
        PanelCard {
            HStack(spacing: 20) {
                ZStack {
                    Circle()
                        .stroke(Theme.line, lineWidth: 12)
                        .frame(width: 110, height: 110)
                    Circle()
                        .trim(from: 0, to: min(1, Double(snap?.gas ?? 0) / 4095.0))
                        .stroke(Theme.gasColor(snap?.gas ?? 0, threshold: snap?.threshold ?? 4000),
                                style: StrokeStyle(lineWidth: 12, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 110, height: 110)
                        .animation(.easeOut(duration: 0.4), value: snap?.gas)
                    VStack(spacing: 0) {
                        Text("\(snap?.gas ?? 0)")
                            .font(.system(size: 26, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Theme.textPrimary)
                        Text("/ 4095")
                            .font(.caption2.monospaced())
                            .foregroundStyle(Theme.dimmer)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(isWarn ? "CẢNH BÁO KHÍ GAS" : "Hệ thống bình thường")
                        .font(.subheadline.bold())
                        .foregroundStyle(isWarn ? Theme.danger : Theme.textPrimary)
                    if let snap {
                        Text("Ngưỡng hiện tại: \(snap.threshold) · Chế độ: \(snap.mode == 1 ? "Auto" : "Manual")")
                            .font(.caption)
                            .foregroundStyle(Theme.dim)
                    } else {
                        Text("Đang chờ dữ liệu đầu tiên…")
                            .font(.caption)
                            .foregroundStyle(Theme.dim)
                    }
                }
                Spacer()
            }
        }
    }

    // MARK: - Cards điều khiển

    private func modeCard(snap: BlynkSnapshot?) -> some View {
        PanelCard {
            Text("CHẾ ĐỘ").font(.caption2.monospaced()).foregroundStyle(Theme.dimmer)
            Text(snap?.mode == 1 ? "Tự động" : "Thủ công")
                .font(.title3.bold()).foregroundStyle(Theme.textPrimary)
            HStack(spacing: 8) {
                chip("Auto", active: snap?.mode == 1) { store.sendControl(pin: "V4", value: 1) }
                chip("Manual", active: snap?.mode == 0) { store.sendControl(pin: "V4", value: 0) }
            }
        }
    }

    private func relayCard(snap: BlynkSnapshot?) -> some View {
        let locked = snap?.mode == 1
        return PanelCard {
            Text("RELAY").font(.caption2.monospaced()).foregroundStyle(Theme.dimmer)
            Text(relayText(snap?.relay ?? -1))
                .font(.title3.bold()).foregroundStyle(Theme.textPrimary)
            HStack(spacing: 6) {
                ForEach(0..<4) { n in
                    chip("\(n)", active: snap?.relay == n, warn: n > 0, disabled: locked) {
                        store.sendControl(pin: "V1", value: n)
                    }
                }
            }
            if locked {
                Text("Khoá vì đang ở chế độ Auto").font(.caption2).foregroundStyle(Theme.dimmer)
            }
        }
    }

    private func windowCard(snap: BlynkSnapshot?) -> some View {
        let locked = snap?.mode == 1
        return PanelCard {
            Text("CỬA SỔ").font(.caption2.monospaced()).foregroundStyle(Theme.dimmer)
            Text(snap?.window == 1 ? "Đang mở" : "Đang đóng")
                .font(.title3.bold()).foregroundStyle(Theme.textPrimary)
            HStack(spacing: 8) {
                chip("Đóng", active: snap?.window == 0, disabled: locked) { store.sendControl(pin: "V2", value: 0) }
                chip("Mở", active: snap?.window == 1, warn: true, disabled: locked) { store.sendControl(pin: "V2", value: 1) }
            }
        }
    }

    private func thresholdCard(snap: BlynkSnapshot?) -> some View {
        PanelCard {
            Text("NGƯỠNG CẢNH BÁO").font(.caption2.monospaced()).foregroundStyle(Theme.dimmer)
            Text("\(snap?.threshold ?? 0)")
                .font(.title3.bold()).foregroundStyle(Theme.textPrimary)
            HStack(spacing: 8) {
                TextField("4000", text: $thresholdInput)
                    .keyboardType(.numberPad)
                    .font(.system(.footnote, design: .monospaced))
                    .padding(8)
                    .background(Theme.bg)
                    .foregroundStyle(Theme.textPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                Button("Lưu") {
                    if let v = Int(thresholdInput), v >= 200, v <= 9999 {
                        store.sendControl(pin: "V3", value: v)
                    }
                }
                .font(.caption.bold())
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(Theme.cyan)
                .foregroundStyle(Color.black)
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
        }
    }

    // MARK: - Thống kê phiên

    private var statsRow: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            statBox("SỐ CẢNH BÁO (PHIÊN)", "\(store.sessionWarningCount)")
            statBox("MỨC CAO NHẤT", "\(store.sessionMaxGas)")
        }
    }

    private func statBox(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption2.monospaced()).foregroundStyle(Theme.dimmer)
            Text(value).font(.title3.monospaced().bold()).foregroundStyle(Theme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.panel2)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
    }

    // MARK: - Chip control

    private func chip(_ title: String, active: Bool, warn: Bool = false, disabled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(.caption, design: .monospaced))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(active ? (warn ? Theme.danger.opacity(0.18) : Theme.safe.opacity(0.18)) : Theme.panel2)
                .foregroundStyle(active ? (warn ? Theme.danger : Theme.safe) : Theme.dim)
                .clipShape(RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(active ? (warn ? Theme.danger : Theme.safe) : Theme.line))
        }
        .disabled(disabled)
        .opacity(disabled ? 0.35 : 1)
    }

    private func relayText(_ v: Int) -> String {
        switch v {
        case 0: return "Tắt"
        case 1: return "Relay 1"
        case 2: return "Relay 2"
        case 3: return "Cả hai"
        default: return "—"
        }
    }
}
