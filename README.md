# Afterglow

A small menu bar app for Mac that takes the blue light out of your screen in the evening. Adjustable from slightly warm to pure red, automatic after sunset.

<img src="docs/afterglow.png" width="320" alt="The Afterglow panel with strength slider and automatic mode">

## Download

**[Download Afterglow.dmg](https://github.com/KiruKiril/afterglow/releases/latest/download/Afterglow.dmg)** (macOS 14 or later)

1. Open the DMG and drag Afterglow into the Applications folder.
2. Open Afterglow. macOS blocks the first launch because the app isn't notarized by Apple. Close the message.
3. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway** next to Afterglow.

You only need step 3 once. If you'd rather not trust the prebuilt app, you can build it yourself (see below).

## How to use it

- **Click** the sun in the menu bar to open the panel, **right-click** to toggle the filter.
- **Strength:** "Red Only" turns the blue and green channels off completely.
- **Automatic:** sunset to sunrise, your own schedule, or manual. Sun times are estimated from your time zone, without location access.
- Icon hidden behind the notch? Open Afterglow again and the panel appears.

Afterglow never connects to the internet and collects no data.

## Known limits

- Tested on a MacBook with Apple silicon and macOS 27. Intel Macs and older macOS versions are untested.
- The filter may not work on monitors connected through DisplayLink docks.
- On some newer Macs (M5 Pro, M5 Max, MacBook Neo), macOS reportedly ignores color filters like this one.
- Turn Night Shift off, otherwise both effects add up.

## Build it yourself

Requires Xcode 26 or later.

```bash
./build.sh        # builds build/Afterglow.app and build/Afterglow.dmg
./build.sh test   # runs the tests
```
