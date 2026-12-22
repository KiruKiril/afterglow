import AppKit

/// Schreibt den Rotfilter in die Farbtabellen aller Displays.
/// macOS setzt die Tabellen von selbst zurück, sobald der Prozess endet, auch bei einem Absturz.
@MainActor
final class DisplayFilter {
    private struct Table { var red, green, blue: [CGGammaValue] }
    private var base: [CGDirectDisplayID: Table] = [:]
    private var strength = 0.0
    private(set) var lastWriteFailed = false

    init() { captureBase() }

    func set(strength new: Double) {
        guard new != strength else { return }
        strength = new
        write()
    }

    /// Nach Aufwachen o. Ä.: macOS kann die Tabellen verworfen haben.
    func refresh() {
        if Set(Self.displays()) != Set(base.keys) { captureBase() }
        if strength > 0 { write() }
    }

    func reset() {
        strength = 0
        CGDisplayRestoreColorSyncSettings()
    }

    private func captureBase() {
        CGDisplayRestoreColorSyncSettings()
        base = [:]
        for id in Self.displays() {
            let capacity = CGDisplayGammaTableCapacity(id)
            guard capacity > 0 else { continue }
            var r = [CGGammaValue](repeating: 0, count: Int(capacity)), g = r, b = r
            var count: UInt32 = 0
            guard CGGetDisplayTransferByTable(id, capacity, &r, &g, &b, &count) == .success, count > 1 else { continue }
            let n = Int(count)
            base[id] = Table(red: Array(r.prefix(n)), green: Array(g.prefix(n)), blue: Array(b.prefix(n)))
        }
    }

    private func write() {
        let gains = ChannelGains(strength: strength)
        lastWriteFailed = base.isEmpty
        for (id, t) in base {
            let g = t.green.map { $0 * CGGammaValue(gains.green) }
            let b = t.blue.map { $0 * CGGammaValue(gains.blue) }
            if CGSetDisplayTransferByTable(id, UInt32(t.red.count), t.red, g, b) != .success { lastWriteFailed = true }
        }
    }

    private static func displays() -> [CGDirectDisplayID] {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(16, &ids, &count) == .success else { return [] }
        return Array(ids.prefix(Int(count)))
    }
}
