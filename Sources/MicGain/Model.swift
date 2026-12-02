import Foundation
import Combine
import CoreAudio
import MicGainCore

@MainActor
final class Model: ObservableObject {
    @Published private(set) var devices: [AudioDevice] = []
    @Published private(set) var running = false
    @Published private(set) var peakDB: Double = -90
    @Published private(set) var outputIndex: Int?
    @Published private(set) var inputName: String
    @Published var status = "Starting…"
    @Published var lastLog = ""

    @Published var enabled: Bool {
        didSet { persist() }
    }
    @Published var inputUID: String {
        didSet { persist() }
    }
    @Published var gain: Double {
        didSet { persist() }
    }

    private let defaults: UserDefaults
    private var process: Process?
    private var stderrHandle: FileHandle?
    private var stdoutHandle: FileHandle?
    private var stopping = false
    private var failures = 0
    private var startedAt = Date()
    private var retry: DispatchWorkItem?
    private var deviceListener: AudioObjectPropertyListenerBlock?

    var inputDevices: [AudioDevice] { AudioDevices.selectable(from: devices) }

    var selectedInput: AudioDevice? {
        InputSelection.resolve(savedUID: inputUID, savedName: inputName, from: inputDevices)
    }

    var inputLabel: String {
        selectedInput?.name ?? (inputName.isEmpty ? "Microphone" : inputName)
    }

    var outputLabel: String {
        outputIndex.map { "→ BlackHole (\($0))" } ?? "→ BlackHole"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let settings = Settings(defaults: defaults)
        inputUID = settings.inputUID
        inputName = settings.inputName
        gain = settings.gain
        enabled = settings.enabled
        installCleanup()
        listenForDeviceChanges()
        status = enabled ? "Starting…" : "Stopped"
        if enabled {
            launch()
        } else {
            refresh()
        }
    }

    private func persist() {
        Settings(inputUID: inputUID, inputName: inputName, gain: gain, enabled: enabled)
            .save(to: defaults)
    }

