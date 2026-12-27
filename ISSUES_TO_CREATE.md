# Need For Chairs — Backlog Issues to Create

> **Note:** The GitHub CLI (`gh`) is not installed on this workstation (`Get-Command gh` returned no executable), so these issues could not be opened automatically via CLI. Every issue below has been verified directly against the current `Need For Chairs` codebase (`D:\Applications`) and confirmed to still be unimplemented/unfixed.

Once `gh` is installed and authenticated (`gh auth login`), you can create all 10 issues from the repository root using the ready-to-run commands at the bottom of this document (or individually per issue).

---

## Good First Issues (4)

### 1. [Bug] SpeedLinesOverlay leaves final faint frame frozen on screen after boost/collision decay

- **Title:** `[Bug] SpeedLinesOverlay leaves final faint frame frozen on screen after boost/collision decay`
- **Difficulty Tier:** Good First Issue
- **Labels:** `good first issue`, `bug`, `help wanted`
- **Problem Statement:**
  In `scripts/ui/RaceHUD.gd` (`SpeedLinesOverlay._process()` at lines `56–60` and `SpeedLinesOverlay._draw()` at lines `62–75`), `queue_redraw()` is only requested while `intensity > 0.02 or collision_flash > 0.02`. When `collision_flash` decays down to `<= 0.02` (clamped toward `0.0` at line `58`) or `RaceHUD._process()` (line `775`) lerps `_speed_lines.intensity` down to `<= 0.02`, `_process()` stops calling `queue_redraw()`. Because Godot `Control` nodes retain their previously drawn canvas commands until redrawn, `_draw()` never executes a clearing pass and the final faint speed-lines/red-flash frame remains frozen on screen until the next boost or collision.
- **Proposed Solution:**
  Track a `_was_active: bool = false` flag on `SpeedLinesOverlay` (or detect when `intensity` / `collision_flash` transitions from active `> 0.02` to inactive `<= 0.02`) and call `queue_redraw()` one final time on that transition so `_draw()` clears the canvas cleanly, then stop redrawing when idle.
- **Acceptance Criteria:**
  - [ ] `SpeedLinesOverlay._process()` triggers one final `queue_redraw()` when `intensity` and `collision_flash` both drop at or below `0.02` after having been active.
  - [ ] No residual speed lines or red collision vignette remain visible on screen after boosting stops, after a collision flash fades, or when transitioning out of `RACING`.
  - [ ] When idle (`intensity <= 0.02` and `collision_flash <= 0.02`), `queue_redraw()` is not called every frame.
  - [ ] Verified in-game (or via `RaceScene.tscn`) before and after boost/collision.

---

### 2. [Bug] Cannot unpause with Escape/P key because RaceHUD pauses with the SceneTree

- **Title:** `[Bug] Cannot unpause with Escape/P key because RaceHUD pauses with the SceneTree`
- **Difficulty Tier:** Good First Issue
- **Labels:** `good first issue`, `bug`, `help wanted`
- **Problem Statement:**
  `GameManager._register_default_input_actions()` (`scripts/systems/GameManager.gd`, line `50`) binds `"pause_game"` to `KEY_ESCAPE` and `KEY_P`. In `scripts/ui/RaceHUD.gd`:
  - `_build_pause_overlay()` (lines `471–475`) sets `_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS`, allowing pause-menu buttons to remain clickable when `get_tree().paused == true`.
  - However, `RaceHUD` itself (`CanvasLayer`) leaves `process_mode` at the default `Node.PROCESS_MODE_INHERIT`, so `RaceHUD._process()` (lines `753–790`) stops executing as soon as `_toggle_pause()` (lines `862–866`) sets `get_tree().paused = true`.
  - As a result, `Input.is_action_just_pressed("pause_game")` at lines `754–755` works to pause the race, but pressing `Escape` or `P` again while paused does nothing.
- **Proposed Solution:**
  Set `process_mode = Node.PROCESS_MODE_ALWAYS` on `RaceHUD` (e.g., in `_ready()` or `setup()` at lines `138–143`) so `RaceHUD._process()` continues receiving `"pause_game"` while paused, and return early right after the pause-toggle check when `get_tree().paused` is `true` so the HUD timer, speedometer, speed lines, FPS label, and toast timers stay frozen while paused (matching `_input()` at line `656`).
- **Acceptance Criteria:**
  - [ ] Pressing `Escape` or `P` during `INTRO`, `COUNTDOWN`, or `RACING` pauses the race and opens `_pause_overlay`.
  - [ ] Pressing `Escape` or `P` while paused closes `_pause_overlay` and resumes the race.
  - [ ] `Escape`/`P` still does not open the pause overlay during `FINISHED` (`_race_manager.phase != "FINISHED"`).
  - [ ] While paused, HUD timers (`_toast_timer`, `_countdown_hide_timer`), `_speed_lines`, and touch input handling remain frozen.

---

### 3. [Bug] Sequential checkpoint check soft-locks lap progression if a single checkpoint is missed

- **Title:** `[Bug] Sequential checkpoint check soft-locks lap progression if a single checkpoint is missed`
- **Difficulty Tier:** Good First Issue
- **Labels:** `good first issue`, `bug`, `help wanted`
- **Problem Statement:**
  In `scripts/race/RaceManager.gd` (`_on_checkpoint_body_entered()`, lines `204–237`), line `218` states `# Allow passing expected checkpoint (or next one if missed slightly)`, yet line `219` strictly requires `if cp_idx == st.next_checkpoint:`. If a player or AI racer jumps over a checkpoint (e.g., on the copy-room jump or rooftop skybridge) or gets bumped wide of a single `Area3D` trigger, `st.next_checkpoint` never advances and the racer is permanently soft-locked from completing the lap.

  Additionally, in `_finalize_results()` (`scripts/race/RaceManager.gd`, lines `309–316`), unfinished AI finish times are estimated using:
  ```gdscript
  var progress_gap := maxf(1.0, (float(total_laps) * 1000.0 - st.total_progress) * 0.015)
  ```
  Because `_update_standings()` (line `248`) computes `st.total_progress = float(st.current_lap) * 1000.0 + cp_score * 10.0 - dist * 0.05`, any AI racer on the final lap (`st.current_lap == total_laps`) with `cp_score > 0` has `st.total_progress > float(total_laps) * 1000.0`. That makes the subtraction negative and clamps `progress_gap` to `1.0` second regardless of whether the AI is 1 checkpoint or nearly a full lap behind.
