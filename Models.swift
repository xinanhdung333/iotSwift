//
//  Models.swift
//  GasMonitorApp
//
//  Lưu trữ cục bộ bằng SwiftData — dữ liệu ở đây KHÔNG bị Blynk tự xoá sau 7 ngày,
//  vì được giữ ngay trên điện thoại, tồn tại lâu dài để làm thống kê/báo cáo.
//

import Foundation
import SwiftData

/// Một điểm dữ liệu khí gas đã ghi nhận (dùng để vẽ biểu đồ theo thời gian)
@Model
final class SensorReading {
    var timestamp: Date
    var gas: Int
    var threshold: Int
    var relay: Int
    var window: Int
    var mode: Int

    init(timestamp: Date = .now, gas: Int, threshold: Int, relay: Int, window: Int, mode: Int) {
        self.timestamp = timestamp
        self.gas = gas
        self.threshold = threshold
        self.relay = relay
        self.window = window
        self.mode = mode
    }
}

/// Mức độ nghiêm trọng của một sự kiện trong nhật ký
enum EventSeverity: String, Codable {
    case info       // đổi chế độ, kết nối lại...
    case warning    // vượt ngưỡng khí gas
    case resolved   // trở lại bình thường
}

/// Một sự kiện trong nhật ký — cho phép người dùng tự thêm ghi chú
@Model
final class EventLogEntry {
    var timestamp: Date
    var message: String
    var severityRaw: String
    var note: String

    var severity: EventSeverity {
        get { EventSeverity(rawValue: severityRaw) ?? .info }
        set { severityRaw = newValue.rawValue }
    }

    init(timestamp: Date = .now, message: String, severity: EventSeverity, note: String = "") {
        self.timestamp = timestamp
        self.message = message
        self.severityRaw = severity.rawValue
        self.note = note
    }
}
