# RUD: The Knowledge Adventure

A modular **Godot 4** 3D puzzle-action game-based learning (GBL) prototype for primary school children (ages 5–12), developed as a Software Engineering Final Year Project (FYP).

---

## Key Features Demonstrated
- **3D Scenic Main Menu & Live Wardrobe (`main_menu.tscn`):** Interactive 3D cottage meadow signpost menu with **Level Select**, **Customize RUD** (`5` hero skins + `3` weapons: *Wooden Sword*, *Timber Axe*, *Sprout Bow*), **Monster Index** (`31` enemies & bosses), **Learning Progress Report** (with anonymous CSV export), and **Settings**.
- **Knowledge-Exclusive Boss Combat (`FR-03`, `FR-04`):** Ordinary weapons clear map minions for XP, while Guardians are immune to weapon hits and can only be defeated by solving educational challenges with worked explanations, hints, and 2-card roguelite upgrades.
- **6 Playable Worlds & Challenge Modules:**
  1. **Chaotic Backyard** — *Arithmetic (`+`, `-`, `×`, `÷`)* vs. **Pumpkin King** (`120 HP`)
  2. **Forgotten Jungle** — *Number Patterns* vs. **Forgotten Guardian** (`150 HP`)
  3. **Lost Temple** — *Logic & Memory Riddles* vs. **Riddle Master** (`180 HP`)
  4. **Mad Laboratory** — *Kid-Safe Virtual Science* vs. **Professor Goo** (`200 HP`)
  5. **Frozen Kingdom** — *4×4 Mini-Sudoku (Unique Solution)* vs. **Frost King** (`220 HP`)
  6. **Illusion Forest** — *Paired-Scene Find-the-Difference* vs. **The Copycat** (`240 HP`)
- **Decoupled Adaptive Difficulty & Accessibility (`FR-09`, `FR-11`):** Independent `Learning Tier (1–4)` and `Combat Tier (1–3)` adaptation, Learner Age-Band presets (*Ages 5–7*, *8–9*, *10–12*), `Untimed Mode`, `Reduced Motion`, procedural cartoon `SfxService`, and a **Supervisor Debug Telemetry Mode**.

---

## Repository Layout
- `game/` — Complete Godot 4.7 project (`project.godot`, typed GDScript modules, `.tscn` 3D worlds/actors/UI, `.tres` configs, `.glb` assets, and `tests/run_tests.gd`).
- `art/blender/` — Editable Blender 5.3 character & environment conversion scripts (`rud_classic.blend`, `rud_character.blend`).
- `docs/` — Formal SRS (`SOFTWARE_REQUIREMENTS.md`), architecture (`SYSTEM_ARCHITECTURE.md`), decision register (`DECISIONS.md`), and test plan (`TESTING_PLAN.md`).
- `references/` — Read-only character turnaround and UI style guide reference boards.
- `backend/` & `dashboard/` — Optional future placeholders (not required for offline game execution).

---

## How to Run & Test
1. **Play the Game:** Open `game/project.godot` in **Godot 4.7+** and press **F5** (launches `res://scenes/main/main_menu.tscn`), or run from PowerShell:
   ```powershell
   & "C:\Users\Rudy\Desktop\Apps\Godot.exe" --path game
   ```
2. **Run the Automated Headless Test Suite (`T01`–`T14`):**
   ```powershell
   & "C:\Users\Rudy\Desktop\Apps\Godot.exe" --headless --path game -s res://tests/run_tests.gd
   ```
