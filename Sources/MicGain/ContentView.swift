import SwiftUI
import AppKit
import MicGainCore

struct ContentView: View {
    @ObservedObject var model: Model

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Circle()
                    .fill(model.running ? Color.green : Color.secondary)
                    .frame(width: 8, height: 8)
                Text(model.status).font(.headline)
                Spacer()
                Text(model.outputLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            Picker("Microphone", selection: $model.inputUID) {
                if model.selectedInput == nil && !model.inputUID.isEmpty {
                    Text("\(model.inputLabel) (not connected)").tag(model.inputUID)
                }
                ForEach(model.inputDevices) { device in
                    Text(device.name).tag(device.uid)
                }
            }
            .onChange(of: model.inputUID) { _ in model.apply() }

            LevelBar(peak: model.peakDB, active: model.running)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Gain")
                    Spacer()
                    Text("\(Int(model.gain)) dB")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Slider(value: $model.gain, in: 0...24, step: 1) { editing in
                    if !editing { model.apply() }
                }
            }

            if !model.lastLog.isEmpty {
                Text(model.lastLog)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Button(model.running ? "Stop" : "Start") {
                    if model.running { model.stop() } else { model.start() }
                }
                Spacer()
                Button("Quit") {
                    model.prepareForQuit()
                    NSApp.terminate(nil)
                }
            }
        }
        .padding(14)
        .frame(width: 300)
        .onAppear { model.refresh() }
    }
}

struct LevelBar: View {
    let peak: Double
    let active: Bool

    var body: some View {
        HStack(spacing: 8) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.18))
                    Capsule()
                        .fill(color)
                        .frame(width: geometry.size.width * fraction)
                }
            }
            .frame(height: 5)

            Text(active ? String(format: "%.0f dBFS", peak) : "—")
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 56, alignment: .trailing)
        }
    }

    private var fraction: Double {
        guard active else { return 0 }
        return min(max((peak + 60) / 60, 0), 1)
    }

    private var color: Color {
        if peak > -3 { return .red }
        if peak > -12 { return .yellow }
        return .green
    }
}
