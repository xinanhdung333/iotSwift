//
//  HistoryView.swift
//  GasMonitorApp
//
//  Lịch sử đo + nhật ký sự kiện, lưu vĩnh viễn trên máy (SwiftData) —
//  khắc phục giới hạn Blynk Free chỉ giữ dữ liệu 7 ngày.
//

import SwiftUI
import SwiftData
import Charts

struct HistoryView: View {
    @Query(sort: \SensorReading.timestamp, order: .reverse) private var readings: [SensorReading]
    @Query(sort: \EventLogEntry.timestamp, order: .reverse) private var events: [EventLogEntry]
    @Environment(\.modelContext) private var modelContext

    @State private var range: RangeOption = .day

    enum RangeOption: String, CaseIterable, Identifiable {
        case day = "24 giờ", week = "7 ngày", month = "30 ngày"
        var id: String { rawValue }
        var interval: TimeInterval {
            switch self {
            case .day: return 24*3600
            case .week: return 7*24*3600
            case .month: return 30*24*3600
            }
        }
    }

    private var filteredReadings: [SensorReading] {
        let cutoff = Date.now.addingTimeInterval(-range.interval)
        return readings.filter { $0.timestamp >= cutoff }.reversed()
    }

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {

                    Text("Lịch sử & thống kê")
                        .font(.title2.bold())
                        .foregroundStyle(Theme.textPrimary)
                        .padding(.top, 8)

                    Picker("Khoảng thời gian", selection: $range) {
                        ForEach(RangeOption.allCases) { r in Text(r.rawValue).tag(r) }
                    }
                    .pickerStyle(.segmented)

                    PanelCard {
                        Text("BIỂU ĐỒ KHÍ GAS").font(.caption2.monospaced()).foregroundStyle(Theme.dimmer)
                        if filteredReadings.isEmpty {
                            Text("Chưa có dữ liệu trong khoảng thời gian này.")
                                .font(.footnote).foregroundStyle(Theme.dimmer)
                                .frame(height: 140)
                        } else {
                            Chart(filteredReadings) { r in
                                LineMark(x: .value("Thời gian", r.timestamp), y: .value("Khí gas", r.gas))
                                    .foregroundStyle(Theme.safe)
                                    .interpolationMethod(.monotone)
                                if let last = filteredReadings.last {
                                    RuleMark(y: .value("Ngưỡng", last.threshold))
                                        .foregroundStyle(Theme.amber.opacity(0.6))
                                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4,4]))
                                }
                            }
                            .chartYAxis { AxisMarks(position: .leading) }
                            .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
                            .frame(height: 160)
                        }
                    }

                    weeklyStatsCard

                    PanelCard {
                        Text("NHẬT KÝ SỰ KIỆN").font(.caption2.monospaced()).foregroundStyle(Theme.dimmer)
                        if events.isEmpty {
                            Text("Chưa có sự kiện nào được ghi nhận.")
                                .font(.footnote).foregroundStyle(Theme.dimmer)
                        } else {
                            ForEach(events.prefix(100)) { e in
                                EventRow(entry: e)
                                Divider().background(Theme.line)
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
    }

    private var weeklyStatsCard: some View {
        let cutoff = Date.now.addingTimeInterval(-7*24*3600)
        let weekReadings = readings.filter { $0.timestamp >= cutoff }
        let weekWarnings = events.filter { $0.timestamp >= cutoff && $0.severity == .warning }.count
        let maxGas = weekReadings.map(\.gas).max() ?? 0
        let avgGas = weekReadings.isEmpty ? 0 : weekReadings.map(\.gas).reduce(0,+) / weekReadings.count

        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            miniStat("CẢNH BÁO / 7 NGÀY", "\(weekWarnings)")
            miniStat("CAO NHẤT / 7 NGÀY", "\(maxGas)")
            miniStat("TRUNG BÌNH / 7 NGÀY", "\(avgGas)")
        }
    }

    private func miniStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.system(size: 9, design: .monospaced)).foregroundStyle(Theme.dimmer)
            Text(value).font(.headline.monospaced()).foregroundStyle(Theme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Theme.panel2)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

/// Một dòng trong nhật ký — bấm vào để thêm/sửa ghi chú cá nhân
struct EventRow: View {
    @Bindable var entry: EventLogEntry
    @State private var showNoteEditor = false

    var color: Color {
        switch entry.severity {
        case .info: return Theme.cyan
        case .warning: return Theme.danger
        case .resolved: return Theme.safe
        }
    }

    var body: some View {
        Button { showNoteEditor = true } label: {
            HStack(alignment: .top, spacing: 10) {
                Circle().fill(color).frame(width: 7, height: 7).padding(.top, 5)
                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.message)
                        .font(.footnote)
                        .foregroundStyle(Theme.textPrimary)
                    Text(entry.timestamp.formatted(date: .abbreviated, time: .shortened))
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Theme.dimmer)
                    if !entry.note.isEmpty {
                        Text("📝 \(entry.note)")
                            .font(.caption2)
                            .foregroundStyle(Theme.dim)
                            .italic()
                    }
                }
                Spacer()
            }
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showNoteEditor) {
            NoteEditorSheet(entry: entry)
                .presentationDetents([.height(220)])
        }
    }
}

struct NoteEditorSheet: View {
    @Bindable var entry: EventLogEntry
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(entry.message).font(.subheadline.bold())
            Text("Ghi chú của bạn").font(.caption).foregroundStyle(.secondary)
            TextField("Ví dụ: đã kiểm tra, do nấu ăn", text: $entry.note, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(3...5)
            Button("Xong") { dismiss() }
                .frame(maxWidth: .infinity)
                .padding(10)
                .background(Theme.safe)
                .foregroundStyle(.black)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .padding(20)
    }
}
