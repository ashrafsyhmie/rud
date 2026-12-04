class_name VisualDiffGenerator
extends ChallengeGenerator

## Seeded Find-the-Difference challenge generator for World 6 (Illusion Forest), ages 5-12.
## Builds authored paired forest scenes (`scene_left_zones` vs `scene_right_zones`) with annotated
## target regions (`A..D`), structural icon + quantity differences (NEVER color-only cues), and
## counts each target region at most once (`docs/CHALLENGE_SYSTEM.md`, `docs/TESTING_PLAN.md` T14).

const MIN_TIER: int = 1
const MAX_TIER: int = 4

const ZONE_META: Array[Dictionary] = [
	{"id": "A", "name": "Canopy"},
	{"id": "B", "name": "Shrine"},
	{"id": "C", "name": "Pond"},
	{"id": "D", "name": "Stump"},
]

# Distinct prop catalog — every prop has a unique shape icon + explicit noun (never color-only!)
const PROP_CATALOG: Array[Dictionary] = [
	{"key": "leaf", "icon": "icon_leaf.svg", "singular": "Leaf", "plural": "Leaves"},
	{"key": "star", "icon": "icon_star.svg", "singular": "Star", "plural": "Stars"},
	{"key": "gem", "icon": "icon_gem.svg", "singular": "Gem", "plural": "Gems"},
	{"key": "shield", "icon": "icon_shield.svg", "singular": "Shield", "plural": "Shields"},
	{"key": "sword", "icon": "icon_sword.svg", "singular": "Sword", "plural": "Swords"},
	{"key": "potion", "icon": "icon_potion.svg", "singular": "Flask", "plural": "Flasks"},
	{"key": "coin", "icon": "icon_coin.svg", "singular": "Medallion", "plural": "Medallions"},
]

var _rng: RandomNumberGenerator
var _counter: int = 0


func _init(seed_value: int = -1) -> void:
	_rng = RandomNumberGenerator.new()
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


func set_seed(seed_value: int) -> void:
	_rng.seed = seed_value
	_counter = 0


func generate(tier: int) -> ChallengeData:
	var clamped_tier: int = clampi(tier, MIN_TIER, MAX_TIER)
	_counter += 1

	var zone_count: int = 3 if clamped_tier == 1 else 4
	var prop_indices: Array[int] = []
	for i: int in range(PROP_CATALOG.size()):
		prop_indices.append(i)
	_shuffle_ints(prop_indices)

	var left_zones: Array[Dictionary] = []
	var right_zones: Array[Dictionary] = []
	for z: int in range(zone_count):
		var zm: Dictionary = ZONE_META[z]
		var p_idx: int = prop_indices[z]
		var prop: Dictionary = PROP_CATALOG[p_idx]
		var qty: int = _rng.randi_range(1, 3)
		var base_entry: Dictionary = _make_zone_dict(str(zm["id"]), str(zm["name"]), prop, qty)
		left_zones.append(base_entry)
		right_zones.append(base_entry.duplicate(true))

	var challenge: ChallengeData = ChallengeData.new()
	challenge.challenge_id = "vdiff_t%d_%05d" % [clamped_tier, _counter]
	challenge.skill = "visual_diff"
	challenge.difficulty_tier = clamped_tier

	var changed_ids: Array[String] = []
	var correct_str: String = ""
	var raw_opts: Array[String] = []

	if clamped_tier <= 2:
		# Tiers 1 & 2: Exactly 1 annotated region is structurally altered; identify the changed region!
		var target_z: int = _rng.randi_range(0, zone_count - 1)
		_mutate_zone_structurally(right_zones, target_z, prop_indices[zone_count])
		var target_id: String = str(ZONE_META[target_z]["id"])
		changed_ids.append(target_id)

		correct_str = "[%s] %s" % [target_id, str(ZONE_META[target_z]["name"])]
		var other_indices: Array[int] = []
		for z: int in range(zone_count):
			if z != target_z:
				other_indices.append(z)
		_shuffle_ints(other_indices)
		raw_opts = [
			correct_str,
			"[%s] %s" % [str(ZONE_META[other_indices[0]]["id"]), str(ZONE_META[other_indices[0]]["name"])],
			"[%s] %s" % [str(ZONE_META[other_indices[1]]["id"]), str(ZONE_META[other_indices[1]]["name"])],
		]
		challenge.prompt = "Spot the Difference — Which region changed in Copycat's Scene?"
		challenge.hint_text = "Compare the shape icon and item count in each labeled box ([A]..[%s])." % str(ZONE_META[zone_count - 1]["id"])
		challenge.explanation_text = "Region %s changed from '%s' to '%s'!" % [
			correct_str,
			str(left_zones[target_z]["summary"]),
			str(right_zones[target_z]["summary"]),
		]
	elif clamped_tier == 3:
		# Tier 3: Count how many annotated target regions changed (1, 2, or 3 — each target counted once!)
		var diff_count: int = _rng.randi_range(1, 3)
		var z_order: Array[int] = [0, 1, 2, 3]
		_shuffle_ints(z_order)
		var changed_names: Array[String] = []
		for k: int in range(diff_count):
			var z_idx: int = z_order[k]
			_mutate_zone_structurally(right_zones, z_idx, prop_indices[(4 + k) % PROP_CATALOG.size()])
			var zid: String = str(ZONE_META[z_idx]["id"])
			if not changed_ids.has(zid):
				changed_ids.append(zid)
				changed_names.append("[%s]" % zid)
		changed_ids.sort()
		changed_names.sort()

		correct_str = "%d %s" % [diff_count, "Region" if diff_count == 1 else "Regions"]
		raw_opts = ["1 Region", "2 Regions", "3 Regions"]
		challenge.prompt = "Count the Differences — How many regions changed (count each once)?"
		challenge.hint_text = "Check [A], [B], [C], and [D] one by one — count each altered box once!"
		challenge.explanation_text = "%s (%s) changed between Scene A and Copycat's Mirror." % [
			correct_str,
			", ".join(changed_names),
		]
	else:
		# Tier 4: Copycat altered 3 of the 4 regions! Find the ONLY region that stayed 100% identical!
		var safe_z: int = _rng.randi_range(0, 3)
		var alt_slot: int = 0
		for z: int in range(4):
			if z != safe_z:
				_mutate_zone_structurally(right_zones, z, prop_indices[(4 + alt_slot) % PROP_CATALOG.size()])
				alt_slot += 1
				changed_ids.append(str(ZONE_META[z]["id"]))

		var safe_id: String = str(ZONE_META[safe_z]["id"])
		correct_str = "[%s] %s" % [safe_id, str(ZONE_META[safe_z]["name"])]
		var altered_indices: Array[int] = []
		for z: int in range(4):
			if z != safe_z:
				altered_indices.append(z)
		_shuffle_ints(altered_indices)
		raw_opts = [
			correct_str,
			"[%s] %s" % [str(ZONE_META[altered_indices[0]]["id"]), str(ZONE_META[altered_indices[0]]["name"])],
			"[%s] %s" % [str(ZONE_META[altered_indices[1]]["id"]), str(ZONE_META[altered_indices[1]]["name"])],
		]
		challenge.prompt = "True Mirror Check — 3 regions are fake! Which region stayed IDENTICAL?"
		challenge.hint_text = "Three boxes changed shape or count — find the one box that matches Scene A!"
		challenge.explanation_text = "Only %s ('%s') stayed completely unchanged in both scenes!" % [
			correct_str,
			str(left_zones[safe_z]["summary"]),
		]

	_shuffle_strings(raw_opts)
	challenge.scene_left_zones = left_zones
	challenge.scene_right_zones = right_zones
	challenge.changed_zone_ids = changed_ids

	for i: int in range(raw_opts.size()):
		challenge.options.append(raw_opts[i])
		if raw_opts[i] == correct_str:
			challenge.correct_index = i
	return challenge