- **Proposed Solution:**
  1. In `_on_checkpoint_body_entered()`, allow advancing when `cp_idx == st.next_checkpoint` **or** when `cp_idx == (st.next_checkpoint + 1) % cp_count` (a 1-checkpoint forward tolerance, excluding skipping directly onto lap-finish checkpoint `0` unless `checkpoints_passed_this_lap >= cp_count - 1` or requiring `>= cp_count - 1` checkpoints passed for lap completion so shortcuts cannot skip the finish line).
  2. In `_finalize_results()`, compute `progress_gap` relative to the actual final-lap completion score (`float(total_laps) * 1000.0 + float(cp_count) * 10.0`) instead of `float(total_laps) * 1000.0`.
- **Acceptance Criteria:**
  - [ ] Missing a single intermediate checkpoint and hitting the immediately following checkpoint (`(st.next_checkpoint + 1) % cp_count`) advances `st.next_checkpoint` and increments `checkpoints_passed_this_lap` without soft-locking the lap.
  - [ ] Racers still cannot trigger a lap completion immediately by driving backward or skipping multiple checkpoints straight into checkpoint `0`.
  - [ ] `_finalize_results()` estimates positive, monotonic `progress_gap` values proportional to remaining checkpoints/distance for AI racers still on the final lap.
  - [ ] Headless test (`TestRunner.gd`) passes with no regressions.

---

### 4. [Enhancement] Add analog throttle/brake strength and stick deadzone to PlayerInputSource (plus docs/TestRunner track_id check)

- **Title:** `[Enhancement] Add analog throttle/brake strength and stick deadzone to PlayerInputSource (plus docs/TestRunner track_id check)`
- **Difficulty Tier:** Good First Issue
- **Labels:** `good first issue`, `enhancement`, `help wanted`
- **Problem Statement:**
  In `scripts/player/PlayerInputSource.gd`:
  1. Lines `58–59` read `kb_throttle` and `kb_brake` via binary `Input.is_action_pressed(...)` (`1.0` or `0.0`) instead of `Input.get_action_strength(...)`, ignoring analog gamepad triggers/axes.
  2. Lines `60` and `66` read `kb_steer := Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")` with only a tiny `0.01` threshold and no configurable radial/axis stick deadzone.
  3. Because line `66` checks `if absf(kb_steer) > 0.01:`, pressing `steer_left` and `steer_right` simultaneously causes `kb_steer` to cancel to `0.0` and **fall through** to `elif absf(touch_steer) > 0.01:` or `elif use_gyro:`, unexpectedly engaging touch or gyro steering when holding both steer keys.
  4. `reset_touch_state()` (lines `30–37`) resets touch fields but does not reset `_smooth_steer` or `_accel_smooth` (lines `16–17`), allowing stale smoothing state to persist across pauses/phase transitions.

  Separately, in `scripts/systems/TestRunner.gd` (lines `63–81`), the loop over `TRACK_IDS` checks `waypoints.size() >= 20` and `checkpoints.size() >= 4`, but never asserts `track.get("track_id") == track_id` (so a silent fallback to `CorporateOfficeMap` in `RaceScene.gd` lines `22–25` would pass unnoticed), and `docs/` has no quick-reference note documenting `TestRunner.gd` assertions.
- **Proposed Solution:**
  1. In `PlayerInputSource.get_input_packet()`, use `Input.get_action_strength("accelerate")` and `Input.get_action_strength("brake")`.
  2. Add a configurable `@export var stick_deadzone: float = 0.12` (or setting) and rescale analog steer outside the deadzone cleanly (`(absf(val) - deadzone) / (1.0 - deadzone)`).
  3. Prevent simultaneous left+right key fallthrough by checking `var has_kb_steer := Input.is_action_pressed("steer_left") or Input.is_action_pressed("steer_right")` (or raw input presence) before falling through to touch/gyro.
  4. Reset `_smooth_steer = 0.0` and `_accel_smooth = Vector3.ZERO` in `reset_touch_state()`.
  5. In `TestRunner.gd`, assert `str(track.get("track_id")) == track_id` for every track in `TRACK_IDS`, and briefly document the test runner checks in `docs/`.
- **Acceptance Criteria:**
  - [ ] `kb_throttle` and `kb_brake` use `Input.get_action_strength(...)` (respecting analog triggers while returning `1.0` for keyboard keys).
  - [ ] Gamepad/analog steering applies a configurable deadzone with smooth rescaling above the deadzone.
  - [ ] Holding both `steer_left` and `steer_right` yields `0.0` steering without falling through to `touch_steer` or `use_gyro`.
  - [ ] `reset_touch_state()` resets `_smooth_steer` and `_accel_smooth`.
  - [ ] `TestRunner.gd` verifies `track.get("track_id") == track_id` for all 5 tracks, and `docs/` documents the automated test coverage.

---

## Intermediate Issues (4)

### 5. [Enhancement] Add gyroscope neutral-tilt calibration and configurable deadzone for Android steering

- **Title:** `[Enhancement] Add gyroscope neutral-tilt calibration and configurable deadzone for Android steering`
- **Difficulty Tier:** Intermediate Issue
- **Labels:** `enhancement`, `help wanted`
- **Problem Statement:**
  - In `scripts/player/PlayerInputSource.gd` (lines `70–87`), gyroscope/tilt steering computes `axis_val` directly from raw `grav.x` relative to `0.0` (perfectly flat landscape) and applies a hardcoded `0.06` deadzone (lines `85–87`). On real Android devices, players rarely hold the phone at exact `0°` roll, resulting in constant pull to one side with no way to set a neutral wrist angle or adjust the deadzone.
  - In `scripts/systems/SaveManager.gd` (line `54`), `"gyro_sensitivity": 1.4` is persisted in `settings` and read by `PlayerInputSource.refresh_settings()` (line `27`), yet `scripts/ui/MainMenu.gd` (`_build_settings_modal()`, lines `384–430`) only exposes the `"Gyroscope / Tilt Steering (Android)"` `CheckButton` (lines `386–394`) and audio sliders — there is **no UI slider** for `gyro_sensitivity`, `gyro_deadzone`, or tilt calibration.
