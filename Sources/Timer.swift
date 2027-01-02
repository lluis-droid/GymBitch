import SwiftUI
import AVFoundation
import UserNotifications

enum Sound {
    private static var player: AVAudioPlayer?
    static func play(_ name: String) {
        guard let url = Bundle.main.url(forResource: name + Prefs.sound, withExtension: "wav") else { return }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, options: [.duckOthers])
        try? session.setActive(true)
        player = try? AVAudioPlayer(contentsOf: url)
        player?.volume = 1
        player?.play()
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            if player?.isPlaying != true { try? session.setActive(false, options: .notifyOthersOnDeactivation) }
        }
    }
}

// Un solo reloj para descansos y ejercicios por tiempo, basado en la hora real
final class Clock: ObservableObject {
    @Published var left = 0
    @Published var prep = 0
    private(set) var owner: String?
    private var start = Date(), end = Date()
    private var title = ""
    private var timer: Timer?
    private var started = false
    var onEnd: ((String?) -> Void)?
    var running: Bool { left > 0 }

    func begin(_ seconds: Int, title: String, prep seconds0: Int = 0, owner: String? = nil) {
        stop()
        self.title = title; self.owner = owner; started = false
        start = Date().addingTimeInterval(Double(seconds0))
        end = start.addingTimeInterval(Double(seconds))
        left = seconds; prep = seconds0
        if seconds0 > 0 { Sound.play("tick") }
        schedule(); Live.timer(start, end)
        let t = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in self?.step() }
        RunLoop.main.add(t, forMode: .common); timer = t
        step()
    }

    func add(_ s: Int) { end.addTimeInterval(Double(s)); schedule(); Live.timer(start, end); step() }

    func stop() {
        timer?.invalidate(); timer = nil; left = 0; prep = 0
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["clock"])
        Live.timer(nil, nil)
    }

    private func step() {
        let now = Date()
        let p = max(0, Int(start.timeIntervalSince(now).rounded(.up)))
        if p != prep { prep = p; if p > 0 { Sound.play("tick") } }
        if p > 0 { return }
        if !started { started = true; Sound.play("go") }
        let l = max(0, Int(end.timeIntervalSince(now).rounded(.up)))
        if l == 0 {
            let late = now.timeIntervalSince(end) > 2
            let who = owner
            stop()
            if !late { Sound.play("end"); haptic(.warning) }
            onEnd?(who)
        } else if l != left {
            left = l
            if l <= 3 { Sound.play("tick") }
        }
    }

    private func schedule() {
        let c = UNMutableNotificationContent()
        c.title = L("¡Tiempo!", "Time!", "Tempo!")
        c.body = title + L(": se acabó. Muévase, pues.", ": done. Move it.", ": acabou. Bora.")
        c.sound = UNNotificationSound(named: UNNotificationSoundName("end\(Prefs.sound).wav"))
        let t = UNTimeIntervalNotificationTrigger(timeInterval: max(1, end.timeIntervalSinceNow), repeats: false)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "clock", content: c, trigger: t))
    }
}
