import AppKit
import SwiftUI

@main
struct GTimerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = TimerModel()

    var body: some Scene {
        WindowGroup("GTimer") {
            ContentView(model: model)
        }
        .windowResizability(.contentSize)

        // タイマー動作中は画面上部のメニューバーにも残り時間を出す
        MenuBarExtra(isInserted: .constant(model.state != .idle)) {
            if model.state == .finished {
                Button("止める") { model.dismiss() }
            } else {
                Button("キャンセル") { model.cancel() }
            }
        } label: {
            Text(menuBarTitle)
                .monospacedDigit()
        }
    }

    private var menuBarTitle: String {
        switch model.state {
        case .idle: ""
        case .running: "⏱ \(formatDuration(model.remaining))"
        case .finished: "⏰ 時間です"
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // swift run で起動した場合も Dock に出して前面に表示する
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