- **Proposed Solution:**
  1. Add `gyro_deadzone` (default `0.06`) and `gyro_neutral_offset` (or calibration baseline `calibrate_gyro_neutral()`) to `SaveManager.gd` defaults and `PlayerInputSource.gd`.
  2. Subtract the calibrated neutral gravity baseline (normalized by `9.81`) before applying `gyro_sensitivity` and `gyro_deadzone` in `PlayerInputSource.get_input_packet()`.
  3. Add a `Gyro Sensitivity` slider, `Gyro Deadzone` slider, and `Calibrate Neutral Tilt` button in `MainMenu._build_settings_modal()` (calling `SaveManager.save_data()`), plus an optional `Recalibrate Tilt` action in `RaceHUD._build_pause_overlay()` when gyro steering is enabled.
- **Acceptance Criteria:**
  - [ ] `SaveManager` stores `gyro_sensitivity`, `gyro_deadzone`, and `gyro_neutral_offset` (with sensible defaults).
  - [ ] `MainMenu.gd` Settings modal includes controls for `gyro_sensitivity` and `gyro_deadzone` (and calibration/reset).
  - [ ] `PlayerInputSource.gd` applies `gyro_neutral_offset` and configurable `gyro_deadzone` in `get_input_packet()`, and refreshes settings when racing begins or resumes from pause.
  - [ ] Holding the device at a comfortable tilted angle and calibrating centers steering at `0.0` within the deadzone.

---

### 6. [Bug] AI obstacle avoidance raycasts ignore banana peels and printer jams (`collide_with_areas = false`)

- **Title:** `[Bug] AI obstacle avoidance raycasts ignore banana peels and printer jams (collide_with_areas = false)`
- **Difficulty Tier:** Intermediate Issue
- **Labels:** `bug`, `enhancement`, `help wanted`
- **Problem Statement:**
  In `scripts/ai/AIInputSource.gd` (`_compute_avoidance_offset()`, lines `162–190`):
  - Line `176` includes Layer 4 (`1 << 3`, Obstacles) in `mask := (1 << 1) | (1 << 2) | (1 << 3)`.
  - Lines `178–179` create `q_l` and `q_r` via `PhysicsRayQueryParameters3D.create(...)`, where `collide_with_areas` defaults to `false`.
  - However, `DeployedObstacle` (`scripts/race/DeployedObstacle.gd`, lines `1–25`) is an `Area3D` on `collision_layer = 1 << 3`, so both AI raycasts completely ignore banana peels and printer jams.
  - Furthermore, `_compute_avoidance_offset()` only fires two angled rays (`±0.36` rad from `chair.global_position + Vector3(0, 0.55, 0)`) with no center forward ray—allowing narrow hazards like `banana_peel` (`SphereShape3D` radius `0.72` at `y=0.35`) directly ahead to pass undetected between the two rays—and does not account for vertical elevation differences on multi-level tracks like `UndergroundParkingMap` (`scripts/race/UndergroundParkingMap.gd`, where Lower B2 at `y=0.0` and Upper Deck B1 at `y=5.2` share overlapping XZ footprints).
- **Proposed Solution:**
  1. Set `collide_with_areas = true` on all avoidance `PhysicsRayQueryParameters3D` queries (with `collide_with_bodies = true`).
  2. Add a center forward raycast (`fwd`) alongside the left/right angled rays; when the center ray detects an obstacle, steer toward whichever side ray has more clearance (or a deterministic lateral fallback if both sides are equally clear/blocked).
  3. Align ray origin/direction with the chair's slope or filter ray hits by vertical tolerance (`absf(hit_pos.y - origin.y) <= max_vert_delta`) so ramps and stacked decks on `UndergroundParkingMap` do not produce false hits or miss hazards on inclines.
- **Acceptance Criteria:**
  - [ ] `q_l`, `q_r`, and the new center raycast set `collide_with_areas = true`.
  - [ ] AI racers detect and steer around `DeployedObstacle` (`banana_peel` and `printer_jam`) `Area3D` hazards, including hazards directly dead-ahead.
  - [ ] Raycast hits outside vertical tolerance (e.g., on another deck of `UndergroundParkingMap`) are ignored, while hazards on ascending/descending ramps are still detected.
  - [ ] Verify AI racers still navigate all 5 tracks smoothly in `TestRunner.gd`.

---

### 7. [Bug] High-speed wall collisions retain inward velocity and skip reciprocal racer knockback

- **Title:** `[Bug] High-speed wall collisions retain inward velocity and skip reciprocal racer knockback`
- **Difficulty Tier:** Intermediate Issue
- **Labels:** `bug`, `help wanted`
- **Problem Statement:**
  In `scripts/player/ChairController.gd` (`_handle_collisions(pre_vel: Vector3)`, lines `403–424`):
  ```gdscript
  var impact_speed := -pre_vel.dot(normal)
  if impact_speed > 3.2 and _collision_cooldown <= 0.0:
      _collision_cooldown = 0.22
      var strength := clampf(impact_speed / 22.0, 0.15, 1.0)
      # Arcade bounce off walls & other racers
      var bounce := normal * maxf(impact_speed * 0.45, 3.5)
      velocity.x = pre_vel.x * 0.68 + bounce.x
      velocity.z = pre_vel.z * 0.68 + bounce.z
  ```
  1. **Retained inward velocity:** `pre_vel` is multiplied by `0.68` directly without projecting out the component pointing into the collision normal (`pre_vel.slide(normal)`). For any impact faster than `~7.78 m/s` (`~37 km/h`, where `impact_speed * 0.68 > impact_speed * 0.45`), the resulting `velocity` still has a net negative dot product with `normal`—meaning the chair continues driving *into* the wall on the next frame instead of cleanly bouncing/sliding away.
  2. **Missing reciprocal racer knockback:** `col.get_collider()` is never checked. When `self` collides with another `ChairController`, only `self.velocity` is adjusted (and the loop immediately `break`s at line `424`); the struck racer receives no impulse, collision flinch, or impact signal.
