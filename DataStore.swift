//
//  DataStore.swift
//  GasMonitorApp
//
//  "Bộ não" của app: định kỳ gọi Blynk API, so sánh với lần trước để phát hiện
//  sự kiện (vượt ngưỡng, đổi chế độ, mất kết nối...), lưu vào SwiftData,
//  và gửi thông báo cục bộ (Local Notification) khi cần cảnh báo.
//

import Foundation
import SwiftData
import UserNotifications
import Combine

@MainActor
final class DataStore: ObservableObject {

    // MARK: - Cấu hình kết nối (nhập ở màn hình Cài đặt)
    @Published var token: String = ""
    @Published var region: BlynkRegion = .sgp1
    @Published var isConfigured: Bool = false

    // MARK: - Dữ liệu hiện tại
    @Published var current: BlynkSnapshot? = nil
    @Published var isOnline: Bool = false
    @Published var lastUpdated: Date? = nil
    @Published var lastErrorMessage: String? = nil

    // MARK: - Thống kê phiên
    @Published var sessionWarningCount: Int = 0
    @Published var sessionMaxGas: Int = 0
    @Published var sessionStart: Date = .now

    private var api: BlynkAPI?
    private var timer: Timer?
    private var lastGasHigh: Bool? = nil
    private var lastMode: Int? = nil
    private var lastOnline: Bool? = nil

    private var modelContext: ModelContext?

    func attach(context: ModelContext) {
        self.modelContext = context
    }

    // MARK: - Kết nối

    func connect(token: String, region: BlynkRegion) {
        self.token = token
        self.region = region
        self.api = BlynkAPI(token: token, region: region)
        self.isConfigured = true
        self.sessionStart = .now
        self.sessionWarningCount = 0
        self.sessionMaxGas = 0

        requestNotificationPermission()
        startPolling()
        Task { await poll() }
    }

    func disconnect() {
        stopPolling()
        api = nil
        isConfigured = false
        current = nil
        isOnline = false
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    // MARK: - Polling định kỳ (mỗi 5 giây khi app đang mở)

    func startPolling() {
        stopPolling()
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            Task { @MainActor in await self?.poll() }
        }
    }

    func stopPolling() {
        timer?.invalidate()
        timer = nil
    }

    func poll() async {
        guard let api else { return }
        do {
            let snap = try await api.fetchSnapshot()
            current = snap
            isOnline = true
            lastUpdated = .now
            lastErrorMessage = nil

            if lastOnline == false {
                logEvent("Đã khôi phục kết nối tới thiết bị.", severity: .resolved)
            }
            lastOnline = true

            handleSnapshot(snap)
            saveReading(snap)

        } catch {
            isOnline = false
            lastErrorMessage = error.localizedDescription
            if lastOnline != false {
                logEvent("Mất kết nối tới thiết bị.", severity: .warning)
            }
            lastOnline = false
        }
    }

    // MARK: - Phát hiện sự kiện

    private func handleSnapshot(_ snap: BlynkSnapshot) {
        let isWarn = snap.gas > snap.threshold
        sessionMaxGas = max(sessionMaxGas, snap.gas)

        if lastGasHigh == nil {
            lastGasHigh = isWarn
        } else if isWarn && lastGasHigh == false {
            sessionWarningCount += 1
            let msg = "Khí gas vượt ngưỡng: \(snap.gas) > \(snap.threshold)."
            logEvent(msg, severity: .warning)
            sendNotification(title: "⚠️ Cảnh báo khí gas", body: msg)
        } else if !isWarn && lastGasHigh == true {
            let msg = "Khí gas trở lại bình thường: \(snap.gas)."
            logEvent(msg, severity: .resolved)
        }
        lastGasHigh = isWarn

        if let lastMode, lastMode != snap.mode {
            logEvent("Chuyển chế độ sang \(snap.mode == 1 ? "Tự động" : "Thủ công").", severity: .info)
        }
        lastMode = snap.mode
    }

    private func sendNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .defaultCritical
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Lưu trữ cục bộ (SwiftData)

    private func saveReading(_ snap: BlynkSnapshot) {
        guard let modelContext else { return }
        let reading = SensorReading(gas: snap.gas, threshold: snap.threshold,
                                     relay: snap.relay, window: snap.window, mode: snap.mode)
        modelContext.insert(reading)
    }

    private func logEvent(_ message: String, severity: EventSeverity) {
        guard let modelContext else { return }
        let entry = EventLogEntry(message: message, severity: severity)
        modelContext.insert(entry)
    }

    // MARK: - Điều khiển

    func sendControl(pin: String, value: Int) {
        guard let api else { return }
        Task {
            do {
                try await api.update(pin: pin, value: value)
                logEvent("Đã gửi lệnh \(pin) = \(value) từ app.", severity: .info)
                try? await Task.sleep(nanoseconds: 400_000_000)
                await poll()
            } catch {
                lastErrorMessage = "Gửi lệnh thất bại: \(error.localizedDescription)"
            }
        }
    }
}
