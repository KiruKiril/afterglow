import Foundation
var failed = 0
func check(_ name: String, _ ok: Bool) { print(ok ? "ok  " : "FAIL", name); if !ok { failed += 1 } }
var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "Europe/Zurich")!
func d(_ day: Int, _ h: Int, _ m: Int, month: Int = 12) -> Date { cal.date(from: DateComponents(year: 2026, month: month, day: day, hour: h, minute: m))! }
func near(_ a: Date?, _ b: Date, _ min: Double = 4) -> Bool { a.map { abs($0.timeIntervalSince(b)) <= min * 60 } ?? false }

let off = ChannelGains(strength: 0), full = ChannelGains(strength: 1)
check("0 % neutral", off.green == 1 && off.blue == 1)
check("100 % nur Rot", full.green == 0 && full.blue == 0)
check("monoton", (1...100).allSatisfy { let a = ChannelGains(strength: Double($0 - 1) / 100), b = ChannelGains(strength: Double($0) / 100); return b.blue <= a.blue && b.green <= a.green })

let zh = Place.fromTimeZone(cal.timeZone)
check("Zeitzone → Zürich", zh.map { abs($0.latitude - 47.38) < 0.05 && abs($0.longitude - 8.53) < 0.05 } ?? false)
check("Vorzeichen/Sekunden", Place.coordinates("+404251-0740023").map { abs($0.0 - 40.714) < 0.01 && abs($0.1 + 74.006) < 0.01 } ?? false)
let n = Schedule.night(at: d(22, 22, 0), place: zh!, calendar: cal)
print("     Nacht:", n!.start.formatted(.dateTime.hour().minute()), "–", n!.end.formatted(.dateTime.hour().minute()))
check("Dez. Untergang ~16:38", near(n?.start, d(22, 16, 38)))
check("Dez. Aufgang ~08:11", near(n?.end, d(23, 8, 11)))
check("Juni Untergang ~21:26", near(Schedule.night(at: d(21, 12, 0, month: 6), place: zh!, calendar: cal)?.start, d(21, 21, 26, month: 6)))
check("3 Uhr gehört zur Vornacht", Schedule.night(at: d(23, 3, 0), place: zh!, calendar: cal) == n)
check("Polarnacht → nil", Schedule.night(at: d(22, 12, 0), place: Place(latitude: 78, longitude: 15, name: ""), calendar: cal) == nil)

let t = Schedule.night(at: d(22, 23, 0), startMinute: 1200, endMinute: 420, calendar: cal)
check("20–7 über Mitternacht", t == Night(start: d(22, 20, 0), end: d(23, 7, 0)))
check("0–6 am selben Tag", Schedule.night(at: d(22, 3, 0), startMinute: 0, endMinute: 360, calendar: cal) == Night(start: d(22, 0, 0), end: d(22, 6, 0)))
check("mittags → nächste Nacht", Schedule.night(at: d(22, 12, 0), startMinute: 1200, endMinute: 420, calendar: cal).start == d(22, 20, 0))
check("Überblenden halb", abs(t.level(at: d(22, 20, 15), fade: 1800) - 0.5) < 1e-9 && abs(t.level(at: d(23, 6, 45), fade: 1800) - 0.5) < 1e-9)
check("nachts voll, tags aus", t.level(at: d(22, 23, 0), fade: 1800) == 1 && t.level(at: d(23, 7, 0), fade: 1800) == 0)
exit(failed == 0 ? 0 : 1)
