# Sky Dash

Endless runner: a scarf-wearing fox, double jump, slide, drones, coins and parallax sunrise.

**Genre:** Arcade / Runner · **Platform:** Web (offline) + Android

## Download for Android

Install the latest APK: [sky-dash-v1.0.0.apk](https://github.com/explorefaith/sky-dash/releases/latest/download/sky-dash-v1.0.0.apk)

Or open the [latest release](https://github.com/explorefaith/sky-dash/releases/latest) to grab the APK directly.

- Minimum Android version: 7.0 (API 24)
- Package name: `com.explorefaith.skydash`
- Fully offline — the app requests no Android permissions, not even internet access.
- Scores and settings are stored locally on the device.

## Play in a browser

Open `index.html` directly in any modern browser — no server, build step or network needed.

## Controls

Space / ↑ / tap jump (tap again to double jump) · ↓ / swipe down slide · P pause · R restart

## Repository layout

| Path | What it is |
| --- | --- |
| `index.html` | The complete game (HTML + CSS + JS, zero external dependencies) |
| `logo.svg`, `logo.png` | Game logo / launcher icon source |
| `android/` | Minimal native Android WebView wrapper (no Gradle, no third-party libraries) |
| `.github/workflows/` | CI that rebuilds the APK for tagged releases |

## Build the APK yourself

Requirements: JDK 17+ and the Android SDK (build-tools 35.0.0, platform android-35).

```bash
./android/build.sh
```

The script compiles resources with `aapt2`, Java with `javac`, dexes with `d8`, and signs with the
standard debug keystore by default. For a custom signing key:

```bash
KEYSTORE=/path/to/key.jks KEY_ALIAS=mykey KEYSTORE_PASSWORD=secret KEY_PASSWORD=secret ./android/build.sh
```

The APK is written to `android/build/sky-dash-v1.0.0.apk`.

## License

Personal project — free to play and share.
