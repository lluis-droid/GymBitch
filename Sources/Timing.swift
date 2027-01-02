import AVFoundation
import SwiftUI
import UserNotifications
import ActivityKit

enum SoundTheme: String, Codable, CaseIterable, Identifiable {
    case classic, bell, digital, whistle
    var id: String { rawValue }
}

private func tone(_ f: Double, _ dur: Double, harm: [Double] = [1], decay: Double = 3) -> [Double] {
    let rate = 44100.0
    let n = Int(dur * rate)
    return (0..<n).map { i in
        let t = Double(i) / rate
        let env = min(1, t / 0.004) * exp(-decay * t / dur)
        var v = 0.0
        for (k, h) in harm.enumerated() { v += sin(2 * Double.pi * f * h * t) / Double(k + 1) }
        return v * env
    }
}
private func gap(_ s: Double) -> [Double] { Array(repeating: 0, count: Int(s * 44100)) }
private func mix(_ parts: [[Double]]) -> [Int16] {
    let all = parts.flatMap { $0 }
    let peak = max(0.001, all.map { abs($0) }.max() ?? 1)
    return all.map { Int16(max(-1, min(1, $0 / peak * 0.98)) * 32767) }
}
private func wav(_ samples: [Int16]) -> Data {
    var d = Data()
    func u32(_ v: UInt32) { var x = v.littleEndian; d.append(Data(bytes: &x, count: 4)) }
    func u16(_ v: UInt16) { var x = v.littleEndian; d.append(Data(bytes: &x, count: 2)) }
    d.append("RIFF".data(using: .ascii)!); u32(UInt32(36 + samples.count * 2))
    d.append("WAVEfmt ".data(using: .ascii)!); u32(16); u16(1); u16(1); u32(44100); u32(88200); u16(2); u16(16)
    d.append("data".data(using: .ascii)!); u32(UInt32(samples.count * 2))
    samples.withUnsafeBufferPointer { d.append(Data(buffer: $0)) }
    return d
}

extension SoundTheme {
    private var bellH: [Double] { [1, 2.76, 5.4] }
    var tick: Data {
        switch self {
        case .classic: return wav(mix([tone(1000, 0.2, decay: 3)]))
        case .bell: return wav(mix([tone(880, 0.4, harm: bellH, decay: 5)]))
        case .digital: return wav(mix([tone(1400, 0.14, harm: [1, 3, 5], decay: 2)]))
        case .whistle: return wav(mix([tone(2400, 0.22, decay: 2)]))
        }
    }
    var start: Data {
        switch self {
        case .classic: return wav(mix([tone(700, 0.14, decay: 2), gap(0.04), tone(1100, 0.24, decay: 2.5)]))
        case .bell: return wav(mix([tone(660, 0.6, harm: bellH, decay: 4)]))
        case .digital: return wav(mix([tone(1200, 0.09, harm: [1, 3, 5], decay: 1), gap(0.05), tone(1600, 0.14, harm: [1, 3, 5], decay: 1)]))
        case .whistle: return wav(mix([tone(2200, 0.3, decay: 1.5)]))
        }
    }
    var end: Data {
        switch self {
        case .classic: return wav(mix([tone(880, 0.2, decay: 2), gap(0.03), tone(1100, 0.2, decay: 2), gap(0.03), tone(1320, 0.55, decay: 3)]))
        case .bell: return wav(mix([tone(1046, 0.5, harm: bellH, decay: 4), tone(784, 0.8, harm: bellH, decay: 4)]))
        case .digital: return wav(mix([tone(1600, 0.13, harm: [1, 3, 5], decay: 1), gap(0.06), tone(1600, 0.13, harm: [1, 3, 5], decay: 1), gap(0.06), tone(1600, 0.3, harm: [1, 3, 5], decay: 1)]))
        case .whistle: return wav(mix([tone(2200, 0.22, decay: 1.5), gap(0.05), tone(2200, 0.6, decay: 1.5)]))
        }
    }
}

final class SoundEngine: NSObject, AVAudioPlayerDelegate {
    static let shared = SoundEngine()
    private var players: [AVAudioPlayer] = []
    private var keepAlive: AVAudioPlayer?

