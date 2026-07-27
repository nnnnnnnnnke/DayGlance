import AppKit
import Combine
import EventKit
import Foundation
import UserNotifications

struct DayEvent: Identifiable, Hashable {
    let id: String
    let title: String
    let start: Date
    let end: Date
    let isAllDay: Bool
    let calendarTitle: String
    let color: NSColor
    let location: String?
}

struct CalInfo: Identifiable, Hashable {
    let id: String
    let title: String
    let account: String
    let color: NSColor
}

final class AppState: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    @Published var events: [DayEvent] = []      // 今日の予定（終日含む）
    @Published var upcoming: [DayEvent] = []    // 今後48時間（ステータスバー・通知用）
    @Published var calendars: [CalInfo] = []
    @Published var hasAccess = false
    @Published var accessDenied = false
    @Published var now = Date()
    @Published var lastRefresh: Date?

    // 設定（UserDefaultsに永続化）
    @Published var leadMinutes: Int { didSet { defaults.set(leadMinutes, forKey: "leadMinutes"); rescheduleNotifications() } }
    @Published var notifyAtStart: Bool { didSet { defaults.set(notifyAtStart, forKey: "notifyAtStart"); rescheduleNotifications() } }
    @Published var floatOnTop: Bool { didSet { defaults.set(floatOnTop, forKey: "floatOnTop") } }
    @Published var slackURL: String { didSet { defaults.set(slackURL, forKey: "slackURL") } }
    @Published var discordURL: String { didSet { defaults.set(discordURL, forKey: "discordURL") } }
    @Published var digestTime: String { didSet { defaults.set(digestTime, forKey: "digestTime") } }
    @Published var excludedCalendarIDs: Set<String> {
        didSet {
            defaults.set(Array(excludedCalendarIDs), forKey: "excludedCalendarIDs")
            refresh()
        }
    }

    private let defaults = UserDefaults.standard
    private let store = EKEventStore()
    private var refreshTimer: Timer?
    private var minuteTimer: Timer?
    private var pingedKeys = Set<String>()  // Webhook送信済みイベント

    override init() {
        leadMinutes = defaults.object(forKey: "leadMinutes") as? Int ?? 10
        notifyAtStart = defaults.object(forKey: "notifyAtStart") as? Bool ?? true
        floatOnTop = defaults.object(forKey: "floatOnTop") as? Bool ?? true
        slackURL = defaults.string(forKey: "slackURL") ?? ""
        discordURL = defaults.string(forKey: "discordURL") ?? ""
        digestTime = defaults.string(forKey: "digestTime") ?? "07:30"
        excludedCalendarIDs = Set(defaults.stringArray(forKey: "excludedCalendarIDs") ?? [])
        super.init()
    }

    func start() {
        requestAccess()
        if Bundle.main.bundleIdentifier != nil {
            let center = UNUserNotificationCenter.current()
            center.delegate = self
            center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
        }
        NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged, object: store, queue: .main
        ) { [weak self] _ in self?.refresh() }
        // 1分ごとに更新（refresh内のrefreshSourcesIfNecessaryがリモート取得を要求する。
        // 過剰な取得はEventKit側が適度に間引く）
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        // スリープ復帰時は待たずに即更新
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.refresh() }
        minuteTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.minuteTick()
        }
    }

    func requestAccess() {
        let finish: (Bool) -> Void = { granted in
            DispatchQueue.main.async {
                self.hasAccess = granted
                self.accessDenied = !granted && EKEventStore.authorizationStatus(for: .event) != .notDetermined
                if granted { self.refresh() }
            }
        }
        if #available(macOS 14.0, *) {
            store.requestFullAccessToEvents { granted, _ in finish(granted) }
        } else {
            store.requestAccess(to: .event) { granted, _ in finish(granted) }
        }
    }

    func refresh() {
        guard hasAccess else { return }
        // ローカルキャッシュの再読込だけでなく、CalDAV等のリモート取得も要求する
        // （Googleカレンダーで作った直後の予定を「今すぐ更新」で反映させるため。
        //   実際の取得は非同期に行われ、完了すると EKEventStoreChanged が飛んで
        //   もう一度 refresh() が走る）
        store.refreshSourcesIfNecessary()
        let cals = store.calendars(for: .event)
        calendars = cals
            .map {
                CalInfo(
                    id: $0.calendarIdentifier, title: $0.title,
                    account: $0.source?.title ?? "",
                    color: $0.cgColor.flatMap { NSColor(cgColor: $0) } ?? .systemBlue)
            }
            .sorted { ($0.account, $0.title) < ($1.account, $1.title) }
        // 診断用: 認識中のカレンダー名を書き出す（defaults read com.nukui.Ima knownCalendarTitles で確認可）
        defaults.set(calendars.map(\.title), forKey: "knownCalendarTitles")
        let active = cals.filter { !excludedCalendarIDs.contains($0.calendarIdentifier) }
        guard !active.isEmpty else {
            events = []
            upcoming = []
            lastRefresh = Date()
            return
        }
        let startOfDay = Calendar.current.startOfDay(for: Date())
        let endOfDay = startOfDay.addingTimeInterval(24 * 3600)
        let pred = store.predicateForEvents(
            withStart: startOfDay, end: startOfDay.addingTimeInterval(48 * 3600), calendars: active)
        let all = store.events(matching: pred)
            .map { ek -> DayEvent in
                DayEvent(
                    id: "\(ek.eventIdentifier ?? ek.title ?? "?")-\(ek.startDate.timeIntervalSince1970)",
                    title: ek.title ?? "（無題）",
                    start: ek.startDate, end: ek.endDate,
                    isAllDay: ek.isAllDay,
                    calendarTitle: ek.calendar?.title ?? "",
                    color: ek.calendar?.cgColor.flatMap { NSColor(cgColor: $0) } ?? .systemBlue,
                    location: ek.location)
            }
            .sorted { ($0.start, $0.end) < ($1.start, $1.end) }
        var seen = Set<String>()
        let deduped = all.filter { seen.insert($0.id).inserted }
        events = deduped.filter { $0.start < endOfDay && $0.end > startOfDay }
        upcoming = deduped.filter { !$0.isAllDay }
        lastRefresh = Date()
        rescheduleNotifications()
    }

    private func minuteTick() {
        now = Date()
        let day = Calendar.current.startOfDay(for: now)
        if Calendar.current.component(.hour, from: now) == 0,
            Calendar.current.component(.minute, from: now) <= 1 {
            refresh()  // 日付が変わったらタイムラインを今日に更新
        }
        // Webhook: 毎朝のまとめ
        if hasWebhooks, hhmm(now) == digestTime,
            defaults.object(forKey: "lastDigestDay") as? Date != day {
            defaults.set(day, forKey: "lastDigestDay")
            postWebhook(text: digestText())
        }
        // Webhook: 開始前アラート
        if hasWebhooks {
            for e in upcoming {
                let secs = e.start.timeIntervalSince(now)
                let key = e.id + "-lead"
                if secs > 0, secs <= Double(leadMinutes * 60), !pingedKeys.contains(key) {
                    pingedKeys.insert(key)
                    postWebhook(text: "⏰ まもなく開始（\(hhmm(e.start))〜）: \(e.title)")
                }
            }
        }
    }

    // MARK: - ステータスバー表示

    /// 今日中の、まだ終わっていない予定（開催中を含む）
    func todayRemaining(_ ref: Date = Date()) -> [DayEvent] {
        let endOfDay = Calendar.current.startOfDay(for: ref).addingTimeInterval(24 * 3600)
        return events.filter { !$0.isAllDay && $0.end > ref && $0.start < endOfDay }
    }

    /// メニューバー表示: 今日の残り予定を "[10:00]会議 [11:00]ゼミ" 形式で連結
    /// （明日以降の予定は含めない）
    func statusLine() -> String {
        let items = todayRemaining()
        if items.isEmpty { return "予定なし" }  // 絵文字は不要（満ちる円アイコンが隣にある）
        return items.map { "[\(hhmm($0.start))]\(short($0.title, 12))" }.joined(separator: " ")
    }

    func statusTooltip() -> String {
        let items = todayRemaining()
        if items.isEmpty { return "今日はこのあと予定なし" }
        return "今日の残りの予定:\n"
            + items.map { "\(hhmm($0.start))–\(hhmm($0.end)) \($0.title)" }
                .joined(separator: "\n")
    }

    private func short(_ s: String, _ n: Int) -> String {
        s.count > n ? String(s.prefix(n)) + "…" : s
    }

    func hhmm(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: d)
    }

    // MARK: - macOS通知

    private func rescheduleNotifications() {
        guard Bundle.main.bundleIdentifier != nil else { return }
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let now = Date()
        for e in upcoming {
            var fires: [(String, Date, String)] = []
            let leadDate = e.start.addingTimeInterval(Double(-leadMinutes * 60))
            fires.append(("lead", leadDate, "あと\(leadMinutes)分で開始（\(hhmm(e.start))〜\(hhmm(e.end))）"))
            if notifyAtStart {
                fires.append(("start", e.start, "開始時刻です（〜\(hhmm(e.end))）"))
            }
            for (kind, date, body) in fires where date > now {
                let content = UNMutableNotificationContent()
                content.title = e.title
                content.body = body + (e.location.map { "\n📍 \($0)" } ?? "")
                content.sound = .default
                let comps = Calendar.current.dateComponents(
                    [.year, .month, .day, .hour, .minute, .second], from: date)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                center.add(UNNotificationRequest(
                    identifier: "\(e.id)-\(kind)", content: content, trigger: trigger))
            }
        }
    }

    // アプリがアクティブでも通知バナーを表示する
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    // MARK: - Slack / Discord Webhook

    var hasWebhooks: Bool { !slackURL.isEmpty || !discordURL.isEmpty }

    func postWebhook(text: String) {
        let targets: [(String, String)] = [(slackURL, "text"), (discordURL, "content")]
        for (urlString, key) in targets {
            guard !urlString.isEmpty, let url = URL(string: urlString) else { continue }
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try? JSONSerialization.data(withJSONObject: [key: text])
            URLSession.shared.dataTask(with: req).resume()
        }
    }

    func digestText() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "M月d日(E)"
        let timed = events.filter { !$0.isAllDay }
        let allDay = events.filter { $0.isAllDay }
        var lines = ["📅 \(f.string(from: Date())) の予定 \(events.count)件"]
        for e in allDay { lines.append("• 終日: \(e.title)") }
        for e in timed { lines.append("• \(hhmm(e.start))-\(hhmm(e.end)) \(e.title)") }
        if events.isEmpty { lines.append("予定はありません 🎉") }
        return lines.joined(separator: "\n")
    }
}
