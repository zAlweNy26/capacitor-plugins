import AVFoundation
import Foundation

enum SoundError: LocalizedError {
    case permissionDenied
    case startFailed(String)

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Microphone permission not granted."
        case .startFailed(let reason):
            return "Unable to start the sound meter: \(reason)"
        }
    }
}

enum SoundCalculator {
    private static let maxAmplitude = 32767.0
    private static let referenceAmplitude = 2700.0
    private static let defaultIntervalMs = 250
    private static let minIntervalMs = 50
    private static let maxIntervalMs = 5000

    /// Seconds between readings: the requested milliseconds kept between 50 ms and 5 s, else 250 ms.
    static func interval(milliseconds: Int?) -> TimeInterval {
        let value = milliseconds.map { min(maxIntervalMs, max(minIntervalMs, $0)) } ?? defaultIntervalMs
        return TimeInterval(value) / 1000
    }

    /// Largest absolute sample, where 1.0 is full scale.
    static func peak<Samples: Sequence>(of samples: Samples) -> Float where Samples.Element == Float {
        var peak: Float = 0
        for sample in samples {
            let value = abs(sample)
            if value.isFinite && value > peak {
                peak = value
            }
        }
        return peak
    }

    /// Converts a linear peak (1.0 is full scale) to the 0–32767 amplitude scale.
    static func amplitude(fromLinearPeak peak: Float) -> Int {
        guard peak.isFinite else { return 0 }
        let clamped = min(1.0, max(0.0, Double(peak)))
        return Int((clamped * maxAmplitude).rounded())
    }

    static func decibels(amplitude: Int) -> Double? {
        guard amplitude > 0 else { return nil }
        let value = 20.0 * log10(Double(amplitude) / referenceAmplitude)
        return value.isFinite ? value : nil
    }
}

@objc public class Sound: NSObject {
    // About 21 ms at 48 kHz, so even a 50 ms tick sees fresh samples. iOS treats it as a hint.
    private static let tapBufferSize: AVAudioFrameCount = 1024

    private let notify: (String, [String: Any]) -> Void
    private var engine: AVAudioEngine?
    private var timer: Timer?
    private var configurationObserver: NSObjectProtocol?

    // Highest sample since the last tick. Written on the audio thread, read on the main thread.
    private let peakLock = NSLock()
    private var peak: Float = 0

    init(notify: @escaping (String, [String: Any]) -> Void) {
        self.notify = notify
        super.init()
    }

    func getPermissions() -> [String: Any] {
        return ["microphone": Sound.permissionState(from: AVAudioSession.sharedInstance().recordPermission)]
    }

    func requestPermissions(_ completion: @escaping ([String: Any]) -> Void) {
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] _ in
            DispatchQueue.main.async {
                completion(self?.getPermissions() ?? ["microphone": "denied"])
            }
        }
    }

    func start(interval: TimeInterval) throws {
        if engine != nil { return }

        let session = AVAudioSession.sharedInstance()
        guard session.recordPermission == .granted else {
            throw SoundError.permissionDenied
        }

        let newEngine = AVAudioEngine()

        do {
            try session.setCategory(.record, mode: .measurement, options: [])
            try session.setActive(true)
            try startTap(on: newEngine)
        } catch {
            newEngine.inputNode.removeTap(onBus: 0)
            newEngine.stop()
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            if let soundError = error as? SoundError {
                throw soundError
            }
            throw SoundError.startFailed(error.localizedDescription)
        }

        engine = newEngine
        takePeak()

        // A route change, such as plugging in headphones, stops the engine.
        configurationObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: newEngine,
            queue: .main
        ) { [weak self] _ in
            self?.restart()
        }

        let newTimer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        if let observer = configurationObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        configurationObserver = nil
        if let current = engine {
            current.inputNode.removeTap(onBus: 0)
            current.stop()
        }
        engine = nil
        takePeak()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func removeAll() {
        stop()
    }

    /// Reads the microphone into memory and keeps only the peak. Nothing is written to disk.
    private func startTap(on engine: AVAudioEngine) throws {
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            throw SoundError.startFailed("No microphone input is available.")
        }

        input.installTap(onBus: 0, bufferSize: Sound.tapBufferSize, format: format) { [weak self] buffer, _ in
            guard let channel = buffer.floatChannelData?[0] else { return }
            let samples = UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength))
            self?.record(peak: SoundCalculator.peak(of: samples))
        }
        engine.prepare()
        try engine.start()
    }

    private func restart() {
        guard let current = engine else { return }
        current.inputNode.removeTap(onBus: 0)
        current.stop()
        do {
            try startTap(on: current)
        } catch {
            stop()
        }
    }

    private func record(peak value: Float) {
        peakLock.lock()
        if value > peak {
            peak = value
        }
        peakLock.unlock()
    }

    @discardableResult
    private func takePeak() -> Float {
        peakLock.lock()
        let value = peak
        peak = 0
        peakLock.unlock()
        return value
    }

    private func tick() {
        guard engine != nil else { return }
        let amplitude = SoundCalculator.amplitude(fromLinearPeak: takePeak())
        guard let decibels = SoundCalculator.decibels(amplitude: amplitude) else { return }
        notify("soundLevel", [
            "amplitude": amplitude,
            "decibels": decibels,
            "timestamp": Int64(Date().timeIntervalSince1970 * 1000)
        ])
    }

    static func permissionState(from permission: AVAudioSession.RecordPermission) -> String {
        switch permission {
        case .granted:
            return "granted"
        case .denied:
            return "denied"
        case .undetermined:
            return "prompt"
        @unknown default:
            return "prompt"
        }
    }
}
