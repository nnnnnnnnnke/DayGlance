import AppKit
import SwiftUI

struct RootView: View {
    @EnvironmentObject var state: AppState
    @State private var showSettings = false

    private var dateTitle: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "M月d日(E)"
        return f.string(from: state.now)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(dateTitle).font(.headline)
                Spacer()
                Button {
                    state.refresh()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .help("今すぐ更新")
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.borderless)
                .help("設定")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            Divider()

            if !state.hasAccess {
                accessView
            } else if state.calendars.isEmpty {
                noAccountView
            } else {
                let allDay = state.events.filter { $0.isAllDay }
                if !allDay.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(allDay) { e in
                                Text(e.title)
                                    .font(.caption)
                                    .lineLimit(1)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color(nsColor: e.color).opacity(0.25))
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                    }
                    Divider()
                }
                DayTimelineView(
                    events: state.events.filter { !$0.isAllDay },
                    now: state.now)
            }
        }
        .frame(minWidth: 280, minHeight: 380)
        .sheet(isPresented: $showSettings) {
            SettingsView().environmentObject(state)
        }
    }

    private var accessView: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 40))
                .foregroundColor(.secondary)
            if state.accessDenied {
                Text("カレンダーへのアクセスが許可されていません")
                    .multilineTextAlignment(.center)
                Text("「システム設定 → プライバシーとセキュリティ → カレンダー」で\nDayGlance をオンにしてください")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                Button("設定を開く") {
                    NSWorkspace.shared.open(
                        URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!)
                }
            } else {
                Text("カレンダーへのアクセスを許可してください")
                Button("アクセスを許可") { state.requestAccess() }
            }
            Spacer()
        }
        .padding()
    }

    private var noAccountView: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: "person.crop.circle.badge.plus")
                .font(.system(size: 40))
                .foregroundColor(.secondary)
            Text("カレンダーが見つかりません")
            Text("Googleの予定を表示するには\n「システム設定 → インターネットアカウント」で\nGoogleアカウントを追加し「カレンダー」をオンにしてください")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button("インターネットアカウントを開く") {
                NSWorkspace.shared.open(
                    URL(string: "x-apple.systempreferences:com.apple.Internet-Accounts-Settings.extension")!)
            }
            Spacer()
        }
        .padding()
    }
}

// MARK: - 24時間タイムライン

private struct Positioned: Identifiable {
    let ev: DayEvent
    let col: Int
    let cols: Int
    var id: String { ev.id }
}

/// 重なっているイベントを横に並べるためのカラム割り当て
private func layoutColumns(_ events: [DayEvent]) -> [Positioned] {
    let sorted = events.sorted { ($0.start, $1.end) < ($1.start, $0.end) }
    var result: [Positioned] = []
    var cluster: [DayEvent] = []
    var clusterEnd = Date.distantPast

    func flush() {
        guard !cluster.isEmpty else { return }
        var colEnds: [Date] = []
        var assigned: [(DayEvent, Int)] = []
        for e in cluster {
            if let free = colEnds.firstIndex(where: { $0 <= e.start }) {
                colEnds[free] = e.end
                assigned.append((e, free))
            } else {
                colEnds.append(e.end)
                assigned.append((e, colEnds.count - 1))
            }
        }
        let total = colEnds.count
        result.append(contentsOf: assigned.map { Positioned(ev: $0.0, col: $0.1, cols: total) })
        cluster = []
        clusterEnd = .distantPast
    }

    for e in sorted {
        if cluster.isEmpty || e.start < clusterEnd {
            cluster.append(e)
            clusterEnd = max(clusterEnd, e.end)
        } else {
            flush()
            cluster = [e]
            clusterEnd = e.end
        }
    }
    flush()
    return result
}

struct DayTimelineView: View {
    let events: [DayEvent]
    let now: Date

    private let hourH: CGFloat = 52
    private let gutter: CGFloat = 46

    private func minutes(_ d: Date) -> CGFloat {
        let start = Calendar.current.startOfDay(for: now)
        return CGFloat(d.timeIntervalSince(start) / 60)
    }

    private func y(_ d: Date) -> CGFloat {
        max(0, min(24 * 60, minutes(d))) / 60 * hourH
    }