func validate_submission(
	challenge: ChallengeData,
	selected_index: int,
	attempt_id: String,
	timed_out: bool = false,
	elapsed_ms: int = -1,
	hints_used: int = 0
) -> ChallengeResult:
	var res: ChallengeResult = ChallengeResult.new()
	res.attempt_id = attempt_id
	res.challenge_id = challenge.challenge_id
	res.skill = challenge.skill
	res.difficulty_tier = challenge.difficulty_tier
	res.timed_out = timed_out
	res.correct = (not timed_out) and (selected_index == challenge.correct_index)
	res.attempts_count = 1
	res.elapsed_ms = elapsed_ms
	res.hints_used = maxi(0, hints_used)
	res.completed = true
	res.explanation_text = challenge.explanation_text
	return res


static func has_non_color_difference(left_zone: Dictionary, right_zone: Dictionary) -> bool:
	return (
		str(left_zone.get("prop_key", "")) != str(right_zone.get("prop_key", ""))
		or int(left_zone.get("count", 0)) != int(right_zone.get("count", 0))
	)


func _make_zone_dict(zone_id: String, zone_name: String, prop: Dictionary, count: int) -> Dictionary:
	var noun: String = str(prop["singular"]) if count == 1 else str(prop["plural"])
	return {
		"id": zone_id,
		"name": zone_name,
		"prop_key": str(prop["key"]),
		"icon": str(prop["icon"]),
		"count": count,
		"summary": "%d %s" % [count, noun],
	}


func _mutate_zone_structurally(zones: Array[Dictionary], z_idx: int, spare_prop_idx: int) -> void:
	var cur: Dictionary = zones[z_idx]
	var cur_count: int = int(cur["count"])
	# Alternate deterministically between swapping to a completely different prop shape OR changing item quantity
	if _rng.randi_range(0, 1) == 0:
		var alt_prop: Dictionary = PROP_CATALOG[spare_prop_idx]
		if str(alt_prop["key"]) == str(cur["prop_key"]):
			alt_prop = PROP_CATALOG[(spare_prop_idx + 1) % PROP_CATALOG.size()]
		zones[z_idx] = _make_zone_dict(str(cur["id"]), str(cur["name"]), alt_prop, cur_count)
	else:
		var new_count: int = (cur_count % 3) + 1
		var same_prop: Dictionary = PROP_CATALOG[0]
		for p: Dictionary in PROP_CATALOG:
			if str(p["key"]) == str(cur["prop_key"]):
				same_prop = p
				break
		zones[z_idx] = _make_zone_dict(str(cur["id"]), str(cur["name"]), same_prop, new_count)


func _shuffle_ints(arr: Array[int]) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: int = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func _shuffle_strings(arr: Array[String]) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: String = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