- **Proposed Solution:**
  1. Project `pre_vel` onto the tangent plane (`var tangent_vel := pre_vel.slide(normal)`) before adding the outward bounce (`normal * maxf(impact_speed * 0.45, 3.5)`), ensuring `velocity.dot(normal) >= 0` after every wall/racer impact.
  2. Check `var other := col.get_collider()`; if `other is ChairController`, apply a reciprocal knockback impulse along `-normal` (respecting cooldown/impact strength) and trigger `other.visual.trigger_collision_flinch()` / `collision_impact` so chair-to-chair bumps feel physical on both sides.
- **Acceptance Criteria:**
  - [ ] Wall impacts above `3.2 m/s` project out inward normal velocity via `pre_vel.slide(normal)` so `velocity.dot(normal) > 0` after bounce (no wall-sticking at high speeds).
  - [ ] Racer-to-racer collisions apply reciprocal knockback and visual/signal feedback to the struck `ChairController`.
  - [ ] Cooldown prevents multi-frame jitter or duplicate knockback bursts on prolonged contact.
  - [ ] Existing `ChairController` movement, drifting, and `TestRunner.gd` checks continue to pass.

---

### 8. [Bug] Non-atomic save writes risk progress loss on crash and lack SAVE_VERSION migration

- **Title:** `[Bug] Non-atomic save writes risk progress loss on crash and lack SAVE_VERSION migration`
- **Difficulty Tier:** Intermediate Issue
- **Labels:** `bug`, `enhancement`, `help wanted`
- **Problem Statement:**
  In `scripts/systems/SaveManager.gd`:
  1. **Non-atomic writes (`save_data()`, lines `86–93`):** `FileAccess.open(SAVE_PATH, FileAccess.WRITE)` truncates `user://need_for_chairs_save.json` in-place before writing the JSON string. A crash, power loss, or Android process kill mid-write leaves a truncated/corrupt save file.
  2. **Backup-less overwrite on parse error (`load_data()`, lines `77–81`):** If `JSON.parse_string(text)` fails or returns a non-`Dictionary`, `load_data()` immediately resets `_cached_data` to `get_default_save_data()` and calls `save_data()`, destroying any recoverable data without checking a `.bak` file.
  3. **No type validation (`_merge_defaults()`, lines `108–116`):** `_merge_defaults()` recursively checks `TYPE_DICTIONARY`, but blindly assigns `merged[key] = loaded[key]` (line `115`) for all other keys—allowing corrupted types (e.g., `credits` as `String`, `unlocked_chairs` as `null` or `Dictionary`, `settings.show_fps` as `String`) to crash downstream callers.
  4. **Unused `SAVE_VERSION` (`line 9`):** `"version": SAVE_VERSION` is written in defaults (line `19`), but `load_data()` never inspects the loaded `"version"` or runs forward migrations when `loaded_version < SAVE_VERSION`.
- **Proposed Solution:**
  1. Implement atomic saves in `save_data()`: write JSON to `SAVE_PATH + ".tmp"`, verify non-empty/valid flush & close, rotate existing `SAVE_PATH` to `SAVE_PATH + ".bak"` (via `DirAccess`), and atomically rename `.tmp` to `SAVE_PATH`.
  2. In `load_data()`, if primary `SAVE_PATH` is missing or fails JSON parsing, fall back to `SAVE_PATH + ".bak"` before resetting to defaults.
  3. Add strict type validation in `_merge_defaults()` (comparing `typeof(loaded[key])` against `typeof(defaults[key])`, handling JSON float-vs-int numeric coercions safely, and validating array element types where appropriate).
  4. Add `_migrate_save_data(loaded: Dictionary) -> Dictionary` keyed off `int(loaded.get("version", 0))` up to `SAVE_VERSION`, updating `"version"` to `SAVE_VERSION` cleanly.
- **Acceptance Criteria:**
  - [ ] `save_data()` writes to `.tmp`, rotates the prior valid save to `.bak`, and renames `.tmp` into `SAVE_PATH` without leaving `SAVE_PATH` truncated on failure.
  - [ ] `load_data()` recovers from `.bak` when `SAVE_PATH` contains invalid JSON or non-Dictionary data.
  - [ ] `_merge_defaults()` rejects/falls back to default values when loaded fields have incompatible types (while safely coercing JSON `float` numbers to `int` fields like `credits` / `career_stage`).
  - [ ] Version migration hook runs sequentially when `loaded["version"] < SAVE_VERSION` and stamps `version = SAVE_VERSION`.

---

## Advanced Issues (2)

### 9. [Performance] Move procedural WAV audio synthesis off main thread and eliminate loop seam clicks

