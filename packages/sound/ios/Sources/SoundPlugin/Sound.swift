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

    static func amplitude(fromPeakPower power: Float) -> Int {
        guard power.isFinite else { return 0 }
        let linear = pow(10.0, Double(power) / 20.0)
        let clamped = min(1.0, max(0.0, linear))
        return Int((clamped * maxAmplitude).rounded())
    }

    static func decibels(amplitude: Int) -> Double? {
        guard amplitude > 0 else { return nil }
        let value = 20.0 * log10(Double(amplitude) / referenceAmplitude)
        return value.isFinite ? value : nil
    }
}

@objc public class Sound: NSObject {
    private let notify: (String, [String: Any]) -> Void
    private var recorder: AVAudioRecorder?
    private var timer: Timer?
    private var fileURL: URL?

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

    func start() throws {
        if recorder != nil { return }

        let session = AVAudioSession.sharedInstance()
        guard session.recordPermission == .granted else {
            throw SoundError.permissionDenied
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("sound-meter-\(UUID().uuidString).m4a")
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.low.rawValue
        ]

        do {
            try session.setCategory(.record, mode: .measurement, options: [])
            try session.setActive(true)
            let newRecorder = try AVAudioRecorder(url: url, settings: settings)
            newRecorder.isMeteringEnabled = true
            guard newRecorder.record() else {
                throw SoundError.startFailed("Could not start audio recording.")
            }
            recorder = newRecorder
            fileURL = url
        } catch {
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            try? FileManager.default.removeItem(at: url)
            if let soundError = error as? SoundError {
                throw soundError
            }
            throw SoundError.startFailed(error.localizedDescription)
        }

        let newTimer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        recorder?.stop()
        recorder = nil
        if let url = fileURL {
            try? FileManager.default.removeItem(at: url)
        }
        fileURL = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func removeAll() {
        stop()
    }

    private func tick() {
        guard let recorder = recorder else { return }
        recorder.updateMeters()
        let amplitude = SoundCalculator.amplitude(fromPeakPower: recorder.peakPower(forChannel: 0))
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
