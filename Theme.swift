//
//  Theme.swift
//  GasMonitorApp
//
//  Bảng màu đồng bộ với bản Web Dashboard đã làm — tông công nghiệp/an toàn.
//

import SwiftUI

enum Theme {
    static let bg = Color(red: 0.039, green: 0.059, blue: 0.051)          // #0A0F0D
    static let panel = Color(red: 0.071, green: 0.094, blue: 0.078)       // #121814
    static let panel2 = Color(red: 0.086, green: 0.118, blue: 0.098)      // #161E19
    static let line = Color(red: 0.141, green: 0.188, blue: 0.153)        // #243027
    static let textPrimary = Color(red: 0.914, green: 0.929, blue: 0.910) // #E9EDE8
    static let dim = Color(red: 0.541, green: 0.604, blue: 0.561)         // #8A9A8F
    static let dimmer = Color(red: 0.357, green: 0.416, blue: 0.376)      // #5B6A60
    static let amber = Color(red: 0.949, green: 0.718, blue: 0.020)       // #F2B705
    static let danger = Color(red: 0.894, green: 0.341, blue: 0.184)      // #E4572E
    static let safe = Color(red: 0.243, green: 0.835, blue: 0.596)        // #3ED598
    static let cyan = Color(red: 0.373, green: 0.827, blue: 0.851)        // #5FD3D9

    static func gasColor(_ gas: Int, threshold: Int) -> Color {
        if gas > threshold { return danger }
        if Double(gas) > Double(threshold) * 0.7 { return amber }
        return safe
    }
}

struct PanelCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 10) { content }
            .padding(16)
            .background(Theme.panel)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Theme.line, lineWidth: 1)
            )
    }
}

/// Dải "băng cảnh báo" — chi tiết nhận diện riêng của app, phản chiếu bản web
struct HazardTape: View {
    var alarm: Bool
    var body: some View {
        GeometryReader { geo in
            let stripeColor = alarm ? Theme.danger : Theme.amber
            HStack(spacing: 0) {
                ForEach(0..<Int(geo.size.width / 14) + 2, id: \.self) { i in
                    stripeColor.opacity(alarm ? 1 : 0.5)
                        .frame(width: 7)
                    Color.black.opacity(0.85)
                        .frame(width: 7)
                }
            }
            .rotationEffect(.degrees(-20))
            .frame(width: geo.size.width * 1.4, height: geo.size.height * 3)
            .offset(x: -geo.size.width * 0.2, y: -geo.size.height)
        }
        .frame(height: 6)
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}