    private func make(_ data: Data) -> AVAudioPlayer? {
        guard let p = try? AVAudioPlayer(data: data) else { return nil }
        p.volume = 1; p.delegate = self; p.prepareToPlay(); return p
    }
    private func activate() {
        let a = AVAudioSession.sharedInstance()
        try? a.setCategory(.playback, mode: .default, options: [.duckOthers])
        try? a.setActive(true)
    }
    private func deactivate() { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }

    func play(_ data: Data) {
        activate()
        if let p = make(data) { players.append(p); p.play() }
    }

    /// Programa inicio, cuenta regresiva y final. Suena también con la pantalla bloqueada.
    func run(seconds: Int, theme: SoundTheme, countdown: Int, startSound: Bool) {
        activate()
        keepAlive?.stop()
        guard let k = make(wav([Int16](repeating: 0, count: 44100))) else { return }
        k.numberOfLoops = seconds + 3
        k.play()
        keepAlive = k
        let base = k.deviceCurrentTime + 0.1
        func add(_ d: Data, at t: Double) { if let p = make(d) { players.append(p); p.play(atTime: base + t) } }
        if startSound { add(theme.start, at: 0) }
        let n = min(countdown, seconds - 1)
        if n >= 1 { for i in 1...n { add(theme.tick, at: Double(seconds - i)) } }
        add(theme.end, at: Double(seconds))
    }

    func stop() {
        players.forEach { $0.stop() }
        players.removeAll()
        keepAlive?.stop(); keepAlive = nil
        deactivate()
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        if player === keepAlive { keepAlive = nil; players.removeAll(); deactivate() }
        else if keepAlive == nil && !players.contains(where: { $0.isPlaying }) { deactivate() }
    }
}

final class TimerModel: ObservableObject {
    enum Kind: Equatable { case rest, exercise(String) }
    @Published var kind: Kind?
    @Published var remaining: Double = 0
    private(set) var end: Date?
    var onFinish: ((Kind) -> Void)?
    private var ticker: Timer?
    private var beat = -1
    private var cd = 3
    private var haptics = true

    func start(_ k: Kind, seconds: Int, settings s: Settings, note: String) {
        if kind != nil { cancel() }
        cd = s.countdown; haptics = s.haptics; beat = -1
        kind = k; end = Date().addingTimeInterval(Double(seconds)); remaining = Double(seconds)
        if s.sounds { SoundEngine.shared.run(seconds: seconds, theme: s.theme, countdown: s.countdown, startSound: s.startSound && k != .rest) }
        let c = UNMutableNotificationContent()
        c.title = "Mi rutina"; c.body = note
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "timer-end", content: c, trigger: UNTimeIntervalNotificationTrigger(timeInterval: Double(max(1, seconds)), repeats: false)))
        let t = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        ticker = t
    }

    func tick() {
        guard let end = end, let k = kind else { return }
        remaining = max(0, end.timeIntervalSinceNow)
        let sec = Int(ceil(remaining))
        if sec != beat {
            beat = sec
            if haptics && sec >= 1 && sec <= cd { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
        }
        if remaining <= 0 {
            ticker?.invalidate(); ticker = nil; self.end = nil; kind = nil
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["timer-end"])
            if haptics { haptic(.success) }
            onFinish?(k)
        }
    }

    func cancel() {
        ticker?.invalidate(); ticker = nil; end = nil; kind = nil; remaining = 0
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["timer-end"])
        SoundEngine.shared.stop()
    }
}

final class LiveManager {
    static let shared = LiveManager()
    private var activity: Activity<WorkoutAttributes>?

    func start(dayTitle: String, state: WorkoutAttributes.ContentState) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        end()
        activity = try? Activity.request(attributes: WorkoutAttributes(dayTitle: dayTitle), content: ActivityContent(state: state, staleDate: nil), pushType: nil)
    }
    func update(_ state: WorkoutAttributes.ContentState) {
        guard let a = activity else { return }
        Task { await a.update(ActivityContent(state: state, staleDate: nil)) }
    }
    func end() {
        guard let a = activity else { return }
        activity = nil
        Task { await a.end(nil, dismissalPolicy: .immediate) }
    }
}