- **Title:** `[Performance] Move procedural WAV audio synthesis off main thread and eliminate loop seam clicks`
- **Difficulty Tier:** Advanced Issue
- **Labels:** `enhancement`, `help wanted`
- **Problem Statement:**
  In `scripts/systems/AudioManager.gd`:
  1. **Blocking main-thread startup synthesis:** `_ready()` (lines `23–26`) synchronously calls `_generate_all_streams()` (lines `180–195`), generating all 14 `AudioStreamWAV` assets sequentially on the main thread during autoload startup (~430,000+ samples across `race_music`, `menu_music`, `office_ambience`, `caster_roll`, `boost_loop`, `drift_screech`, and SFX), causing noticeable startup stall on mobile CPUs.
  2. **Loop seam clicks in `_make_wav(..., true)` and looping generators:**
     - `_make_wav()` (lines `198–213`) sets `loop_begin = 0` and `loop_end = samples.size()` directly with no crossfade/overlap-add or zero-crossing/phase alignment.
     - `_gen_caster_roll()` (lines `216–229`), `_gen_drift_screech()` (lines `232–243`), `_gen_boost_loop()` (lines `246–256`), and `_gen_office_ambience()` (lines `259–269`) initialize IIR filter states (`lp = 0.0`, `bp = 0.0`) from zero and inject random noise; `_gen_drift_screech()` also uses `23.0 Hz` modulation over `dur = 0.8s` (`18.4` cycles, non-integer!) causing a phase discontinuity at loop wrap.
     - `_gen_race_music()` (lines `380–416`) and `_gen_menu_music()` (lines `419–441`) use synth frequencies whose periods do not evenly divide the bar duration, producing audible clicks when looping.
  3. **Missing `AudioServer` bus routing:** `_setup_players()` (lines `42–69`) leaves all players (`_music_player`, `_ambience_player`, `_roll_player`, `_drift_player`, `_boost_player`, and `_sfx_pool`) on the `"Master"` bus and computes `master_volume * music_volume` / `master_volume * sfx_volume` manually per player (`_update_music_db()`, `update_chair_audio()`, `play_sfx()`), with no dedicated `"Music"` or `"SFX"` buses on `AudioServer`.
- **Proposed Solution:**
  1. Synthesize lightweight UI/menu streams first (or pre-warm on demand) and offload heavy race/music procedural WAV generation to a background `WorkerThreadPool` / `Thread` (safely marshaling completed `AudioStreamWAV` objects back to `_streams` on the main thread, with clean cancellation/wait in `_exit_tree()` so zero `ObjectDB` leaks occur).
  2. Add a seamless loop-crossfade / pre-roll filter-warm-up helper (e.g., generating extra tail samples and crossfading tail-to-head with equal-power / cosine fade, or aligning cycle counts where periodic) for `caster_roll`, `drift_screech`, `boost_loop`, `office_ambience`, `race_music`, and `menu_music`.
  3. Ensure `"Music"` and `"SFX"` buses exist on `AudioServer` (via `AudioServer.add_bus()` / `default_bus_layout.tres`), route `_music_player` to `"Music"` and ambience/chair/SFX players to `"SFX"`, and drive bus volumes through `AudioServer.set_bus_volume_db()`.
- **Acceptance Criteria:**
  - [ ] Heavy race & music WAV generation runs off the main thread without blocking startup frames; requesting a stream before completion degrades gracefully or awaits completion safely.
  - [ ] Looping streams (`caster_roll`, `drift_screech`, `boost_loop`, `office_ambience`, `race_music`, `menu_music`) have seamless boundaries with no audible clicks or filter-init pops on wrap.
  - [ ] `AudioServer` defines `"Music"` and `"SFX"` buses, all `AudioStreamPlayer` nodes are routed to their respective buses, and `set_volumes()` updates bus dB levels accurately.
  - [ ] `_exit_tree()` cleanly joins/cancels any active worker task and `TestRunner.gd` exits with zero leaked instances.

---

### 10. [Enhancement] Implement dynamic resolution scaling, Android GPU auto-preset, and extended TestRunner coverage across Maps 2-5

- **Title:** `[Enhancement] Implement dynamic resolution scaling, Android GPU auto-preset, and extended TestRunner coverage across Maps 2-5`
- **Difficulty Tier:** Advanced Issue
- **Labels:** `enhancement`, `documentation`, `help wanted`
- **Problem Statement:**
  1. **Missing Android GPU auto-preset (`scripts/systems/GraphicsManager.gd`, lines `55–61`):** Line `59` comments `# Default Android devices to High (or Medium if low-end) on first launch`, yet `_ready()` only reads `SaveManager`'s static `"High"` default and performs no GPU/device-tier detection (`OS.get_name() == "Android"`, `RenderingServer.get_video_adapter_name()`).
  2. **No dynamic resolution scaling (`scripts/systems/GraphicsManager.gd`, lines `4, 72–96`):** Despite the header claiming `Uses Godot's Mobile renderer with dynamic resolution scale`, `scaling_3d_scale` is only set once statically inside `apply_preset()`. There is no runtime frame-time/FPS monitor adjusting `viewport.scaling_3d_scale` dynamically when frame rate drops below target on thermal-throttled mobile devices.
  3. **`apply_to_subviewport()` parity gap (`scripts/systems/GraphicsManager.gd`, lines `121–132` vs `99–118`):** `apply_to_subviewport()` (used by `MainMenu.gd` and `GarageScreen.gd`) omits `world_env.environment.fog_enabled` and `dir_light.shadow_bias` compared to `apply_to_scene()`.
  4. **Incomplete multi-map & persistence test coverage (`scripts/systems/TestRunner.gd`, lines `49–85`):** `TestRunner.gd` checks `waypoints >= 20` and `checkpoints >= 4` for all 5 maps, but:
     - Never verifies `track.get("track_id") == track_id`.
     - Only runs active driving/gameplay verification (`_verify_corporate_office_gameplay()`) on Map 1 (`corporate_office`, line `80`), leaving Maps 2–5 (`underground_parking`, `office_rooftop`, `corporate_cafeteria`, `executive_floor`) untested for racer spawning, acceleration, grounding (not falling out of the track), and lap/checkpoint completion.
     - Does not test `SaveManager` save/load round-trip persistence.
- **Proposed Solution:**
  1. In `GraphicsManager.gd`, add first-launch Android device-tier detection (inspecting `RenderingServer.get_video_adapter_name()` / CPU count / OS to pick `"High"` vs `"Medium"`/`"Low"` when no user preset has been explicitly saved yet).
  2. Add an opt-in or preset-driven dynamic resolution scaler in `GraphicsManager._process()` that samples smoothed frame times and steps `get_viewport().scaling_3d_scale` smoothly within `[min_scale, cfg["render_scale"]]` when FPS dips below target (and restores upward with hysteresis), respecting active race/menu viewports.
  3. Bring `apply_to_subviewport()` into parity with `apply_to_scene()` for `fog_enabled` and `shadow_bias`.
  4. Generalize `TestRunner.gd` to verify `track_id` match, racer spawning, acceleration, grounding, and checkpoint/lap progression across all 5 maps (`corporate_office`, `underground_parking`, `office_rooftop`, `corporate_cafeteria`, `executive_floor`), plus a `SaveManager` round-trip test. Update `docs/PERFORMANCE_REPORT.md` to document dynamic resolution scaling and the expanded test matrix.
