# Testing
## Documented Test Hardware
- **CPU:** AMD Ryzen 5 5500U with Radeon Graphics (6 cores / 12 logical processors)
- **GPU:** Integrated AMD Radeon(TM) Graphics (`gl_compatibility` renderer)
- **RAM:** 16 GB class (15.34 GB usable)
- **OS:** Windows

## Current Test Execution Status
- **Engine verified:** `Godot Engine v4.7.2.stable.official.ed1daf0bf` (`Godot.exe`)
- **Automated headless suite (`game/tests/run_tests.gd`):** **EXECUTED — PASS (`62 passed, 0 failed`, exit code `0`, 0 errors/warnings)** on 2026-12-04 (covers all 6 playable worlds — `BackyardSlice`, `ForgottenJungleSlice`, `LostTempleSlice`, `MadLaboratorySlice`, `FrozenKingdomSlice`, `IllusionForestSlice` + `NatureTestScene` — standalone 3D scenic Main Menu with Learning Mastery Report & CSV export (`FR-10`), live 3D **Customize RUD** milestone wardrobe (`FR-12`), Learner Age-Band presets (`FR-09`), Supervisor Telemetry HUD + live FPS (`FR-13`, `NFR-01`), procedural cartoon `SfxService` (`FR-11`), Style Guide UI, both Blender RUD scenes, `T01`–`T14` seeded challenge verification, `Arch-1`–`Arch-3` registry/signal/atomic-rename contracts, `Ending-1`–`Ending-2` Grand Finale storybook flow, `NoRepeat-1` boss prompt deduplication, `NFR01-FPS` telemetry, and `Bow-1` ranged `ArrowProjectile` physics isolation).
- **Headless full-scene smoke test (`res://scenes/main/game_root.tscn`, `--quit-after 5`):** **EXECUTED — PASS (exit code `0`, 0 errors)** on 2026-12-04.
- **Re-run command:**
  ```powershell
  & "C:\Users\Rudy\Desktop\Apps\Godot.exe" --headless --path game -s res://tests/run_tests.gd
  ```

## Automated & Manual Test Cases
- **T01 (`run_tests.gd`):** Arithmetic generator across 400 seeded runs (tiers 1–4, ages 5–12) yields 3 unique options, 1 correct answer and zero division-by-zero cases.
- **T02 (`run_tests.gd`):** Correct answer applies boss damage once per `attempt_id`; duplicate submissions are ignored.
- **T03 (`run_tests.gd`):** Incorrect/timeout damage clamps player HP to `[0, max_hp]`; `Safety Shield` blocks one mistake.
- **T04 (`run_tests.gd`):** Challenge timer pauses during 2-card upgrade selection and when the pause menu is open.
- **T05 (`run_tests.gd`):** Selecting one card mutates only that ability; percentage bonuses cap at `+150%` (`base 10 -> max 25`); healing clamps at `max_hp`.
- **T06 (`run_tests.gd`):** Untimed mode (`untimed_mode = true`) offers two distinct eligible non-time cards across 200 seeded draws.
- **T07 (`run_tests.gd`):** Boss victory world unlock (`forgotten_jungle`) persists across `SaveService` reload.
- **T08 (`run_tests.gd`):** Corrupted JSON save recovers cleanly from `.bak` backup without crashing.
- **T09 (`run_tests.gd`):** `DifficultyService` keeps `learning_tier` (`1..4`) and `combat_tier` (`1..3`) bounded and independent without penalizing untimed mode.
- **Priority & Retry Rules (`run_tests.gd`):** Killing blow that also levels up RUD resolves `VICTORY` before offering the earned upgrade; `prepare_retry()` retains upgrades while `reset_for_new_run()` resets them.
- **T10 (`run_tests.gd`):** `PatternGenerator` across 400 seeded runs (tiers 1–4) yields 3 unique options, 1 correct answer, and zero conflicting elementary sequence rules; `ForgottenGuardianActor` sheds orbiting stone armor plates on solved sequences while remaining immune to ordinary weapon hits.
- **T11 (`run_tests.gd`):** `LogicGenerator` across 400 seeded runs (tiers 1–4) yields 3 unique options, valid answers, hints, and explanations; `RiddleMasterActor` illuminates orbiting puzzle seals on solved riddles while remaining immune to ordinary weapon hits.
- **T12 (`run_tests.gd`):** `ScienceGenerator` across 400 seeded runs (tiers 1–4) yields 3 unique options, kid-safe scientifically accurate answers, hints, and explanations; `ProfessorGooActor` drops orbiting glass containment shields on solved experiments while remaining immune to ordinary weapon hits.
- **T13 (`run_tests.gd`):** `SudokuGenerator` across 400 seeded runs (tiers 1–4) verifies valid givens, a strictly unique `4x4` solution (`count_solutions == 1`), and 3 unique options; `FrostKingActor` shatters orbiting crystalline ice shields on valid placements while remaining immune to ordinary weapon hits.
- **T14 (`run_tests.gd`):** `VisualDiffGenerator` across 400 seeded runs (tiers 1–4) verifies paired annotated scenes (`A..D`), structural icon/quantity differences (zero color-only cues), deduplicated target counting (each region counted at most once), and 3 distinct options; `CopycatBossActor` sheds orbiting holographic decoy illusions on correct discoveries while remaining immune to ordinary weapon hits.
- **T12–T13 (Manual Godot Playtest once Godot 4 is installed):** Verify keyboard/mouse navigation (`WASD`, `1/2/3`, `H`, `Esc`), heart + numeric HUD contrast, full Backyard playthrough, and >= 30 FPS (target 60 FPS) on Ryzen 5 5500U.

