import Foundation

/// How much of each color channel passes at a given filter strength.
struct ChannelGains: Equatable {
    var green: Double
    var blue: Double

    /// `strength` 0 = neutral, 1 = pure red. Blue drops out first, green later.
    init(strength: Double) {
        let s = min(max(strength, 0), 1)
        blue = pow(max(0, 1 - s / 0.8), 1.4)
        green = 1 - pow(s, 1.5)
    }

    /// How much the blue channel is dimmed (gamma value converted to light output).
    var blueReduction: Double { 1 - pow(blue, 2.2) }
}

struct Night: Equatable {
    var start: Date
    var end: Date

    func contains(_ date: Date) -> Bool { date >= start && date < end }

    /// 0…1: fades in after `start` and back out before `end`.
    func level(at date: Date, fade: TimeInterval) -> Double {
        guard contains(date) else { return 0 }
        let f = min(fade, end.timeIntervalSince(start) / 2)
        guard f > 0 else { return 1 }
        return min(1, date.timeIntervalSince(start) / f, end.timeIntervalSince(date) / f)
    }
}

enum Schedule {
    /// Current or next night with fixed times (minutes since midnight).
    static func night(at now: Date, startMinute: Int, endMinute: Int, calendar: Calendar = .current) -> Night {
        pick(at: now, calendar: calendar) { day in
            let next = calendar.date(byAdding: .day, value: 1, to: day)!
            return Night(start: time(startMinute, on: day, calendar),
                         end: time(endMinute, on: endMinute > startMinute ? day : next, calendar))
        }!
    }

    /// Current or next night from sunset to sunrise. `nil` during polar day or night.
    static func night(at now: Date, place: Place, calendar: Calendar = .current) -> Night? {
        pick(at: now, calendar: calendar) { day in
            let next = calendar.date(byAdding: .day, value: 1, to: day)!
            guard let set = Sun.event(.set, on: day, place: place, calendar: calendar),
                  let rise = Sun.event(.rise, on: next, place: place, calendar: calendar) else { return nil }
            return Night(start: set, end: rise)
        }
    }

    private static func pick(at now: Date, calendar: Calendar, _ make: (Date) -> Night?) -> Night? {
        let today = calendar.startOfDay(for: now)
        for offset in -1...2 {
            if let n = make(calendar.date(byAdding: .day, value: offset, to: today)!), n.end > now { return n }
        }
        return nil
    }

    private static func time(_ minute: Int, on day: Date, _ calendar: Calendar) -> Date {
        calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: day)!
    }
}

/// Approximate location from the time zone. Needs no location permission.
struct Place: Equatable {
    var latitude: Double
    var longitude: Double
    var name: String

    static func fromTimeZone(_ zone: TimeZone = .current) -> Place? {
        guard let table = try? String(contentsOfFile: "/usr/share/zoneinfo/zone.tab", encoding: .utf8) else { return nil }
        for line in table.split(separator: "\n") where !line.hasPrefix("#") {
            let cols = line.split(separator: "\t")
            guard cols.count >= 3, cols[2] == zone.identifier, let c = coordinates(String(cols[1])) else { continue }
            let city = zone.identifier.split(separator: "/").last.map(String.init) ?? zone.identifier
            return Place(latitude: c.0, longitude: c.1, name: city.replacingOccurrences(of: "_", with: " "))
        }
        return nil
    }

    /// ISO 6709, e.g. "+4723+00832" or "+404251-0740023".
    static func coordinates(_ s: String) -> (Double, Double)? {
        guard let split = s.dropFirst().firstIndex(where: { $0 == "+" || $0 == "-" }) else { return nil }
        func parse(_ part: Substring, degreeDigits: Int) -> Double? {
            let digits = part.dropFirst()
            guard let d = Double(digits.prefix(degreeDigits)),
                  let m = Double(digits.dropFirst(degreeDigits).prefix(2)) else { return nil }
            let sec = Double(digits.dropFirst(degreeDigits + 2)) ?? 0
            return (part.first == "-" ? -1 : 1) * (d + m / 60 + sec / 3600)
        }
        guard let lat = parse(s[..<split], degreeDigits: 2), let lon = parse(s[split...], degreeDigits: 3) else { return nil }
        return (lat, lon)
    }
}

enum Sun {
    enum Event { case rise, set }

    /// Sunrise and sunset using the NOAA approximation, accurate to a minute or two.
    static func event(_ event: Event, on day: Date, place: Place, calendar: Calendar) -> Date? {
        let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day)!
        let c = calendar.dateComponents([.year, .month, .day], from: noon)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let midnight = utc.date(from: c)!
        let n = Double(utc.ordinality(of: .day, in: .year, for: midnight)!)
        let rad = Double.pi / 180
        let g = 2 * Double.pi / 365 * (n - 1)
        let eqTime = 229.18 * (0.000075 + 0.001868 * cos(g) - 0.032077 * sin(g) - 0.014615 * cos(2 * g) - 0.040849 * sin(2 * g))
        let decl = 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g) - 0.006758 * cos(2 * g)
            + 0.000907 * sin(2 * g) - 0.002697 * cos(3 * g) + 0.00148 * sin(3 * g)
        let lat = place.latitude * rad
        let x = cos(90.833 * rad) / (cos(lat) * cos(decl)) - tan(lat) * tan(decl)
        guard abs(x) <= 1 else { return nil }
        let hour = acos(x) / rad
        let minutes = 720 - 4 * (place.longitude + (event == .rise ? hour : -hour)) - eqTime
        return midnight.addingTimeInterval(minutes * 60)
    }
}
