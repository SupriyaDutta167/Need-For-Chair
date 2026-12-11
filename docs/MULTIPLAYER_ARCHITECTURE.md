# NEED FOR CHAIRS — Phase 2 Future Online Multiplayer & Cloud Architecture

> **Status:** Phase 1 (Offline-First) is fully implemented and completely independent of internet connectivity. This document defines the technical integration blueprint for Phase 2 online multiplayer without rewriting core gameplay, physics, or UI.

---

## 1. Existing Modular Boundaries (Already Prepared in Phase 1)

The Phase 1 codebase cleanly decouples simulation, input, race state, and persistence:

| Module | Phase 1 Script | Phase 2 Extension Point |
| :--- | :--- | :--- |
| **Input Contract** | `scripts/player/ChairInputPacket.gd` | Identical serializable 7-field input frame (`throttle`, `brake`, `steer`, `drift`, `boost`, `jump`, `use_powerup`) sent over ENet/WebRTC/WebSocket at tick rate. |
| **Input Provider** | `scripts/player/InputSource.gd` | Add `NetworkInputSource` subclass alongside `PlayerInputSource` and `AIInputSource`. |
| **Chair Physics** | `scripts/player/ChairController.gd` | Purely consumes `ChairInputPacket` + exposes `set_safe_transform()` and deterministic physics state for client prediction / reconciliation. |
| **Session Builder** | `scripts/systems/SessionManager.gd` | Extend `SessionMode` with `ONLINE_PUBLIC_MATCHMAKING` and `ONLINE_PRIVATE_ROOM`; construct `ParticipantSpec` array from lobby roster. |
| **Race Orchestrator** | `scripts/race/RaceManager.gd` | Already keyed by `participant_id` and `ParticipantSpec`; add server-authoritative checkpoint/lap confirmation hooks. |
| **Persistence** | `scripts/systems/SaveManager.gd` | Add `CloudPersistenceAdapter` implementing `load_profile()` / `save_profile()` with `updated_unix` last-write-wins or server merge. |

---

## 2. Server-Authoritative Racing Session Design

### 2.1 Tick & Replication Model
- **Physics Tick Rate:** 60 Hz locally; **20–30 Hz** authoritative server snapshot broadcast (`state_seq`, `server_time`, per-racer `position`, `rotation_y`, `velocity`, `boost_energy`, `held_powerup`).
- **Client-Side Prediction & Reconciliation (Local Player):**
  - Local `ChairController` runs `PlayerInputSource` immediately with zero input lag.
  - Each `ChairInputPacket` is stamped with `input_seq` and buffered in a ring buffer (`64` ticks).
  - When a server snapshot arrives containing `last_ack_seq`, if the local position diverges from the server position beyond `0.35m`, snap/blend to server state and replay unacknowledged inputs from the ring buffer.
- **Entity Interpolation (Remote Players):**
  - Remote racers (`spec.is_remote_network == true`) receive a `NetworkInputSource` or snapshot interpolator buffering the last 2–3 server states (`100ms` interpolation delay) to render smooth wheel spin, caster swivel, and leaning animations without jitter.

### 2.2 Anti-Cheat & Server Validation
- **Checkpoint & Lap Authority:** Only the server validates `Area3D` checkpoint crossings (`RaceManager._on_checkpoint_body_entered`) and records official lap/finish timestamps.
- **Speed & Boost Bounds:** Server runs `ChairCatalog.compute_effective_stats()` from the authenticated player profile rather than trusting client-declared stats; velocity magnitude is clamped against `(max_speed * 1.28 * 1.12) + tolerance`.
- **Power-Up Authority:** Server generates pickup grants (`PowerUpPickup`) and spawns `DeployedObstacle` hazards (`banana_peel`, `printer_jam`), broadcasting spawn/despawn events reliably.

---

## 3. Cloud Infrastructure, Authentication & Matchmaking

### 3.1 Recommended Backend Stack
- **Control Plane (HTTPS/REST + WebSockets):** Nakama (open-source, Godot-friendly) or custom Go/Rust API + PostgreSQL + Redis.
- **Authoritative Race Servers (UDP / ENet or WebRTC):** Dedicated headless Godot 4.8 Linux server containers (`--headless`) orchestrated via Agones / Kubernetes or Edgegap.

### 3.2 Authentication & Player Profiles
- **Anonymous Device-ID + Upgradeable Auth:** Bind existing offline `SaveManager` profile (`user://need_for_chairs_save.json`) to Google Play Games Services (Android) or OAuth token on first opt-in sign-in.
- **Conflict Resolution:** Compare `updated_unix` and monotonic `career_stage` / `unlocked_chairs` union so offline progress earned on flights/subways is never lost when syncing to cloud.

### 3.3 Matchmaking & Private Rooms
- **Public Matchmaking:** Match by MMR/rating + Chair Tier (`intern_chair`..`ceo_throne`) or Open Class; fill empty slots after 12s with `AIInputSource` bots so races always launch quickly.
- **Private Rooms:** 6-character alphanumeric room code (`ROOM-4829`) allowing host to pick Track (`corporate_office`..`executive_floor`), Lap Count, Difficulty (for backfill bots), and invite friends via Android App Links / deep links.

### 3.4 Online Leaderboards
- Per-track Best Lap and Best Race Time leaderboards partitioned by `(track_id, chair_tier)`.
- Server submits verified finish times directly from the authoritative race server instance (never from client telemetry) to prevent time spoofing.

---

## 4. Phased Rollout Checklist
1. Implement `CloudPersistenceAdapter` + Google Play Games silent sign-in.
2. Add `NetworkInputSource` + `ENetMultiplayerPeer` snapshot replication on `RaceScene`.
3. Deploy headless Godot 4.8 Docker race server image (`--headless --server`).
4. Add Nakama/REST matchmaking + Private Room UI behind a feature flag (keeping offline mode 100% functional without login).
