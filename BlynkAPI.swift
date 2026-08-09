//
//  BlynkAPI.swift
//  GasMonitorApp
//
//  Giao tiếp với Blynk Cloud qua REST API (giống cách web dashboard đã làm).
//  Không dùng SDK Blynk, chỉ gọi HTTPS thuần — nhẹ, dễ hiểu, dễ chỉnh sửa.
//

import Foundation

/// Một lần đọc dữ liệu đầy đủ từ thiết bị (V0 - V4)
struct BlynkSnapshot {
    let gas: Int          // V0 - nồng độ khí gas (0-4095)
    let relay: Int        // V1 - 0=tắt, 1=relay1, 2=relay2, 3=cả hai
    let window: Int       // V2 - 0=đóng, 1=mở
    let threshold: Int    // V3 - ngưỡng cảnh báo
    let mode: Int         // V4 - 1=Auto, 0=Manual
}

enum BlynkError: Error, LocalizedError {
    case badResponse
    case invalidToken
    case decodeFailed

    var errorDescription: String? {
        switch self {
        case .badResponse: return "Không nhận được phản hồi hợp lệ từ Blynk."
        case .invalidToken: return "Token không hợp lệ. Kiểm tra lại Auth Token và vùng máy chủ."
        case .decodeFailed: return "Không đọc được dữ liệu trả về."
        }
    }
}

/// Vùng máy chủ Blynk theo khu vực (GeoDNS) — chọn đúng vùng tài khoản đang dùng
enum BlynkRegion: String, CaseIterable, Identifiable {
    case sgp1, fra1, lon1, ny3, blr1

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .sgp1: return "Singapore (sgp1)"
        case .fra1: return "Frankfurt (fra1)"
        case .lon1: return "London (lon1)"
        case .ny3:  return "New York (ny3)"
        case .blr1: return "Bangalore (blr1)"
        }
    }

    var baseURL: String { "https://\(rawValue).blynk.cloud/external/api" }
}

final class BlynkAPI {
    let token: String
    let region: BlynkRegion

    init(token: String, region: BlynkRegion) {
        self.token = token
        self.region = region
    }

    /// Kiểm tra thiết bị có đang online không
    func isHardwareConnected() async throws -> Bool {
        let url = URL(string: "\(region.baseURL)/isHardwareConnected?token=\(token)")!
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw BlynkError.badResponse
        }
        let text = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return text == "true"
    }

    /// Đọc toàn bộ 5 Datastream cùng lúc (V0-V4)
    func fetchSnapshot() async throws -> BlynkSnapshot {
        let url = URL(string: "\(region.baseURL)/get?token=\(token)&V0&V1&V2&V3&V4")!
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse else { throw BlynkError.badResponse }
        if http.statusCode == 400 { throw BlynkError.invalidToken }
        guard http.statusCode == 200 else { throw BlynkError.badResponse }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw BlynkError.decodeFailed
        }

        func intValue(_ key: String, default def: Int) -> Int {
            if let arr = json[key] as? [Any], let first = arr.first {
                if let n = first as? Int { return n }
                if let s = first as? String, let n = Int(s) { return n }
            }
            if let s = json[key] as? String, let n = Int(s) { return n }
            if let n = json[key] as? Int { return n }
            return def
        }

        return BlynkSnapshot(
            gas: intValue("V0", default: 0),
            relay: intValue("V1", default: 0),
            window: intValue("V2", default: 0),
            threshold: intValue("V3", default: 4000),
            mode: intValue("V4", default: 1)
        )
    }

    /// Ghi giá trị lên 1 Virtual Pin (dùng để điều khiển Relay/Cửa sổ/Ngưỡng/Chế độ)
    func update(pin: String, value: Int) async throws {
        let url = URL(string: "\(region.baseURL)/update?token=\(token)&\(pin)=\(value)")!
        let (_, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw BlynkError.badResponse
        }
    }
}
