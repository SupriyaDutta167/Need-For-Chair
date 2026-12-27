# NEED FOR CHAIRS
> *"YOUR CAREER IS ON THE LINE. YOUR CHAIR IS YOUR RIDE."*

High-end 3D office-chair arcade racing game built with **Godot 4.8 (GDScript)** for **Android** (Landscape, Offline-First Career & Arcade Modes).

---

## Features Implemented
- **4 Chair Tiers & Full Garage (`scenes/garage/Garage.tscn`)**:
  - **Intern Chair**, **Developer Chair**, **Manager Chair**, **CEO Throne**
  - Custom paint palette (8 finishes), 4 caster wheel upgrades, Engine/Handling/Boost level 1–5 upgrades, persistent local save (`user://need_for_chairs_save.json`).
- **5 Distinct Corporate Tracks (`scenes/environments/`)**:
  1. `CorporateOffice.tscn` — Operations & Cubicle Grid (lobby, elevators, cubicles, copy-room jump ramp, conference hairpin, night skyline)
  2. `UndergroundParking.tscn` — Multi-level concrete parking garage with spiral ramps & parked sedans
  3. `OfficeRooftop.tscn` — High-altitude skybridge, glass pavilion, & helipad deck
  4. `CorporateCafeteria.tscn` — Bistro tables, food counters, kitchen islands, & vending alley
  5. `ExecutiveFloor.tscn` — Marble C-Suite halls, crimson borders, & final CEO championship showdown
- **Arcade Chair Physics & Character Rig (`ChairController.gd`, `ChairVisual.gd`)**:
  - 5 swiveling/spinning caster wheels, pneumatic suspension compression, boost flame canisters, seated employee driver with leaning, acceleration/braking posture, collision flinch, jump, and victory animations.
  - Acceleration, braking, reverse, drifting with boost recharge, nitro boost, jump + airborne control, and collision bounce.
- **4 Office Power-Ups**:
  - **Energy Drink** (speed overdrive), **Coffee** (boost refill), **Banana Peel** (rival traction slip), **Printer Jam** (deployed paper stack barricade).
- **AI & Game Modes**:
  - Career Mode, Quick Race, Time Trial, Practice; 3 AI opponents with distinct driving styles (`aggressive`, `smooth`, `technical`), obstacle avoidance, overtaking, and stuck recovery.
- **Controls**:
  - Landscape multi-touch HUD buttons (`<`, `>`, `GAS`, `BRK`, `DRIFT`, `NITRO`, `JUMP`, `ITEM`), optional Android Gyroscope tilt steering, and desktop keyboard (`WASD`/Arrows, `Space` Drift, `Shift` Boost, `C`/`Q` Jump, `E`/`F` Item, `Esc`/`P` Pause).

---

## Android APK Installation Instructions

### Install via ADB (USB Debugging or Emulator)
```bash
adb install -r build/need_for_chairs_debug.apk
adb shell monkey -p com.needforchairs.game -c android.intent.category.LAUNCHER 1
```

### Manual Device Installation
1. Copy `build/need_for_chairs_debug.apk` to your Android device (Android 7.0 / API 24+, ARM64 or ARMv7).
2. Enable **Install unknown apps** for your file manager.
3. Tap `need_for_chairs_debug.apk` to install and launch **Need For Chairs**.

### Building from Godot 4.8 CLI
```bash
Godot_v4.8-stable_win64_console.exe --headless --path D:\Applications --export-debug "Android" build/need_for_chairs_debug.apk
```

---

## Contributing

Open-source contributions are welcome! Please review [CONTRIBUTING.md](CONTRIBUTING.md) before getting started.

- **Report a Bug:** Open an issue using the [Bug Report Template](.github/ISSUE_TEMPLATE/bug_report.yml) with reproduction steps, Godot version, platform, and logs.
- **Suggest a Feature:** Submit proposals using the [Feature Request Template](.github/ISSUE_TEMPLATE/feature_request.yml).
- **Claim an Issue:** Check existing open issues first, comment on the issue you want to tackle, and wait to be assigned by a maintainer before starting work to prevent duplicate effort.
- **Submit a Pull Request:** Branch from `main` (`feat/<short-name>` or `fix/<short-name>`), run the headless test suite and desktop verification checks described in [CONTRIBUTING.md](CONTRIBUTING.md), and fill out the [Pull Request Template](.github/PULL_REQUEST_TEMPLATE.md) when opening your PR.

> **License Note:** A repository `LICENSE` file is currently pending maintainer selection.
