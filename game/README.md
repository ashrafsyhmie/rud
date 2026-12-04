# RUD Godot 4 Project (`game/`)

 Chaotic Backyard vertical slice for **RUD: The Knowledge Adventure**.

## Running the Game
1. Install **Godot 4.3+** (Standard GDScript build).
2. Open `game/project.godot` in the Godot Project Manager and press **F5** (or run `godot --path game`).

## Running Headless Deterministic Tests
Run the standalone headless test runner from the repository root once `godot` is on `PATH`:
```powershell
godot --headless --path game -s res://tests/run_tests.gd
```
