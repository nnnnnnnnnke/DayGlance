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
        menu.addItem(withTitle: "DayGlance を終了", action: #selector(quit), keyEquivalent: "q")
        menu.items.forEach { $0.target = self }
        statusItem.menu = menu

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 330, height: 740),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered, defer: false)
        window.title = "DayGlance"
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: RootView().environmentObject(state))
        if !window.setFrameUsingName("DayGlanceMain"), let screen = NSScreen.main {
            let vis = screen.visibleFrame
            let w: CGFloat = 330
            let h: CGFloat = min(760, vis.height - 24)
            window.setFrame(
                NSRect(x: vis.maxX - w - 12, y: vis.maxY - h - 12, width: w, height: h),
                display: true)
        }
        window.setFrameAutosaveName("DayGlanceMain")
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
    // 収まらないときは幅を固定して文字を横に流す（マーキー）。
    private var marqueeText = ""
    private var marqueeOffset = 0
    private var marqueeTimer: Timer?
    /// 現在の許容幅。ノッチに丸ごと隠されたのを検知したら自動で縮める
    private var marqueeWidth: CGFloat = 100
    private let minMarqueeWidth: CGFloat = 40

    private func estWidth(_ s: some Sequence<Character>) -> CGFloat {
        s.reduce(0) { $0 + ($1.isASCII ? 7.5 : 13.5) }
    }

    private func updateStatusTitle() {
        statusItem.button?.toolTip = state.statusTooltip()
        let line = state.statusLine()
        if line != marqueeText {
            marqueeText = line
            marqueeOffset = 0
            marqueeWidth = 100  // 表示内容が変わったら幅をリセットして再適応
        }
        renderStatus()
    }

    private func renderStatus() {
        guard let button = statusItem.button else { return }
        button.alignment = .left
        button.cell?.usesSingleLineMode = true
        button.lineBreakMode = .byClipping
        if estWidth(marqueeText) <= marqueeWidth {
            marqueeTimer?.invalidate()
            marqueeTimer = nil
            statusItem.length = NSStatusItem.variableLength
            button.title = marqueeText
        } else {
            // 固定幅ウインドウの中でオフセットをずらしながら循環表示する
            statusItem.length = marqueeWidth + 4
            let chars = Array(marqueeText + "　")
            var s = ""
            var i = marqueeOffset % chars.count
            while estWidth(s) < marqueeWidth + 20 {
                s.append(chars[i])
                i = (i + 1) % chars.count
            }
            button.title = s
            if marqueeTimer == nil {
                marqueeTimer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: true) {
                    [weak self] _ in
                    guard let self else { return }
                    self.marqueeOffset += 1
                    self.renderStatus()
                }
            }
        }
        scheduleNotchCheck()
    }

    // ノッチ衝突の自動検知:
    // メニューバー項目はノッチと重なるとmacOSに丸ごと非表示にされる
    // （ウインドウのocclusionStateから判定できる）。隠されていたら
    // 幅を一段階縮めて出し直す。表示内容が変わった時に幅は100へ戻る。
    private var notchCheckScheduled = false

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
