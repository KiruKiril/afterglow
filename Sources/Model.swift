import AppKit
import Observation
import ServiceManagement

enum AutoMode: String, CaseIterable, Identifiable {
    case off, sun, times
    var id: Self { self }
    var title: String {
        switch self {
        case .off: "Manuell"
        case .sun: "Sonne"
        case .times: "Uhrzeit"
        }
    }
}

@MainActor @Observable
final class Model {
    // Einstellungen
    var strength: Double { didSet { store.set(strength, forKey: "strength"); update(animated: false) } }
    var mode: AutoMode { didSet { store.set(mode.rawValue, forKey: "mode"); override = nil; update() } }
    var startMinute: Int { didSet { store.set(startMinute, forKey: "start"); override = nil; update() } }
    var endMinute: Int { didSet { store.set(endMinute, forKey: "end"); override = nil; update() } }
    var softFade: Bool { didSet { store.set(softFade, forKey: "softFade"); update() } }
    private var manualOn: Bool { didSet { store.set(manualOn, forKey: "manualOn") } }

    // Zustand
    private(set) var isOn = false
    private(set) var night: Night?
    private(set) var place: Place?
    private(set) var filterFailed = false
    private(set) var loginError: String?
    private(set) var launchAtLogin = SMAppService.mainApp.status == .enabled
    /// Beim Ziehen am Regler die Wirkung zeigen, auch wenn der Filter gerade aus ist.
    var previewing = false { didSet { if previewing != oldValue { update() } } }

    /// Von Hand umgeschaltet: gilt, bis die laufende bzw. nächste Nacht endet.
    private struct Override { var on: Bool; var until: Date }
    private var override: Override?

    @ObservationIgnored private let store = UserDefaults.standard
    @ObservationIgnored private let filter = DisplayFilter()
    @ObservationIgnored private var shown = 0.0
    @ObservationIgnored private var clock: Timer?
    @ObservationIgnored private var animation: Timer?
    @ObservationIgnored var onChange: () -> Void = {}

    init() {
        store.register(defaults: ["strength": 0.65, "mode": AutoMode.sun.rawValue,
                                  "start": 20 * 60, "end": 7 * 60, "softFade": true, "manualOn": false])
        strength = store.double(forKey: "strength")
        mode = AutoMode(rawValue: store.string(forKey: "mode") ?? "") ?? .sun
        startMinute = store.integer(forKey: "start")
        endMinute = store.integer(forKey: "end")
        softFade = store.bool(forKey: "softFade")
        manualOn = store.bool(forKey: "manualOn")
    }

    func start() {
        place = Place.fromTimeZone()
        let timer = Timer(timeInterval: 15, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        timer.tolerance = 3
        RunLoop.main.add(timer, forMode: .common)
        clock = timer

        observe(NSWorkspace.shared.notificationCenter, NSWorkspace.didWakeNotification)
        observe(NSWorkspace.shared.notificationCenter, NSWorkspace.screensDidWakeNotification)
        observe(.default, NSApplication.didChangeScreenParametersNotification)
        observe(.default, .NSSystemTimeZoneDidChange)
        observe(.default, .NSSystemClockDidChange)
        update()
    }

    func stop() {
        animation?.invalidate()
        clock?.invalidate()
        filter.reset()
    }

    func toggle() {
        let wanted = !isOn
        if mode == .off {
            manualOn = wanted
        } else if let night {
            let scheduled = night.contains(.now)
            override = scheduled == wanted ? nil : Override(on: wanted, until: night.end)
        }
        update()
    }

    var status: String {
        if mode == .off { return isOn ? "Aktiv" : "Aus" }
        guard let night else { return isOn ? "Aktiv" : "Aus" }
        let time = { (d: Date) in d.formatted(date: .omitted, time: .shortened) }
        if isOn { return "Aktiv bis \(time(night.end))" }
        return night.contains(.now) ? "Pausiert bis \(time(night.end))" : "Startet um \(time(night.start))"
    }

    func setLaunchAtLogin(_ on: Bool) {
        loginError = nil
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            loginError = error.localizedDescription
        }
        let status = SMAppService.mainApp.status
        launchAtLogin = status == .enabled
        if on, status == .requiresApproval {
            loginError = "Bitte in den Systemeinstellungen unter „Anmeldeobjekte“ erlauben."
        }
    }

    // MARK: Ablauf

    private func observe(_ center: NotificationCenter, _ name: Notification.Name) {
        center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.place = Place.fromTimeZone()
                self?.tick()
                // Direkt nach dem Aufwachen überschreibt macOS die Tabellen teils noch einmal.
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { MainActor.assumeIsolated { self?.tick() } }
            }
        }
    }

    private func tick() {
        filter.refresh()
        update()
    }

    private func update(animated: Bool = true) {
        let now = Date.now
        if let o = override, now >= o.until { override = nil }

        switch mode {
        case .off: night = nil
        case .sun:
            night = place.flatMap { Schedule.night(at: now, place: $0) }
                ?? Schedule.night(at: now, startMinute: startMinute, endMinute: endMinute)
        case .times: night = Schedule.night(at: now, startMinute: startMinute, endMinute: endMinute)
        }

        let level: Double
        if let night {
            isOn = override?.on ?? night.contains(now)
            level = override.map { $0.on ? 1 : 0 } ?? night.level(at: now, fade: softFade ? 30 * 60 : 0)
        } else {
            isOn = manualOn
            level = manualOn ? 1 : 0
        }
        move(to: (previewing ? 1 : level) * strength, animated: animated)
        onChange()
    }

    /// Umschalten läuft über 0,6 s, damit der Bildschirm nicht springt.
    private func move(to target: Double, animated: Bool) {
        animation?.invalidate()
        animation = nil
        let from = shown
        guard animated, abs(target - from) > 0.01 else { return apply(target) }
        let begin = CACurrentMediaTime()
        let timer = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] timer in
            MainActor.assumeIsolated {
                guard let self else { return timer.invalidate() }
                let t = min(1, (CACurrentMediaTime() - begin) / 0.6)
                self.apply(from + (target - from) * t * t * (3 - 2 * t))
                if t >= 1 { timer.invalidate() }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        animation = timer
    }

    private func apply(_ value: Double) {
        shown = value
        filter.set(strength: value)
        if filterFailed != filter.lastWriteFailed { filterFailed = filter.lastWriteFailed }
    }
}