    var body: some View {
        GeometryReader { geo in
            ScrollViewReader { proxy in
                ScrollView {
                    ZStack(alignment: .topLeading) {
                        // 時間の目盛り
                        VStack(spacing: 0) {
                            ForEach(0..<24, id: \.self) { h in
                                HStack(alignment: .top, spacing: 6) {
                                    Text(String(format: "%02d:00", h))
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .frame(width: gutter - 10, alignment: .trailing)
                                    VStack { Divider() }
                                }
                                .frame(height: hourH, alignment: .top)
                                .id("h\(h)")
                            }
                        }

                        // イベントブロック
                        let width = geo.size.width - gutter - 10
                        ForEach(layoutColumns(events)) { p in
                            let top = y(p.ev.start)
                            let height = max(y(p.ev.end) - top, 24)
                            let colW = width / CGFloat(p.cols)
                            EventBlock(ev: p.ev, compact: height < 40)
                                .frame(width: colW - 3, height: height, alignment: .topLeading)
                                .offset(x: gutter + CGFloat(p.col) * colW, y: top)
                        }

                        // 現在時刻ライン
                        HStack(spacing: 4) {
                            Text(hm(now))
                                .font(.caption2.bold())
                                .foregroundColor(.red)
                                .frame(width: gutter - 10, alignment: .trailing)
                            Circle().fill(Color.red).frame(width: 7, height: 7)
                            Rectangle().fill(Color.red).frame(height: 1.5)
                        }
                        .offset(y: y(now) - 4)
                    }
                    .padding(.bottom, 8)
                }
                .onAppear {
                    let h = max(Calendar.current.component(.hour, from: now) - 1, 0)
                    proxy.scrollTo("h\(h)", anchor: .top)
                }
            }
        }
    }

    private func hm(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: d)
    }
}

private struct EventBlock: View {
    let ev: DayEvent
    let compact: Bool

    private var timeRange: String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return "\(f.string(from: ev.start))–\(f.string(from: ev.end))"
    }

    private var isPast: Bool { ev.end < Date() }

    var body: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 1.5)
                .fill(Color(nsColor: ev.color))
                .frame(width: 3)
            VStack(alignment: .leading, spacing: 1) {
                Text(ev.title)
                    .font(.caption.bold())
                    .lineLimit(compact ? 1 : 2)
                if !compact {
                    Text(timeRange)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(nsColor: ev.color).opacity(0.22))
        .clipShape(RoundedRectangle(cornerRadius: 5))
        .opacity(isPast ? 0.45 : 1)
        .help("\(ev.title)\n\(timeRange)\n\(ev.calendarTitle)")
    }
}

// MARK: - 設定画面

struct SettingsView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("通知") {
                    Stepper("開始 \(state.leadMinutes) 分前に通知", value: $state.leadMinutes, in: 1...120, step: 5)
                    Toggle("開始時刻にも通知", isOn: $state.notifyAtStart)
                }
                Section("表示") {
                    Toggle("ウインドウを常に手前に表示", isOn: $state.floatOnTop)
                }
                Section("表示するカレンダー") {
                    ForEach(state.calendars) { c in
                        Toggle(isOn: Binding(
                            get: { !state.excludedCalendarIDs.contains(c.id) },
                            set: { on in
                                if on {
                                    state.excludedCalendarIDs.remove(c.id)
                                } else {
                                    state.excludedCalendarIDs.insert(c.id)
                                }
                            }
                        )) {
                            HStack {
                                Circle().fill(Color(nsColor: c.color)).frame(width: 8, height: 8)
                                Text(c.title)
                                Text(c.account).font(.caption2).foregroundColor(.secondary)
                            }
                        }
                    }
                }
                Section("Slack / Discord 連携（任意）") {
                    TextField("Slack Incoming Webhook URL", text: $state.slackURL)
                    TextField("Discord Webhook URL", text: $state.discordURL)
                    TextField("毎朝のまとめ送信時刻（例 07:30）", text: $state.digestTime)
                    Text("Webhook URLを設定すると、毎朝のまとめと開始前アラートがチャンネルに届きます")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Button("テスト送信") {
                        state.postWebhook(text: "✅ DayGlance テスト送信")
                    }
                    .disabled(!state.hasWebhooks)
                }
            }
            .formStyle(.grouped)
            HStack {
                Spacer()
                Button("閉じる") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(12)
        }
        .frame(width: 440, height: 560)
    }
}
