import SwiftUI

struct ContentView: View {
    @ObservedObject var model: TimerModel

    var body: some View {
        VStack(spacing: 20) {
            switch model.state {
            case .idle:
                setupView
            case .running:
                runningView
            case .finished:
                finishedView
            }
        }
        .padding(28)
        .frame(width: 340)
    }

    private var setupView: some View {
        VStack(spacing: 20) {
            Text("終了時刻を指定")
                .font(.headline)

            DatePicker("終了時刻", selection: $model.selectedTime, displayedComponents: .hourAndMinute)
                .datePickerStyle(.stepperField)
                .labelsHidden()
                // stepperField はフォント指定が効かないので拡大表示する。
                // scaleEffect はレイアウト上のサイズを変えないため、拡大分の余白を確保する
                .scaleEffect(2)
                .padding(.vertical, 12)

            HStack(spacing: 8) {
                ForEach([5, 15, 30, 60], id: \.self) { minutes in
                    Button("+\(minutes)分") {
                        model.selectedTime = Calendar.current.date(byAdding: .minute, value: minutes, to: Date()) ?? Date()
                    }
                }
            }
            .controlSize(.small)

            if !model.history.isEmpty {
                VStack(spacing: 6) {
                    Text("履歴")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    // 5 件ずつ 1 行に並べる
                    VStack(spacing: 6) {
                        ForEach(Array(stride(from: 0, to: model.history.count, by: 5)), id: \.self) { start in
                            HStack(spacing: 8) {
                                ForEach(model.history[start..<min(start + 5, model.history.count)], id: \.self) { minutesOfDay in
                                    Button(formatTimeOfDay(minutesOfDay)) {
                                        model.start(historyEntry: minutesOfDay)
                                    }
                                    .monospacedDigit()
                                    .help("\(formatTimeOfDay(minutesOfDay)) までのタイマーをスタート")
                                }
                            }
                        }
                    }
                    .controlSize(.small)
                }
            }

            Text(previewText)
                .font(.caption)
                .foregroundStyle(.secondary)

            Button {
                model.start()
            } label: {
                Text("スタート").frame(maxWidth: .infinity)
            }
            .keyboardShortcut(.defaultAction)
            .controlSize(.large)
            .buttonStyle(.borderedProminent)
        }
    }

    private var runningView: some View {
        VStack(spacing: 16) {
            if let end = model.endDate {
                Text("\(end.formatted(date: .omitted, time: .shortened)) まで")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }

            ZStack {
                Circle()
                    .stroke(.quaternary, lineWidth: 10)
                Circle()
                    .trim(from: 0, to: 1 - model.progress)
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.2), value: model.progress)
                Text(format(model.remaining))
                    .font(.system(size: 36, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }
            .frame(width: 200, height: 200)

            Button("キャンセル", role: .cancel) {
                model.cancel()
            }
            .keyboardShortcut(.cancelAction)
            .controlSize(.large)
        }
    }

    private var finishedView: some View {
        VStack(spacing: 16) {
            Image(systemName: "alarm.fill")
                .font(.system(size: 56))
                .foregroundStyle(.orange)
                .symbolEffect(.pulse)
            Text("時間です")
                .font(.title.bold())
            if let end = model.endDate {
                Text(end.formatted(date: .omitted, time: .shortened))
                    .foregroundStyle(.secondary)
            }
            Button {
                model.dismiss()
            } label: {
                Text("止める").frame(maxWidth: .infinity)
            }
            .keyboardShortcut(.defaultAction)
            .controlSize(.large)
            .buttonStyle(.borderedProminent)
        }
    }

    private var previewText: String {
        let calendar = Calendar.current
        let parts = calendar.dateComponents([.hour, .minute], from: model.selectedTime)
        let now = Date()
        guard var target = calendar.date(bySettingHour: parts.hour ?? 0, minute: parts.minute ?? 0, second: 0, of: now) else {
            return ""
        }
        let nextDay = target <= now
        if nextDay {
            target = calendar.date(byAdding: .day, value: 1, to: target) ?? target
        }
        let prefix = nextDay ? "明日 " : ""
        return "\(prefix)\(target.formatted(date: .omitted, time: .shortened)) に終了（あと \(format(target.timeIntervalSince(now)))）"
    }

    private func format(_ interval: TimeInterval) -> String {
        formatDuration(interval)
    }
}
