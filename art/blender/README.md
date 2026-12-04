# RUD Blender Sources (`art/blender/`)

Two editable **Blender 5.3** character projects are included so you can tweak or swap between both designs:

## 1. Classic Mascot RUD (`rud_classic.blend`) — *Active Default*
Modeled after `references/characters/Rud_ Small Brain, Big Adventure.png` (clean, studio mascot design for kids' games):
- **Features:** Isotropic low-poly egg-potato body (`#E2A856`), large close-set asymmetrical eyes with glossy pupils & white catchlights, recessed happy open `'D'` mouth with `#D66853` coral tongue & beveled single buck tooth, dynamic `BrowR`/`BrowL` expression brows, outward A-pose mitten arms, V-spread paddle sprout leaves, and beveled flat-soled boots.
- **Exported GLB:** `game/assets/models/rud_classic.glb` → used by `game/scenes/player/rud_classic_model.tscn` & `player_rud_classic.tscn`.
- **Re-export after editing:**
  - Inside Blender: select collection **`RUD_Classic_Export`** → **Collection Properties** → **Export All**, OR run:
    ```powershell
    & "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background art/blender/rud_classic.blend --python art/blender/export_rud_classic_glb.py
    ```

## 2. Adventurer Cape RUD (`rud_character.blend`) — *Alternate Outfit*
Modeled after `references/characters/Rud_ Small Brain, Big Adventure-1.png`:
- **Features:** Red adventurer scarf + solidified curved cape and leather belt with hollow gold buckle.
- **Exported GLB:** `game/assets/models/rud_character.glb` → used by `game/scenes/player/rud_model.tscn` & `player_rud.tscn`.
- **Re-export after editing:**
  ```powershell
  & "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background art/blender/rud_character.blend --python art/blender/export_rud_glb.py
  ```

*(In-game tip: Press **Esc → Options → Swap RUD (Classic <-> Cape)** to hot-swap between both playable versions anytime!)*
