class_name SceneLaunchState
extends RefCounted

## Lightweight cross-scene handoff between the standalone Main Menu (`main_menu.tscn`)
## and the playable adventure scene (`game_root.tscn`).

static var requested_world_id: String = "chaotic_backyard"
static var using_cape_character: bool = false
static var selected_skin: String = "classic"
static var selected_weapon: String = "wooden_sword"
