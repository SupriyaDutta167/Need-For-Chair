# Contributing to Need For Chairs

Thank you for your interest in contributing to **Need For Chairs** ([github.com/SupriyaDutta167/Need-For-Chair](https://github.com/SupriyaDutta167/Need-For-Chair)). This guide explains how the project is structured, how to set up your local environment, and how to submit changes.

---

## 1. Project Overview & Prerequisites

**Need For Chairs** is an offline-first 3D office-chair arcade racing game built with **Godot 4.8 (GDScript)** using the **Mobile** renderer (`renderer/rendering_method="mobile"`). It targets **Android Landscape** (`com.needforchairs.game`, Career, Quick Race, Time Trial, and Practice modes) alongside desktop keyboard/windowed testing (`1280x720`, `canvas_items` stretch).

### Prerequisites
- **Required:**
  - **Godot Engine 4.8.stable** (standard GDScript build)
  - **Git**
- **Optional (only needed for Android APK builds and device testing):**
  - **Godot 4.8 Android Export Templates**
  - **Android SDK** (Android 7.0 / API 24+ target) and **JDK 17+**
  - **`adb`** (Android Debug Bridge) via Android SDK Platform-Tools

---

## 2. Cloning & Running the Project

### Clone the Repository
```bash
git clone https://github.com/SupriyaDutta167/Need-For-Chair.git
cd Need-For-Chair
```

### Run in Godot 4.8
- **Godot Editor:** Open Godot 4.8, click **Import**, select `project.godot` in the repository root, and press **F5** (or **Run Project**) to launch `res://scenes/main/Main.tscn`.
- **Command Line (Windows example):**
  ```bash
  Godot_v4.8-stable_win64_console.exe --path .
  ```
  *(On Linux/macOS, substitute your Godot 4.8 binary name, e.g., `godot --path .`.)*

> [!NOTE]
> The `app/`, `gradle/`, and `build.gradle.kts` files (along with `settings.gradle.kts`, `gradle.properties`, `gradlew`, and `gradlew.bat`) belong to a separate, excluded Android Studio template. They are excluded via `exclude_filter` in `export_presets.cfg` and ignored by Godot via `.gdignore` in `app/` and `gradle/`—they are **not** used by the Godot game.

---

## 3. Finding Issues & Requesting Assignment

Before starting work on any change:
1. Check existing open [Issues](https://github.com/SupriyaDutta167/Need-For-Chair/issues) and [Pull Requests](https://github.com/SupriyaDutta167/Need-For-Chair/pulls) to make sure no one is already working on the same topic.
2. If an issue already exists, **comment on the issue and wait to be assigned** by a maintainer before writing code so we avoid duplicate work.
3. If no issue exists yet, open one first using the [Bug Report Template](.github/ISSUE_TEMPLATE/bug_report.yml) or [Feature Request Template](.github/ISSUE_TEMPLATE/feature_request.yml) and wait for maintainer triage/assignment.

---

## 4. Branching Workflow

Always branch from an up-to-date `main` branch. **Never commit or push directly to `main`.**

```bash
git checkout main
git pull origin main
```

Create a focused feature or bugfix branch:
- New features / enhancements:
  ```bash
  git checkout -b feat/<short-name>
  ```
- Bug fixes:
  ```bash
  git checkout -b fix/<short-name>
  ```

Keep branch names concise and lowercase with hyphens (for example, `feat/garage-wheel-preview` or `fix/rooftop-checkpoint-trigger`).

---

## 5. GDScript Coding Conventions

Follow the existing style and architecture across `scripts/`:

- **Static Typing:**
  - Explicitly type variables, parameters, and return values (`var speed: float = 0.0`, `func get_speed_kmh() -> float:`).
  - **Avoid `:=` on untyped `Variant` values** returned from `Dictionary.get(...)` or untyped `Array` indexing, as Godot 4 static type inference rejects `Variant` with `:=`. Use explicit types or typed conversions instead (e.g., `var boss_chair: String = str(track.get("boss_chair", "developer_chair"))`).
- **Naming Conventions:**
  - `class_name` in `PascalCase` (e.g., `ChairController`, `InputSource`, `RaceManager`).
  - Functions, methods, signals, and variables in `snake_case` (e.g., `initialize_race`, `current_forward_speed`).
  - Constants in `SCREAMING_SNAKE_CASE` (e.g., `TRACK_IDS`).
  - Private helpers and internal fields prefixed with `_` (e.g., `_ensure_nodes()`, `_floor_ray`).
- **Documentation:**
  - Add `##` docstrings for classes, public methods, and non-obvious exported configuration groups.
- **Modular Architecture:**
  Respect the decoupled Phase 1 boundaries (documented in `docs/MULTIPLAYER_ARCHITECTURE.md`):
  - `InputSource` (`scripts/player/InputSource.gd`, `PlayerInputSource.gd`, `AIInputSource.gd`) produces `ChairInputPacket` frames.
  - `ChairController` (`scripts/player/ChairController.gd`) consumes `ChairInputPacket` for physics and vehicle state without coupling to HUD or AI logic.
  - `RaceManager` (`scripts/race/RaceManager.gd`) orchestrates countdowns, checkpoints, laps, and standings.
  - `SessionManager` (`scripts/systems/SessionManager.gd`) constructs participant rosters (`ParticipantSpec`) cleanly separated from physics and race rules.
- **Files Never to Commit:**
  Do **not** commit generated, local, or sensitive files, including:
  - `.godot/`
  - `build/` and `*.apk` / `*.apk.idsig`
  - `.idea/`
  - `local.properties`
  - `.gradle/`
  - Keystores, API keys, tokens, or any other secrets.

---

## 6. Testing Instructions

Verify every change before opening a pull request:

### 1. Headless Automated Verification (Required)
Run the project's headless `SceneTree` verification suite (`scripts/systems/TestRunner.gd`), which validates `MainMenu.tscn`, `Garage.tscn`, and `RaceScene.tscn` across all 5 tracks plus gameplay countdown, acceleration, and power-up pickup checks:
```bash
Godot --headless --path . --script res://scripts/systems/TestRunner.gd
```
*(On Windows with the console binary: `Godot_v4.8-stable_win64_console.exe --headless --path . --script res://scripts/systems/TestRunner.gd`.)*

Confirm it prints `=== ALL TESTS PASSED ===` and exits with code `0` without script errors.

### 2. Desktop Launch Check (Required for Gameplay / UI Changes)
Launch the game in Godot 4.8 (`F5` or `Godot_v4.8-stable_win64_console.exe --path .`) and manually verify affected screens and controls (`WASD`/Arrows, `Space` Drift, `Shift` Boost, `C`/`Q` Jump, `E`/`F` Item, `Esc`/`P` Pause).

### 3. Optional Android Device / Emulator Verification
When modifying touch HUD controls, gyroscope input, mobile rendering, or export settings:
```bash
Godot_v4.8-stable_win64_console.exe --headless --path . --export-debug "Android" build/need_for_chairs_debug.apk
adb install -r build/need_for_chairs_debug.apk
adb shell monkey -p com.needforchairs.game -c android.intent.category.LAUNCHER 1
```

---

## 7. Pull Request Guidelines

- Use the repository's [Pull Request Template](.github/PULL_REQUEST_TEMPLATE.md) for every PR.
- Keep PRs focused on a single issue or logical change; avoid unrelated formatting or scene churn.
- Link the issue in the PR body (for example, `Closes #<issue-number>`).
- Include exact diff statistics (`git diff --shortstat origin/main`) and report the exact automated (`TestRunner.gd`) and manual (desktop / Android) test results observed after your final edit.
- Make sure `git status` shows no untracked build outputs (`.godot/`, `build/*.apk`, `local.properties`, `.idea/`).

---

## 8. Asset Licensing & Attribution Rules

- All contributed art, textures, shaders, audio, fonts, and 3D meshes must be either:
  1. **Original / procedural assets** created for this project (such as procedural meshes and materials in `scripts/systems/ProceduralMaterials.gd` and `scripts/player/ChairVisual.gd`), or
  2. **Compatible open-source / permissively licensed assets** (e.g., CC0, CC-BY with attribution, MIT/OFL) with the exact source URL, license name, and required attribution documented in the PR and asset directory.
- **Strictly prohibited:** Do not submit any proprietary **Need for Speed / EA** trademarks, logos, sounds, fonts, models, or any other copyrighted third-party assets without explicit compatible licensing.

---

## License Status

A repository `LICENSE` file is currently pending maintainer selection. By contributing, you confirm your submissions are your original work (or properly licensed open-source assets as described above).
