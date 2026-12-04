class_name GameSettings
extends RefCounted

var untimed_mode: bool = false
var reduced_motion: bool = false
var master_volume: float = 0.85
var music_volume: float = 0.75
var sfx_volume: float = 0.85

# Developer / Debug Sandbox Settings
var debug_mode: bool = false
var enemy_ai_enabled: bool = true
var custom_base_damage: int = 15
var debug_damage_boost_pct: float = 0.0
var god_mode: bool = false

# Hero Customization Loadout & Curriculum Age Preset
var selected_skin: String = "classic"
var selected_weapon: String = "wooden_sword"
var learner_age_band: String = "ages_5_7" # "ages_5_7", "ages_8_9", "ages_10_12"
var debug_unlock_all_cosmetics: bool = false


static func get_base_tier_for_age_band(band: String) -> int:
	match band:
		"ages_8_9":
			return 2
		"ages_10_12":
			return 3
		_:
			return 1


static func get_age_band_label(band: String) -> String:
	match band:
		"ages_8_9":
			return "Ages 8-9"
		"ages_10_12":
			return "Ages 10-12"
		_:
			return "Ages 5-7"


func to_dict() -> Dictionary:
	return {
		"untimed_mode": untimed_mode,
		"reduced_motion": reduced_motion,
		"master_volume": clampf(master_volume, 0.0, 1.0),
		"music_volume": clampf(music_volume, 0.0, 1.0),
		"sfx_volume": clampf(sfx_volume, 0.0, 1.0),
		"debug_mode": debug_mode,
		"enemy_ai_enabled": enemy_ai_enabled,
		"custom_base_damage": clampi(custom_base_damage, 1, 250),
		"debug_damage_boost_pct": clampf(debug_damage_boost_pct, 0.0, UpgradeState.MAX_PCT_BONUS),
		"god_mode": god_mode,
		"selected_skin": selected_skin,
		"selected_weapon": selected_weapon,
		"learner_age_band": learner_age_band,
		"debug_unlock_all_cosmetics": debug_unlock_all_cosmetics,
	}


static func from_dict(data: Dictionary) -> GameSettings:
	var settings: GameSettings = GameSettings.new()
	if data.has("untimed_mode") and typeof(data["untimed_mode"]) == TYPE_BOOL:
		settings.untimed_mode = bool(data["untimed_mode"])
	if data.has("reduced_motion") and typeof(data["reduced_motion"]) == TYPE_BOOL:
		settings.reduced_motion = bool(data["reduced_motion"])
	if data.has("master_volume") and (typeof(data["master_volume"]) == TYPE_FLOAT or typeof(data["master_volume"]) == TYPE_INT):
		settings.master_volume = clampf(float(data["master_volume"]), 0.0, 1.0)
	if data.has("music_volume") and (typeof(data["music_volume"]) == TYPE_FLOAT or typeof(data["music_volume"]) == TYPE_INT):
		settings.music_volume = clampf(float(data["music_volume"]), 0.0, 1.0)
	if data.has("sfx_volume") and (typeof(data["sfx_volume"]) == TYPE_FLOAT or typeof(data["sfx_volume"]) == TYPE_INT):
		settings.sfx_volume = clampf(float(data["sfx_volume"]), 0.0, 1.0)
	if data.has("debug_mode") and typeof(data["debug_mode"]) == TYPE_BOOL:
		settings.debug_mode = bool(data["debug_mode"])
	if data.has("enemy_ai_enabled") and typeof(data["enemy_ai_enabled"]) == TYPE_BOOL:
		settings.enemy_ai_enabled = bool(data["enemy_ai_enabled"])
	if data.has("custom_base_damage") and (typeof(data["custom_base_damage"]) == TYPE_INT or typeof(data["custom_base_damage"]) == TYPE_FLOAT):
		settings.custom_base_damage = clampi(int(data["custom_base_damage"]), 1, 250)
	if data.has("debug_damage_boost_pct") and (typeof(data["debug_damage_boost_pct"]) == TYPE_FLOAT or typeof(data["debug_damage_boost_pct"]) == TYPE_INT):
		settings.debug_damage_boost_pct = clampf(float(data["debug_damage_boost_pct"]), 0.0, UpgradeState.MAX_PCT_BONUS)
	if data.has("god_mode") and typeof(data["god_mode"]) == TYPE_BOOL:
		settings.god_mode = bool(data["god_mode"])
	if data.has("selected_skin") and typeof(data["selected_skin"]) == TYPE_STRING:
		settings.selected_skin = str(data["selected_skin"])
	if data.has("selected_weapon") and typeof(data["selected_weapon"]) == TYPE_STRING:
		settings.selected_weapon = str(data["selected_weapon"])
	if data.has("learner_age_band") and typeof(data["learner_age_band"]) == TYPE_STRING:
		var ab: String = str(data["learner_age_band"])
		if ab in ["ages_5_7", "ages_8_9", "ages_10_12"]:
			settings.learner_age_band = ab
	if data.has("debug_unlock_all_cosmetics") and typeof(data["debug_unlock_all_cosmetics"]) == TYPE_BOOL:
		settings.debug_unlock_all_cosmetics = bool(data["debug_unlock_all_cosmetics"])
	return settings
