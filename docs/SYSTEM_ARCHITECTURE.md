# System Architecture

## 1. Architectural Overview
`RUD: The Knowledge Adventure` is built as a modular, offline-first **Godot 4.7 (`gl_compatibility`)** 3D application in `game/` using strictly typed GDScript, reusable `.tscn` actor/UI scenes, `.tres` data resources, and signal-driven decoupling so **combat resolution never depends on subject-specific puzzle code**.

```
main_menu.tscn (MainMenuScene: 3D Scenic Diorama + Signpost + Customize RUD + Learning Report)
      │  SceneLaunchState (world_id, skin, weapon, age_band)
      ▼
game_root.tscn (GameRoot Orchestrator)
 ├── WorldContainer (Node3D)
 │    ├── ChaoticBackyard / ForgottenJungle / LostTemple / MadLaboratory / FrozenKingdom / IllusionForest
 │    ├── PlayerRud (CharacterBody3D + RudModel GLB + modular SwordWeapon [Layer 3 mask only])
 │    ├── Ordinary Enemies (AngryCarrot FSM subclasses + Hurtbox3D [Layer 3] + Hitbox3D [Layer 2])
 │    └── BossEncounterController (ArenaTrigger + BossActor [zero Hurtbox3D] + Challenge/Draft state machine)
 ├── Domain Services (RefCounted / Node)
 │    ├── Challenge Generators: Arithmetic, Pattern, Logic, Science, Sudoku (4x4), VisualDiff
 │    ├── CombatResolver (single-attempt-ID guard, +150% cap integration, streak & shield logic)
 │    ├── UpgradePoolService & UpgradeState (6-card `.tres` pool, untimed filter, XP leveling)
 │    ├── DifficultyService (independent learning_tier [1..4] & combat_tier [1..3] rolling windows)
 │    ├── SessionMetricsRecorder (zero-PII per-skill telemetry + anonymous CSV/JSON export)
 │    ├── SaveService (atomic `.tmp` -> `.bak` -> `user://rud_save_v1.json` recovery)
 │    └── SfxService (procedural 16-bit PCM cartoon WAV synthesis on Master bus)
 └── UILayer (CanvasLayer — Style-Guide Unified Theme)
      ├── HudPanel (5 Hearts + numeric HP, Lv/XP bar, controls pill, supervisor telemetry badge)
      ├── ChallengePanel (3-option equation plaque + 4x4 Sudoku grid widget + Paired-Scene Diff widget)
      ├── UpgradeDraftPanel (2-card ability choice modal)
      ├── OutcomeOverlay (Victory, Retry, and Chapter Complete modals)
      └── PauseSettingsMenu (Accessibility, Age Band, Audio sliders, and Developer Debug Sandbox)
```

## 2. Physics & Combat Layer Separation (`FR-02`, `FR-04`)
- **Layer 1 (`1`):** Static World Environment & Hazards
- **Layer 2 (`2`):** `PlayerRud` (`PlayerHurtbox`)
- **Layer 3 (`4`):** Ordinary Enemies (`Hurtbox3D` on all 25 ordinary enemy types)
- **Layer 5 (`16`):** Checkpoints, Arena Triggers, and Exit Portals
- **Boss Immunity Guarantee:** Player weapons mask **only Layer 3 (`4`)** and all 6 Guardian boss actors omit `Hurtbox3D` entirely, guaranteeing at the physics-engine level that bosses can only be damaged through validated `ChallengeResult` events.

## 3. Directory Structure (`game/`)
- `scenes/main/` — `main_menu.tscn` (entry scene) and `game_root.tscn` (world/session orchestrator)
- `scenes/player/`, `scenes/enemies/`, `scenes/bosses/`, `scenes/worlds/`, `scenes/ui/` — Modular `.tscn` scenes
- `scripts/core/`, `scripts/combat/`, `scripts/challenges/`, `scripts/bosses/`, `scripts/enemies/`, `scripts/worlds/`, `scripts/progression/`, `scripts/difficulty/`, `scripts/analytics/`, `scripts/save/`, `scripts/ui/` — Typed GDScript classes
- `resources/upgrades/` & `resources/worlds/` — Data-driven `.tres` `UpgradeCardData` and `WorldConfigData` definitions
- `assets/models/` — Blender 5.3 exported `.glb` character (`rud_classic.glb`, `rud_character.glb`) and normalized low-poly environment props
- `tests/run_tests.gd` — Zero-dependency deterministic headless test runner (`50+` assertions across `T01`–`T14`)
