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

    private func updateStatusTitle() {
        statusItem.button?.title = state.statusText()
        statusItem.button?.toolTip = state.statusTooltip()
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
