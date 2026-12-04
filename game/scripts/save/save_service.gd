class_name SaveService
extends RefCounted

## Versioned, pseudonymous local JSON persistence with atomic write and .bak fallback recovery.

const SCHEMA_VERSION: int = 1
const DEFAULT_SAVE_PATH: String = "user://rud_save_v1.json"

var save_path: String = DEFAULT_SAVE_PATH
var last_load_recovered: bool = false


func _init(custom_path: String = DEFAULT_SAVE_PATH) -> void:
	save_path = custom_path


func create_default_payload() -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var anon_id: String = "rud_%08x%08x" % [rng.randi(), rng.randi()]
	var settings: GameSettings = GameSettings.new()
	return {
		"schema_version": SCHEMA_VERSION,
		"profile_id": anon_id,
		"settings": settings.to_dict(),
		"unlocked_world_ids": ["chaotic_backyard"],
		"cosmetics": [],
		"learning_tier": 1,
		"combat_tier": 1,
		"skill_metrics": {},
	}


func save_atomic(payload: Dictionary) -> bool:
	var normalized: Dictionary = _sanitize_payload(payload)
	var json_text: String = JSON.stringify(normalized, "\t")
	var tmp_path: String = save_path + ".tmp"
	var bak_path: String = save_path + ".bak"

	var tmp_file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if tmp_file == null:
		return false
	tmp_file.store_string(json_text)
	tmp_file.flush()
	tmp_file.close()

	if FileAccess.file_exists(save_path):
		var existing_bytes: PackedByteArray = FileAccess.get_file_as_bytes(save_path)
		var bak_file: FileAccess = FileAccess.open(bak_path, FileAccess.WRITE)
		if bak_file != null:
			bak_file.store_buffer(existing_bytes)
			bak_file.flush()
			bak_file.close()

	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_save: String = ProjectSettings.globalize_path(save_path)
	var rename_err: Error = DirAccess.rename_absolute(abs_tmp, abs_save)
	if rename_err != OK:
		# On Windows, renaming over an existing destination can fail; .bak is already flushed.
		if FileAccess.file_exists(save_path):
			DirAccess.remove_absolute(abs_save)
		rename_err = DirAccess.rename_absolute(abs_tmp, abs_save)
	if rename_err != OK:
		var final_file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
		if final_file == null:
			return false
		final_file.store_string(json_text)
		final_file.flush()
		final_file.close()
		DirAccess.remove_absolute(abs_tmp)
	return true


func load_or_recover() -> Dictionary:
	last_load_recovered = false
	if FileAccess.file_exists(save_path):
		var primary: Variant = _try_parse_file(save_path)
		if primary is Dictionary:
			return _sanitize_payload(primary as Dictionary)
		last_load_recovered = true

	var bak_path: String = save_path + ".bak"
	if FileAccess.file_exists(bak_path):
		var backup: Variant = _try_parse_file(bak_path)
		if backup is Dictionary:
			last_load_recovered = true
			var recovered: Dictionary = _sanitize_payload(backup as Dictionary)
			save_atomic(recovered)
			return recovered

	var fresh: Dictionary = create_default_payload()
	save_atomic(fresh)
	return fresh


func unlock_world(payload: Dictionary, world_id: String) -> Dictionary:
	var updated: Dictionary = _sanitize_payload(payload)
	var unlocked: Array = updated["unlocked_world_ids"]
	if not world_id.is_empty() and not unlocked.has(world_id):
		unlocked.append(world_id)
	updated["unlocked_world_ids"] = unlocked
	return updated


func _try_parse_file(path: String) -> Variant:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var raw: String = file.get_as_text()
	file.close()
	if raw.strip_edges().is_empty():
		return null

	var json: JSON = JSON.new()
	if json.parse(raw) != OK:
		return null
	var parsed: Variant = json.data
	if not (parsed is Dictionary):
		return null
	var dict: Dictionary = parsed as Dictionary
	if not dict.has("schema_version") or int(dict["schema_version"]) != SCHEMA_VERSION:
		return null
	if not dict.has("profile_id") or typeof(dict["profile_id"]) != TYPE_STRING or str(dict["profile_id"]).is_empty():
		return null
	return dict


func _sanitize_payload(data: Dictionary) -> Dictionary:
	var base: Dictionary = create_default_payload()
	if data.has("profile_id") and typeof(data["profile_id"]) == TYPE_STRING and not str(data["profile_id"]).is_empty():
		base["profile_id"] = str(data["profile_id"])
	if data.has("settings") and data["settings"] is Dictionary:
		base["settings"] = GameSettings.from_dict(data["settings"] as Dictionary).to_dict()

	var clean_worlds: Array[String] = ["chaotic_backyard"]
	if data.has("unlocked_world_ids") and data["unlocked_world_ids"] is Array:
		for item: Variant in data["unlocked_world_ids"] as Array:
			var w: String = str(item)
			if not w.is_empty() and not clean_worlds.has(w):
				clean_worlds.append(w)
	base["unlocked_world_ids"] = clean_worlds

	var clean_cosmetics: Array[String] = []
	if data.has("cosmetics") and data["cosmetics"] is Array:
		for item: Variant in data["cosmetics"] as Array:
			var c: String = str(item)
			if not c.is_empty() and not clean_cosmetics.has(c):
				clean_cosmetics.append(c)
	base["cosmetics"] = clean_cosmetics

	if data.has("learning_tier"):
		base["learning_tier"] = clampi(int(data["learning_tier"]), DifficultyService.MIN_LEARNING_TIER, DifficultyService.MAX_LEARNING_TIER)
	if data.has("combat_tier"):
		base["combat_tier"] = clampi(int(data["combat_tier"]), DifficultyService.MIN_COMBAT_TIER, DifficultyService.MAX_COMBAT_TIER)
	if data.has("skill_metrics") and data["skill_metrics"] is Dictionary:
		var recorder: SessionMetricsRecorder = SessionMetricsRecorder.new()
		recorder.load_from_dict(data["skill_metrics"] as Dictionary)
		base["skill_metrics"] = recorder.to_dict()

	return base
