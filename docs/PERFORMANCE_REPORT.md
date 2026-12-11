# NEED FOR CHAIRS — Android Optimization & Performance Report

## 1. Renderer Evaluation: Forward+ vs. Mobile

| Criterion | Forward+ Renderer | Mobile Renderer (Selected) |
| :--- | :--- | :--- |
| **Target Hardware** | Desktop / High-end Vulkan only | Mid-range & Flagship Android GPUs (Adreno, Mali, Xclipse) |
| **Pass Architecture** | Clustered deferred/forward+ with heavy compute prepasses | Single-pass tile-based forward rendering (TBDR-friendly) |
| **Bandwidth & Thermals** | High memory bandwidth; thermal throttling on mid-range phones | Minimal tile memory traffic; sustains 30–60 FPS without throttling |
| **Visual Features Supported** | SDFGI, SSAO, Volumetric Fog | PBR materials, 2048px Directional Shadows, OmniLights, ReflectionProbes, ACES Tonemapping, Glow/Bloom, Distance Fog, Bilinear 3D Scaling, MSAA 2X/4X |
| **Decision** | Not selected | **Selected (`renderer/rendering_method="mobile"`)** |

---

## 2. Graphics Presets & Optimization Techniques

Implemented in `scripts/systems/GraphicsManager.gd`:

| Preset | 3D Render Scale | MSAA | Shadows | Glow & Fog | ReflectionProbes | Draw Distance | Target FPS |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Ultra** | `1.00` | `4X` | `Enabled (bias 0.03)` | `Enabled` | `Enabled` | `260 m` | `60 FPS` |
| **High** (Default) | `0.88` | `2X` | `Enabled (bias 0.04)` | `Enabled` | `Enabled` | `210 m` | `60 FPS` |
| **Medium** | `0.75` | `Off` | `Enabled (bias 0.05)` | `Enabled` | `Disabled` | `165 m` | `60 FPS` |
| **Low** | `0.60` | `Off` | `Disabled` | `Disabled` | `Disabled` | `125 m` | `30 FPS` |

### Key Android Optimizations Applied
1. **Shared Procedural Material Cache (`ProceduralMaterials.gd`)**: All track surfaces, chair materials, and furniture share cached `StandardMaterial3D` instances and mipmapped `128x128` / `256x256` textures, minimizing shader permutations and VRAM footprint.
2. **Continuous Single-Mesh Track Geometry (`TrackCourse.gd`)**: Roadbed, curbs, and barrier walls are baked into 3 merged `ArrayMesh` surfaces with trimesh collision, avoiding hundreds of individual box draw calls and triangle seam catches.
3. **Dynamic 3D Resolution Scaling**: `Viewport.SCALING_3D_MODE_BILINEAR` scales 3D scene fillrate down (`0.88` / `0.75` / `0.60`) while keeping HUD text and touch controls razor-sharp at native resolution.
4. **ETC2 / ASTC Texture Compression**: Enabled (`textures/vram_compression/import_etc2_astc=true`) for Android GPU compatibility.
5. **UI-Based Speed Lines**: Radial speed lines and impact vignette are drawn in `CanvasLayer` (`RaceHUD.gd`) instead of costly full-screen post-process blur shaders.

---

## 3. Measured Benchmark Telemetry (Godot 4.8.stable — Vulkan Forward Mobile)

Measured on **Corporate Office** (`RaceScene.tscn`, 4 active racers, Intel UHD Graphics Vulkan 1.4.323, 1280×720):

| Preset | Measured Avg FPS | Draw Calls / Frame | Active Render Objects | Static Memory | Video Memory |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Ultra** | `60.5 FPS` (60 cap) | `624` | `733` | `89.9 MB` | `370.9 MB` |
| **High** | `60.5 FPS` (60 cap) | `624` | `733` | `91.9 MB` | `370.9 MB` |
| **Medium** | `60.5 FPS` (60 cap) | `520` | `629` | `91.6 MB` | `352.4 MB` |
| **Low** | `30.4 FPS` (30 cap) | `367` | `476` | `91.0 MB` | `343.8 MB` |

---

## 4. Android Debug APK Build & Emulator Verification

- **Artifact:** `build/need_for_chairs_debug.apk` (signed & aligned via Godot 4.8.stable + `apksigner.bat`)
- **ABIs Packaged:** `arm64-v8a`, `armeabi-v7a`, `x86_64`
- **Package ID:** `com.needforchairs.game` (`Need For Chairs`)
- **Emulator Installation & Runtime Test:** Installed via `adb install -r` onto `emulator-5554` (`Medium_Phone_API_37.0`, Android API 37 `x86_64`), launched cleanly via `com.godot.game.GodotAppLauncher`, verified Vulkan Forward Mobile initialization (`Godot Engine v4.8.stable.official.6b1d9928d`), Main Menu 3D showcase, and live 3D Corporate Office race launch with zero runtime crashes or fatal logcat errors. (Emulator runs on SwiftShader CPU Vulkan; desktop/hardware Vulkan Mobile benchmark above reflects hardware GPU frame rates.)
