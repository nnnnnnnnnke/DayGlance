import AppKit
import Combine
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    let state = AppState()
    private var statusItem: NSStatusItem!
    private var window: NSWindow!
    private var statusTimer: Timer?
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        state.start()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.addItem(withTitle: "今日の予定を表示", action: #selector(showWindow), keyEquivalent: "")
        menu.addItem(withTitle: "今すぐ更新", action: #selector(refresh), keyEquivalent: "r")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "Ima を終了", action: #selector(quit), keyEquivalent: "q")
        menu.items.forEach { $0.target = self }
        statusItem.menu = menu

        tickerView = TickerView()
        if let button = statusItem.button {
            button.title = ""
            tickerView.frame = button.bounds
            tickerView.autoresizingMask = [.width, .height]
            button.addSubview(tickerView)
        }

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 330, height: 740),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered, defer: false)
        window.title = "Ima"
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: RootView().environmentObject(state))
        if !window.setFrameUsingName("ImaMain"), let screen = NSScreen.main {
            let vis = screen.visibleFrame
            let w: CGFloat = 330
            let h: CGFloat = min(760, vis.height - 24)
            window.setFrame(
                NSRect(x: vis.maxX - w - 12, y: vis.maxY - h - 12, width: w, height: h),
                display: true)
        }
        window.setFrameAutosaveName("ImaMain")
        showWindow()

        statusTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.updateStatusTitle()
        }
        state.$upcoming
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updateStatusTitle() }
            .store(in: &cancellables)
        state.$floatOnTop
            .receive(on: RunLoop.main)
            .sink { [weak self] on in self?.window.level = on ? .floating : .normal }
            .store(in: &cancellables)
        window.level = state.floatOnTop ? .floating : .normal
        updateStatusTitle()
    }

    // メニューバーのティッカー表示。
    // ノッチ搭載Macではメニューバー項目が長いとmacOSに丸ごと非表示にされるため、
    // 収まらないときは幅を固定し、ピクセル単位のなめらかなマーキーで文字を流す。
    private var marqueeText = ""
    private var tickerView: TickerView!
    private var scrollTimer: Timer?
    /// 現在の許容幅。ノッチに丸ごと隠されたのを検知したら自動で縮める
    private var marqueeWidth: CGFloat = 100
    private let minMarqueeWidth: CGFloat = 40
    private let iconSpan: CGFloat = 24  // 満ちる円アイコンぶんの幅

    /// 1日の経過割合（0.0=0時 〜 1.0=24時）
    private func dayFraction(_ d: Date = Date()) -> CGFloat {
        let start = Calendar.current.startOfDay(for: d)
        return CGFloat(d.timeIntervalSince(start) / 86400)
    }

    /// メニューバー用の動的「満ちる円」— 実時刻に応じて金色が上から満ちる
    private func progressIcon() -> NSImage {
        let t = dayFraction()
        return NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            let cx: CGFloat = 9, cy: CGFloat = 9, r: CGFloat = 7
            let circle = NSBezierPath(
                ovalIn: NSRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
            NSColor(calibratedWhite: 0.5, alpha: 0.45).setFill()
            circle.fill()
            let boundaryY = cy + r - (r * 2) * t
            NSGraphicsContext.current?.saveGraphicsState()
            circle.addClip()
            NSColor(calibratedRed: 0.78, green: 0.61, blue: 0.36, alpha: 1).setFill()
            NSRect(x: cx - r, y: boundaryY, width: r * 2, height: cy + r - boundaryY).fill()
            NSGraphicsContext.current?.restoreGraphicsState()
            NSColor(calibratedRed: 0.88, green: 0.69, blue: 0.40, alpha: 1).setFill()
            NSBezierPath(
                roundedRect: NSRect(x: cx - r - 1.5, y: boundaryY - 1.1, width: r * 2 + 3, height: 2.2),
                xRadius: 1.1, yRadius: 1.1
            ).fill()
            return true
        }
    }

    private func updateStatusTitle() {
        statusItem.button?.toolTip = state.statusTooltip()
        tickerView.icon = progressIcon()
        let line = state.statusLine()
        if line != marqueeText {
            marqueeText = line
            tickerView.offset = 0
            marqueeWidth = 100  // 表示内容が変わったら幅をリセットして再適応
        }
        // 縮んだ幅の復元: いま見えていて、最後の縮小から十分経っていれば広げ直す
        // （フルスクリーン中の誤検知で縮みっぱなしになるのを防ぐ。
        //   本当に狭い環境ではすぐ再縮小されるが、5分の制振で点滅は起きない）
        if marqueeWidth < 100, Date().timeIntervalSince(lastShrinkAt) > 300,
            let win = statusItem.button?.window, win.occlusionState.contains(.visible) {
            marqueeWidth = min(marqueeWidth + 12, 100)
        }
        renderStatus()
    }

    private func renderStatus() {
        guard let button = statusItem.button else { return }
        tickerView.text = marqueeText
        if tickerView.textWidth <= marqueeWidth {
            scrollTimer?.invalidate()
            scrollTimer = nil
            tickerView.scrolling = false
            tickerView.offset = 0
            statusItem.length = iconSpan + tickerView.textWidth + 6
        } else {
            tickerView.scrolling = true
            statusItem.length = iconSpan + marqueeWidth + 6
            if scrollTimer == nil {
                // 30fps・約36pt/秒のなめらかなピクセルスクロール
                let t = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
                    self?.tickerView.step(by: 1.2)
                }
                RunLoop.main.add(t, forMode: .common)
                scrollTimer = t
            }
        }
        tickerView.frame = button.bounds
        tickerView.needsDisplay = true
        scheduleNotchCheck()
    }

    // ノッチ衝突の自動検知:
    // メニューバー項目はノッチと重なるとmacOSに丸ごと非表示にされる
    // （ウインドウのocclusionStateから判定できる）。隠されていたら
    // 幅を一段階縮めて出し直す。表示内容が変わった時に幅は100へ戻る。
    private var notchCheckScheduled = false
    private var lastShrinkAt = Date.distantPast

    private func scheduleNotchCheck() {
        guard !notchCheckScheduled else { return }
        notchCheckScheduled = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            guard let self else { return }
            self.notchCheckScheduled = false
            // フルスクリーン中はメニューバー自体が隠れるので誤判定しない
            if let scr = NSScreen.main, scr.visibleFrame.maxY >= scr.frame.maxY - 1 { return }
            guard let win = self.statusItem.button?.window else { return }
            if !win.occlusionState.contains(.visible), self.marqueeWidth > self.minMarqueeWidth {
                self.marqueeWidth = max(self.marqueeWidth - 12, self.minMarqueeWidth)
                self.lastShrinkAt = Date()
                self.renderStatus()
            }
        }
    }

    @objc private func showWindow() {
        window.deminiaturize(nil)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func refresh() {
        state.refresh()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}

/// ピクセル単位でなめらかに流れるメニューバーティッカー。
/// クリックはhitTestで素通しし、ステータスボタンのメニューを邪魔しない。
final class TickerView: NSView {
    var icon: NSImage?
    var scrolling = false
    var offset: CGFloat = 0
    var text: String = "" {
        didSet {
            if text != oldValue {
                cachedWidth = nil
                needsDisplay = true
            }
        }
    }

    private let font = NSFont.systemFont(ofSize: 13)
    private let loopGap: CGFloat = 28  // ループの継ぎ目の空白
    private var cachedWidth: CGFloat?

    private var attrs: [NSAttributedString.Key: Any] {
        [.font: font, .foregroundColor: NSColor.labelColor]
    }

    var textWidth: CGFloat {
        if let w = cachedWidth { return w }
        let w = NSAttributedString(string: text, attributes: attrs).size().width
        cachedWidth = w
        return w
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func step(by delta: CGFloat) {
        offset += delta
        let loop = textWidth + loopGap
        if offset >= loop { offset -= loop }
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let h = bounds.height
        icon?.draw(in: NSRect(x: 3, y: (h - 18) / 2, width: 18, height: 18))
        let textX: CGFloat = 24
        guard bounds.width > textX + 4 else { return }
        NSGraphicsContext.current?.saveGraphicsState()
        NSBezierPath(rect: NSRect(x: textX, y: 0, width: bounds.width - textX - 2, height: h))
            .setClip()
        let str = NSAttributedString(string: text, attributes: attrs)
        let y = (h - str.size().height) / 2
        if scrolling {
            let loop = textWidth + loopGap
            var x = textX - offset
            while x < bounds.width {
                str.draw(at: NSPoint(x: x, y: y))
                x += loop
            }
        } else {
            str.draw(at: NSPoint(x: textX, y: y))
        }
        NSGraphicsContext.current?.restoreGraphicsState()
    }
}
