import AppKit
import Combine
import Foundation

@MainActor
final class TimerModel: ObservableObject {
    enum State {
        case idle
        case running
        case finished
    }

    /// ユーザーが選んだ終了時刻（時・分のみ使う）
    @Published var selectedTime = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
    @Published private(set) var state: State = .idle
    @Published private(set) var endDate: Date?
    @Published private(set) var startDate: Date?
    @Published private(set) var now = Date()
    /// 過去に使った終了時刻（0:00 からの分数）。新しい順に最大 10 件
    @Published private(set) var history: [Int] = UserDefaults.standard.array(forKey: TimerModel.historyKey) as? [Int] ?? []

    private static let historyKey = "timeHistory"
    private static let historyLimit = 10

    private var ticker: AnyCancellable?
    private var alarmTicker: AnyCancellable?

    var remaining: TimeInterval {
        guard let endDate else { return 0 }
        return max(0, endDate.timeIntervalSince(now))
    }

    var progress: Double {
        guard let startDate, let endDate else { return 0 }
        let total = endDate.timeIntervalSince(startDate)
        guard total > 0 else { return 1 }
        return min(1, max(0, now.timeIntervalSince(startDate) / total))
    }

    /// 指定した時刻を終了時刻としてタイマーを開始する。
    /// 時・分だけを見て、すでに過ぎていれば翌日のその時刻にする。
    func start() {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: selectedTime)
        start(hour: parts.hour ?? 0, minute: parts.minute ?? 0)
    }

    /// 履歴の時刻（0:00 からの分数）でタイマーを開始する
    func start(historyEntry minutesOfDay: Int) {
        start(hour: minutesOfDay / 60, minute: minutesOfDay % 60)
    }

    private func start(hour: Int, minute: Int) {
        let calendar = Calendar.current
        let current = Date()
        guard var target = calendar.date(
            bySettingHour: hour, minute: minute, second: 0, of: current
        ) else { return }
        recordHistory(hour * 60 + minute)
        if target <= current {
            target = calendar.date(byAdding: .day, value: 1, to: target) ?? target
        }

        stopAlarm()
        startDate = current
        endDate = target
        now = current
        state = .running

        ticker = Timer.publish(every: 0.2, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] date in
                self?.tick(date)
            }
    }

    private func recordHistory(_ minutesOfDay: Int) {
        var items = history.filter { $0 != minutesOfDay }
        items.insert(minutesOfDay, at: 0)
        history = Array(items.prefix(Self.historyLimit))
        UserDefaults.standard.set(history, forKey: Self.historyKey)
    }

    func cancel() {
        ticker = nil
        stopAlarm()
        state = .idle
        startDate = nil
        endDate = nil
    }

    func dismiss() {
        cancel()
    }

    private func tick(_ date: Date) {
        now = date
        if state == .running, remaining <= 0 {
            finish()
        }
    }

    private func finish() {
        ticker = nil
        state = .finished
        NSApp.activate(ignoringOtherApps: true)
        NSApp.requestUserAttention(.criticalRequest)
        playSound()
        // 停止されるまで 2 秒ごとに鳴らし続ける
        alarmTicker = Timer.publish(every: 2, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.playSound() }
    }

    private func stopAlarm() {
        alarmTicker = nil
    }

    private func playSound() {
        (NSSound(named: "Glass") ?? NSSound(named: "Ping"))?.play()
    }
}

/// 残り時間を "mm:ss" または "h:mm:ss" で表す
func formatDuration(_ interval: TimeInterval) -> String {
    let total = Int(interval.rounded(.up))
    let h = total / 3600
    let m = (total % 3600) / 60
    let s = total % 60
    return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
}

/// 0:00 からの分数を "H:mm" で表す
func formatTimeOfDay(_ minutesOfDay: Int) -> String {
    String(format: "%d:%02d", minutesOfDay / 60, minutesOfDay % 60)
}
