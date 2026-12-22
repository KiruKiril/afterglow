# Abendrot

Eine kleine Menüleisten-App für den Mac, die abends das Blaulicht aus dem Bildschirm nimmt. Stufenlos von leicht warm bis reines Rot, automatisch nach Sonnenuntergang.

<img src="docs/abendrot.png" width="320" alt="Das Fenster von Abendrot mit Stärkeregler und Automatik">

## Herunterladen

**[Abendrot.dmg herunterladen](https://github.com/KiruKiril/abendrot/releases/latest/download/Abendrot.dmg)** (ab macOS 14)

1. Die DMG öffnen und Abendrot in den Ordner „Programme“ ziehen.
2. Abendrot öffnen. macOS blockiert den ersten Start, weil die App nicht von Apple beglaubigt ist. Die Meldung schließen.
3. **Systemeinstellungen → Datenschutz & Sicherheit** öffnen, nach unten scrollen und bei Abendrot auf **Dennoch öffnen** klicken.

Schritt 3 ist nur beim ersten Mal nötig. Wer der fertigen App nicht vertraut, kann sie unten selbst bauen.

## Bedienung

- **Klick** auf die Sonne in der Menüleiste öffnet das Fenster, **Rechtsklick** schaltet den Filter um.
- **Stärke:** Bei „Nur Rot“ sind der blaue und der grüne Kanal ganz aus.
- **Automatik:** Sonnenuntergang bis Sonnenaufgang, eigene Uhrzeiten oder manuell. Die Sonnenzeiten werden aus der Zeitzone geschätzt, ohne Ortungsfreigabe.
- Symbol hinter der Notch verschwunden? Abendrot noch einmal öffnen, dann erscheint das Fenster.

Abendrot geht nicht ins Internet und sammelt keine Daten.

## Bekannte Grenzen

- Getestet auf einem MacBook mit Apple-Chip und macOS 27. Intel-Macs und ältere macOS-Versionen sind ungetestet.
- An Monitoren über DisplayLink-Docks wirkt der Filter eventuell nicht.
- Für einige neuere Macs (M5 Pro, M5 Max, MacBook Neo) gibt es Berichte, dass macOS solche Farbfilter ignoriert.
- Night Shift am besten ausschalten, sonst addieren sich beide Effekte.

## Selbst bauen

Braucht Xcode 26 oder neuer.

```bash
./build.sh        # baut build/Abendrot.app und build/Abendrot.dmg
./build.sh test   # führt die Tests aus
```