    private func listenForDeviceChanges() {
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor in self?.refresh() }
        }
        deviceListener = block
        AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject), &addr, DispatchQueue.main, block)
    }

    /// Re-enumerates devices and keeps the saved choice in sync. A missing
    /// microphone is left selected (so it comes back on its own); a device whose
    /// UID changed but whose name is unique is adopted and re-saved.
    func refresh() {
        devices = AudioDevices.all()
        if inputUID.isEmpty, let first = inputDevices.first {
            inputUID = first.uid
        } else if let resolved = selectedInput, resolved.uid != inputUID {
            // Same device, new UID (USB port change): adopt it silently.
            inputUID = resolved.uid
        }
        if let selected = selectedInput, selected.name != inputName {
            inputName = selected.name
            persist()
        }
    }

    /// Persisted on every change; the pipeline is rebuilt because ffmpeg
    /// cannot retune volume live.
    func apply() {
        if running { restart() }
    }

    /// User pressed Start.
    func start() {
        enabled = true
        launch()
    }

    /// User pressed Stop: the "off" state is remembered across launches.
    func stop() {
        enabled = false
        teardown()
        status = "Stopped"
    }

    /// App is quitting; keep the user's on/off intent for next launch.
    func prepareForQuit() {
        teardown()
    }

    private func launch(resetFailures: Bool = true) {
        guard process == nil else { return }
        refresh()
        if resetFailures { failures = 0 }

        guard let input = selectedInput else {
            status = "Mic disconnected"
            lastLog = "\(inputLabel) is not connected."
            scheduleRetry(after: 3)
            return
        }
        guard let ffmpeg = Self.ffmpegURL else {
            status = "ffmpeg missing"
            lastLog = "Install ffmpeg: brew install ffmpeg"
            return
        }
        guard let index = Self.outputIndex(named: Pipeline.outputName, ffmpeg: ffmpeg) else {
            status = "BlackHole missing"
            lastLog = "Install BlackHole 2ch: brew install --cask blackhole-2ch"
            return
        }
        outputIndex = index

        let p = Process()
        p.executableURL = ffmpeg
        p.arguments = Pipeline.arguments(inputUID: input.uid, gain: gain, outputIndex: index)

        let errors = Pipe()
        p.standardError = errors
        stderrHandle = errors.fileHandleForReading
        stderrHandle?.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else {
                handle.readabilityHandler = nil
                return
            }
            let line = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else { return }
            Task { @MainActor in self?.lastLog = line }
        }

        let meter = Pipe()
        p.standardOutput = meter
        stdoutHandle = meter.fileHandleForReading
        let lines = LineBuffer()
        stdoutHandle?.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty else {
                handle.readabilityHandler = nil
                return
            }
            for line in lines.take(data) {
                guard let marker = line.range(of: "Peak_level=") else { continue }
                let raw = String(line[marker.upperBound...])
                let value = raw == "-inf" ? -90 : (Double(raw) ?? -90)
                Task { @MainActor in self?.peakDB = value }
            }
        }

        stopping = false
        p.terminationHandler = { [weak self] proc in
            Task { @MainActor in self?.died(proc) }
        }

        do {
            try p.run()
        } catch {
            status = "Failed to start"
            lastLog = error.localizedDescription
            return
        }

        process = p
        trackChild(p.processIdentifier)
        startedAt = Date()
        running = true
        peakDB = -90
        status = "Live"
        lastLog = ""
    }

    private func restart() {
        teardown()
        launch(resetFailures: false)
    }

    private func teardown() {
        stopping = true
        retry?.cancel()
        retry = nil
        stderrHandle?.readabilityHandler = nil
        stdoutHandle?.readabilityHandler = nil
        stderrHandle = nil
        stdoutHandle = nil
        process?.terminate()
        process = nil
        trackChild(0)
        running = false
        peakDB = -90
        outputIndex = nil
    }

    private func died(_ proc: Process) {
        guard process === proc else { return }
        process = nil
        trackChild(0)
        running = false
        peakDB = -90
        stderrHandle?.readabilityHandler = nil
        stdoutHandle?.readabilityHandler = nil
        stderrHandle = nil
        stdoutHandle = nil
        let outcome = Lifecycle.afterExit(
            currentFailures: failures,
            elapsed: Date().timeIntervalSince(startedAt),
            exitedCleanly: proc.terminationStatus == 0 && proc.terminationReason != .uncaughtSignal,
            stopping: stopping)
        failures = outcome.failures

        switch outcome.step {
        case .idle:
            return
        case .giveUp:
            status = "Stopped (error)"
        case .retry(let delay):
            status = "Reconnecting…"
            scheduleRetry(after: delay)
        }
    }

    private func scheduleRetry(after seconds: Double) {
        retry?.cancel()
        let item = DispatchWorkItem { [weak self] in
            guard let self, self.enabled, !self.running, self.process == nil else { return }
            self.launch(resetFailures: false)
        }
        retry = item
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: item)
    }

    // MARK: - Toolchain

    static var ffmpegURL: URL? {
        if let path = ProcessInfo.processInfo.environment["PATH"] {
            for dir in path.split(separator: ":") {
                let candidate = URL(fileURLWithPath: String(dir)).appendingPathComponent("ffmpeg")
                if FileManager.default.isExecutableFile(atPath: candidate.path) { return candidate }
            }
        }
        for path in ["/opt/homebrew/bin/ffmpeg", "/usr/local/bin/ffmpeg"] {
            if FileManager.default.isExecutableFile(atPath: path) {
                return URL(fileURLWithPath: path)
            }
        }
        return nil
    }

    /// Asked from ffmpeg itself, so the index is right even if CoreAudio
    /// enumeration order ever differs. Uses a silent source, so no beep.
    static func outputIndex(named name: String, ffmpeg: URL) -> Int? {
        let p = Process()
        p.executableURL = ffmpeg
        p.arguments = ["-hide_banner",
                       "-f", "lavfi", "-i", "anullsrc=r=\(Pipeline.sampleRate):cl=mono",
                       "-t", "0.05",
                       "-f", "audiotoolbox", "-list_devices", "true", "-"]
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = pipe
        do { try p.run() } catch { return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()

        guard let text = String(data: data, encoding: .utf8) else { return nil }
        return Pipeline.parseOutputIndex(fromListing: text, name: name)
    }
}