- **Acceptance Criteria:**
  - [ ] On first launch on Android (before user override), `GraphicsManager` selects an appropriate preset based on GPU/device tier.
  - [ ] `GraphicsManager` dynamically scales `viewport.scaling_3d_scale` under sustained frame-time pressure and recovers with hysteresis when headroom returns.
  - [ ] `apply_to_subviewport()` applies `fog_enabled` and `shadow_bias` consistently with `apply_to_scene()`.
  - [ ] `TestRunner.gd` verifies `track_id`, driving, grounding, and checkpoint/lap progression across all 5 maps plus `SaveManager` round-trip persistence, and exits with code `0`.
  - [ ] `docs/PERFORMANCE_REPORT.md` documents the dynamic resolution scaler and multi-map test coverage.

---

## Ready-to-Run `gh issue create` Commands

Once `gh` is installed and authenticated (`gh auth login`), run these commands from `D:\Applications` (in **Git Bash** / **WSL** / **macOS/Linux**; adapt heredoc syntax if using Windows PowerShell):

### Issue 1
```bash
gh issue create --title "[Bug] SpeedLinesOverlay leaves final faint frame frozen on screen after boost/collision decay" --label "good first issue,bug,help wanted" --body "$(cat <<'EOF'
**Difficulty Tier:** Good First Issue

### Problem Statement
In `scripts/ui/RaceHUD.gd` (`SpeedLinesOverlay._process()` at lines `56–60` and `_draw()` at lines `62–75`), `queue_redraw()` is only called while `intensity > 0.02 or collision_flash > 0.02`. Once both values decay to `<= 0.02`, `_process()` stops calling `queue_redraw()`, leaving the last drawn speed-lines/collision-flash frame frozen on screen until the next boost or collision.

### Proposed Solution
Track an active state boolean on `SpeedLinesOverlay` and call `queue_redraw()` one final time when transitioning from active (`> 0.02`) to inactive (`<= 0.02`) so `_draw()` clears the canvas cleanly.

### Acceptance Criteria
- [ ] `SpeedLinesOverlay._process()` triggers one final `queue_redraw()` when `intensity` and `collision_flash` drop to `<= 0.02` after being active.
- [ ] No residual speed lines or red flash remain on screen after boost/collision decay or leaving `RACING`.
- [ ] No unnecessary `queue_redraw()` calls occur while idle.
EOF
)"
```

### Issue 2
```bash
gh issue create --title "[Bug] Cannot unpause with Escape/P key because RaceHUD pauses with the SceneTree" --label "good first issue,bug,help wanted" --body "$(cat <<'EOF'
**Difficulty Tier:** Good First Issue

### Problem Statement
`GameManager._register_default_input_actions()` (`scripts/systems/GameManager.gd`, line `50`) binds `"pause_game"` to `KEY_ESCAPE` and `KEY_P`. In `scripts/ui/RaceHUD.gd`, `_pause_overlay.process_mode` is set to `Node.PROCESS_MODE_ALWAYS` (line `475`), but `RaceHUD` itself uses `PROCESS_MODE_INHERIT`. When `_toggle_pause()` (lines `862–866`) sets `get_tree().paused = true`, `RaceHUD._process()` (lines `753–755`) stops running, so pressing `Escape` or `P` cannot unpause the game.

### Proposed Solution
Set `process_mode = Node.PROCESS_MODE_ALWAYS` on `RaceHUD` and return early in `_process()` immediately after the `pause_game` check when `get_tree().paused` is `true`.

### Acceptance Criteria
- [ ] Pressing `Escape` or `P` pauses and unpauses the race during `INTRO`, `COUNTDOWN`, and `RACING`.
- [ ] Pause cannot be toggled when `_race_manager.phase == "FINISHED"`.
- [ ] HUD timers, speedometer, and speed lines stay frozen while paused.
EOF
)"
```

### Issue 3
```bash
gh issue create --title "[Bug] Sequential checkpoint check soft-locks lap progression if a single checkpoint is missed" --label "good first issue,bug,help wanted" --body "$(cat <<'EOF'
**Difficulty Tier:** Good First Issue

### Problem Statement
In `scripts/race/RaceManager.gd` (`_on_checkpoint_body_entered()`, lines `204–237`), line `218` comments `# Allow passing expected checkpoint (or next one if missed slightly)`, yet line `219` strictly checks `if cp_idx == st.next_checkpoint:`. Missing a single checkpoint (e.g., on a jump or bump) permanently soft-locks lap progression.

Additionally, `_finalize_results()` (lines `313–316`) estimates unfinished AI finish times using `(float(total_laps) * 1000.0 - st.total_progress)`, which becomes negative whenever an AI racer is on the final lap with `checkpoints_passed_this_lap > 0`, clamping `progress_gap` to `1.0` second regardless of actual distance behind.

### Proposed Solution
1. Allow 1-checkpoint forward tolerance in `_on_checkpoint_body_entered()` (`cp_idx == st.next_checkpoint` or `(st.next_checkpoint + 1) % cp_count`) while requiring sufficient checkpoints passed before counting lap completion at checkpoint `0`.
2. Estimate `progress_gap` in `_finalize_results()` against `float(total_laps) * 1000.0 + float(cp_count) * 10.0`.

