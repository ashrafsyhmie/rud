# Game Assets (`game/assets/`)

| Path | Source / Author | In-Game Role & License Note |
|---|---|---|
| `models/rud_classic.glb` | Original project asset built in **Blender 5.3** from `art/blender/rud_classic.blend` | **Active default playable RUD** (`scenes/player/player_rud_classic.tscn`), modeled after `Rud_ Small Brain, Big Adventure.png`. |
| `models/rud_character.glb` | Original project asset built in **Blender 5.3** from `art/blender/rud_character.blend` | Alternate Adventurer Cape **RUD** (`scenes/player/player_rud.tscn`, `3,264` tris). |
| `models/nature_by_3donimus.glb` | *Nature* by **3Donimus** (`Nature by 3Donimus - 0nsE2b8uXZy.glb`, Poly Pizza) | 3D terrain & environment in `scenes/worlds/nature_test_scene.tscn`. Credit **3Donimus** (CC-BY) if shipped. |
| `models/avocado_by_sugamo.glb` | *AVOCADO* by **sugamo** (`AVOCADO by sugamo - 1tgxGbXymi_.glb`, Poly Pizza) | 3D enemy model for `AvocadoBruiser` (`scenes/enemies/avocado_bruiser.tscn`) + spawn turntable showcase. Credit **sugamo** (CC-BY) if shipped. |
| `models/kabocha_by_sugamo.glb` | *kabocha* by **sugamo** (`kabocha by sugamo - 4cH5n4155YD.glb`, Poly Pizza) | 3D boss model for `PumpkinKingActor` (`scenes/bosses/pumpkin_king_arena.tscn`) + spawn turntable showcase. Credit **sugamo** (CC-BY) if shipped. |
| `models/environment/*.glb` (31 files) | Low-Poly Nature Pack (`3d2db1639a6fc97d4412ea5c88be1e09.zip`), batch-normalized to meter scale via `art/blender/convert_map_pack_to_glb.py` | Trees, bushes, plants/flowers, grass tufts, logs/stump, rocks/stepping stones, terrain tiles, and backdrop mountains used in `BackyardSlice` (and ready for Jungle/Temple). Record download source/license before final FYP submission. |
| `ui/style_guide/*.svg` | Original project vector icons modeled after `references/ui/RUD Game Design Style Guide Board.png` | Sculpted hearts, `Lv.` shield crest, sprout leaf, sword, shield, potion, gem, coin, gear, play, back, star, check, and cross icons. |
| `fonts/Baloo2-Variable.ttf` & `Nunito-Variable.ttf` | **Baloo 2** (Ek Type) & **Nunito** (Vernon Adams / Cyreal) via Google Fonts | Headings/buttons (`Baloo 2`) and body/descriptions (`Nunito`) per `references/ui/RUD Game Design Style Guide Board.png`. **SIL Open Font License 1.1** (`*-OFL.txt` included). |
| `ui/kenney/*.png` & `audio/ui/*.ogg` | *UI Pack (2.0)* by **Kenney** (`www.kenney.nl`) | Checkbox base & tactile UI click/switch sound effects (`click-a.ogg`, `switch-a.ogg`). **CC0 1.0 Public Domain**. |