### Acceptance Criteria
- [ ] Missing one intermediate checkpoint and hitting the next advances `next_checkpoint` cleanly without soft-locking.
- [ ] Skipping directly to checkpoint `0` cannot grant a free lap.
- [ ] Unfinished final-lap AI finish estimates scale monotonically with remaining progress.
- [ ] `TestRunner.gd` passes cleanly.
EOF
)"
```

### Issue 4
```bash
gh issue create --title "[Enhancement] Add analog throttle/brake strength and stick deadzone to PlayerInputSource (plus docs/TestRunner track_id check)" --label "good first issue,enhancement,help wanted" --body "$(cat <<'EOF'
**Difficulty Tier:** Good First Issue

### Problem Statement
In `scripts/player/PlayerInputSource.gd`:
- Lines `58–59` use binary `Input.is_action_pressed()` for `accelerate` and `brake` instead of `Input.get_action_strength()`, ignoring analog triggers.
- Lines `60` and `66` lack a stick deadzone, and pressing both `steer_left` and `steer_right` cancels `kb_steer` to `0.0` (`absf(kb_steer) <= 0.01`) and falls through to `touch_steer` / `use_gyro`.
- `reset_touch_state()` (lines `30–37`) does not reset `_smooth_steer` or `_accel_smooth` (lines `16–17`).
- In `scripts/systems/TestRunner.gd` (lines `63–81`), the 5-track loop does not assert `track.get("track_id") == track_id`, and `docs/` lacks a brief note on `TestRunner.gd` checks.

### Proposed Solution
Use `Input.get_action_strength()` for throttle/brake, apply a configurable stick deadzone, prevent simultaneous left+right steering fallthrough, reset `_smooth_steer` and `_accel_smooth` in `reset_touch_state()`, and add `track_id` verification in `TestRunner.gd` plus documentation in `docs/`.

### Acceptance Criteria
- [ ] Analog `accelerate`/`brake` strengths are respected via `Input.get_action_strength()`.
- [ ] Configurable deadzone with smooth rescaling is applied to analog steering.
- [ ] Simultaneous `steer_left` + `steer_right` outputs `0.0` without falling through to touch/gyro.
- [ ] `reset_touch_state()` clears `_smooth_steer` and `_accel_smooth`.
- [ ] `TestRunner.gd` asserts `track.get("track_id") == track_id` across all 5 tracks and `docs/` documents the test check.
EOF
)"
```

### Issue 5
```bash
gh issue create --title "[Enhancement] Add gyroscope neutral-tilt calibration and configurable deadzone for Android steering" --label "enhancement,help wanted" --body "$(cat <<'EOF'
**Difficulty Tier:** Intermediate Issue

### Problem Statement
- `scripts/player/PlayerInputSource.gd` (lines `70–87`) calculates tilt steering relative to `grav.x == 0` with a hardcoded `0.06` deadzone and no neutral-angle calibration.
- `scripts/systems/SaveManager.gd` (line `54`) persists `"gyro_sensitivity": 1.4`, but `scripts/ui/MainMenu.gd` (`_build_settings_modal()`, lines `384–430`) has no slider for `gyro_sensitivity`, no deadzone slider, and no neutral-tilt calibration button.

### Proposed Solution
1. Add `gyro_deadzone` and `gyro_neutral_offset` to `SaveManager.gd` and `PlayerInputSource.gd` with a `calibrate_gyro_neutral()` helper.
2. Subtract the calibrated neutral baseline before applying sensitivity and deadzone in `PlayerInputSource.get_input_packet()`.
3. Expose `Gyro Sensitivity`, `Gyro Deadzone`, and `Calibrate Tilt` controls in `MainMenu._build_settings_modal()` (and optionally `RaceHUD` pause menu).

### Acceptance Criteria
- [ ] `SaveManager` persists `gyro_sensitivity`, `gyro_deadzone`, and `gyro_neutral_offset`.
- [ ] `MainMenu` Settings modal exposes sensitivity, deadzone, and calibration controls.
- [ ] `PlayerInputSource` applies calibrated offset and configurable deadzone accurately in both landscape orientations.
EOF
)"
```

### Issue 6
```bash
gh issue create --title "[Bug] AI obstacle avoidance raycasts ignore banana peels and printer jams (collide_with_areas = false)" --label "bug,enhancement,help wanted" --body "$(cat <<'EOF'
**Difficulty Tier:** Intermediate Issue

### Problem Statement
In `scripts/ai/AIInputSource.gd` (`_compute_avoidance_offset()`, lines `162–190`), `q_l` and `q_r` include Layer 4 (`1 << 3`, Obstacles) in their collision mask (line `176`), but leave `collide_with_areas` at its `false` default. Because `DeployedObstacle` (`scripts/race/DeployedObstacle.gd`, lines `1–25`) is an `Area3D` on Layer 4, AI raycasts ignore banana peels and printer jams. Additionally, there is no center forward raycast and no vertical tolerance for multi-level `UndergroundParkingMap` (`scripts/race/UndergroundParkingMap.gd`).

### Proposed Solution
Enable `collide_with_areas = true`, add a center forward raycast with clearance-based directional steering, and filter/align raycasts with vertical tolerance for ramps and stacked parking decks.

### Acceptance Criteria
- [ ] AI avoidance raycasts set `collide_with_areas = true` and detect `DeployedObstacle` hazards.
- [ ] Center forward ray detects hazards dead-ahead and steers toward the clearer side.
- [ ] Multi-level `UndergroundParkingMap` ramps/decks do not trigger false cross-level avoidance hits.
- [ ] `TestRunner.gd` passes across all tracks.
EOF
)"
```

### Issue 7
```bash
gh issue create --title "[Bug] High-speed wall collisions retain inward velocity and skip reciprocal racer knockback" --label "bug,help wanted" --body "$(cat <<'EOF'
**Difficulty Tier:** Intermediate Issue

### Problem Statement
In `scripts/player/ChairController.gd` (`_handle_collisions()`, lines `403–424`), bounce velocity is calculated as `velocity.x = pre_vel.x * 0.68 + bounce.x` (and `z`) without projecting out the inward normal component first. At impacts above `~7.78 m/s`, `pre_vel * 0.68` outweighs `bounce`, leaving net velocity pointing into the wall. Furthermore, `col.get_collider()` is never checked, so colliding with another `ChairController` applies zero reciprocal knockback to the struck racer.

### Proposed Solution
1. Project `pre_vel` onto the collision plane (`pre_vel.slide(normal)`) before adding outward bounce.
2. When `col.get_collider()` is another `ChairController`, apply reciprocal knockback along `-normal` and trigger flinch/impact feedback on the target chair.

### Acceptance Criteria
- [ ] Wall impacts project out inward velocity via `pre_vel.slide(normal)` so `velocity.dot(normal) > 0` after bounce.
- [ ] Racer-to-racer impacts apply reciprocal knockback and visual/impact feedback to the struck `ChairController`.
- [ ] Cooldown prevents multi-frame jitter during prolonged contact.
EOF
)"
```

### Issue 8
```bash
gh issue create --title "[Bug] Non-atomic save writes risk progress loss on crash and lack SAVE_VERSION migration" --label "bug,enhancement,help wanted" --body "$(cat <<'EOF'
**Difficulty Tier:** Intermediate Issue

### Problem Statement
In `scripts/systems/SaveManager.gd`:
- `save_data()` (lines `86–93`) writes directly to `SAVE_PATH` with `FileAccess.WRITE`, risking truncation on crash.
- `load_data()` (lines `77–81`) overwrites corrupt saves with defaults immediately without `.bak` fallback.
- `_merge_defaults()` (lines `108–116`) does not validate non-Dictionary field types.
- `SAVE_VERSION` (line `9`) is stored but no migration runs when loading older versions.

### Proposed Solution
Write saves atomically via `.tmp` + `.bak` rotation, fall back to `.bak` on parse failure, validate loaded field types in `_merge_defaults()`, and implement versioned migration up to `SAVE_VERSION`.

### Acceptance Criteria
- [ ] `save_data()` uses `.tmp` write + `.bak` rotation + atomic rename.
- [ ] `load_data()` recovers from `.bak` when primary save is corrupt.
- [ ] `_merge_defaults()` validates types and safely handles JSON float-to-int numeric values.
- [ ] `SAVE_VERSION` migration hook upgrades older save schemas cleanly.
EOF
)"
```

### Issue 9
```bash
gh issue create --title "[Performance] Move procedural WAV audio synthesis off main thread and eliminate loop seam clicks" --label "enhancement,help wanted" --body "$(cat <<'EOF'
**Difficulty Tier:** Advanced Issue

### Problem Statement
In `scripts/systems/AudioManager.gd`:
- `_ready()` (lines `23–26`) calls `_generate_all_streams()` (lines `180–195`) synchronously on the main thread, synthesizing 430k+ samples at startup.
- Looping generators (`caster_roll`, `drift_screech`, `boost_loop`, `office_ambience`, `race_music`, `menu_music`) and `_make_wav(..., true)` (lines `198–213`) have filter-init transients, non-integer cycle counts (e.g. `23 Hz * 0.8s = 18.4` in `drift_screech`), and no crossfade/phase alignment, causing loop seam clicks.
- `_setup_players()` (lines `42–69`) leaves all players on `"Master"` instead of dedicated `"Music"` and `"SFX"` `AudioServer` buses.

### Proposed Solution
Offload heavy stream synthesis to a background worker (`WorkerThreadPool`/`Thread`) with safe `_exit_tree()` teardown, crossfade/phase-align looping WAVs, and route players through dedicated `"Music"` and `"SFX"` `AudioServer` buses.

### Acceptance Criteria
- [ ] Heavy race/music WAV synthesis runs off the main thread without startup stutter or leaked threads/objects on exit.
- [ ] All 6 looping WAV streams wrap seamlessly without audible clicks or pops.
- [ ] `AudioServer` `"Music"` and `"SFX"` buses are created and wired to all players.
- [ ] `TestRunner.gd` passes with zero ObjectDB leaks.
EOF
)"
```

### Issue 10
```bash
gh issue create --title "[Enhancement] Implement dynamic resolution scaling, Android GPU auto-preset, and extended TestRunner coverage across Maps 2-5" --label "enhancement,documentation,help wanted" --body "$(cat <<'EOF'
**Difficulty Tier:** Advanced Issue

### Problem Statement
- `scripts/systems/GraphicsManager.gd`: `_ready()` (lines `55–61`) has a comment to auto-select Android presets on first launch but implements no GPU/device-tier detection; `scaling_3d_scale` is only applied statically despite the header doc claiming dynamic resolution scaling; and `apply_to_subviewport()` (lines `121–132`) omits `fog_enabled` and `shadow_bias` compared to `apply_to_scene()` (lines `99–118`).
- `scripts/systems/TestRunner.gd`: lines `63–81` check waypoint/checkpoint counts across all 5 tracks, but never assert `track_id` match, only run gameplay driving checks on Map 1 (`corporate_office`), and do not test `SaveManager` round-trip persistence.

### Proposed Solution
1. Add Android GPU/device-tier first-launch detection and runtime frame-time-driven dynamic `scaling_3d_scale` adjustment in `GraphicsManager.gd`.
2. Align `apply_to_subviewport()` with `apply_to_scene()` (`fog_enabled`, `shadow_bias`).
3. Expand `TestRunner.gd` to validate `track_id`, driving, grounding, and lap/checkpoint completion across Maps 1–5 plus `SaveManager` persistence, and update `docs/PERFORMANCE_REPORT.md`.

### Acceptance Criteria
- [ ] First-launch Android preset selection adapts to GPU/device tier when no user preset is saved.
- [ ] Dynamic resolution scaler steps `scaling_3d_scale` down under sustained frame-time pressure and recovers with hysteresis.
- [ ] `apply_to_subviewport()` sets `fog_enabled` and `shadow_bias`.
- [ ] `TestRunner.gd` verifies `track_id`, driving, grounding, and lap progression across all 5 maps plus `SaveManager` round-trip, exiting `0`.
- [ ] `docs/PERFORMANCE_REPORT.md` documents dynamic scaling and expanded test coverage.
EOF
)"
```
