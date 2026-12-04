class_name UpgradePoolService
extends RefCounted

## Selects two distinct eligible upgrade cards from the ability pool and applies the chosen card.
## Excludes timed cards when untimed mode is active and enforces +150% percentage bonus caps.

var _pool: Array[UpgradeCardData] = []
var _rng: RandomNumberGenerator


func _init(custom_pool: Array[UpgradeCardData] = [], seed_value: int = -1) -> void:
	_rng = RandomNumberGenerator.new()
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()

	if custom_pool.is_empty():
		_pool = build_default_pool()
	else:
		_pool = custom_pool.duplicate()


func set_seed(seed_value: int) -> void:
	_rng.seed = seed_value


static func build_default_pool() -> Array[UpgradeCardData]:
	var cards: Array[UpgradeCardData] = [
		UpgradeCardData.create(
			"big_bonk",
			"Big Bonk",
			"+25% weapon & challenge damage (caps at +150%).",
			UpgradeCardData.EffectType.DAMAGE_PCT,
			0.25,
			false,
			6
		),
		UpgradeCardData.create(
			"time_wizard",
			"Time Wizard",
			"+5 seconds on challenge timers.",
			UpgradeCardData.EffectType.TIME_BONUS_SEC,
			5.0,
			true,
			3
		),
		UpgradeCardData.create(
			"second_chance",
			"Second Chance",
			"Restore 30% HP now and boost future heals by +25% (caps at +150%).",
			UpgradeCardData.EffectType.INSTANT_HEAL_PCT,
			0.30,
			false,
			6
		),
		UpgradeCardData.create(
			"brain_boost",
			"Brain Boost",
			"Gain +2 hint charges for tricky questions.",
			UpgradeCardData.EffectType.HINT_CHARGES,
			2.0,
			false,
			5
		),
		UpgradeCardData.create(
			"combo_master",
			"Combo Master",
			"+50% bonus damage on every 3rd correct answer in a row (caps at +150%).",
			UpgradeCardData.EffectType.STREAK_BONUS_PCT,
			0.50,
			false,
			3
		),
		UpgradeCardData.create(
			"safety_shield",
			"Safety Shield",
			"Block damage from your next mistake or timeout.",
			UpgradeCardData.EffectType.MISTAKE_SHIELD,
			1.0,
			false,
			3
		),
	]
	return cards


func get_eligible_cards(state: UpgradeState, untimed_mode: bool) -> Array[UpgradeCardData]:
	var eligible: Array[UpgradeCardData] = []
	for card: UpgradeCardData in _pool:
		if untimed_mode and card.requires_timed_mode:
			continue
		if state.get_stacks(card.card_id) >= card.max_stacks:
			continue
		if not _can_card_have_effect(card, state):
			continue
		eligible.append(card)
	return eligible


func draw_two_choices(state: UpgradeState, untimed_mode: bool) -> Array[UpgradeCardData]:
	var eligible: Array[UpgradeCardData] = get_eligible_cards(state, untimed_mode)
	for i: int in range(eligible.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: UpgradeCardData = eligible[i]
		eligible[i] = eligible[j]
		eligible[j] = tmp

	var result: Array[UpgradeCardData] = []
	var seen_ids: Dictionary = {}
	for card: UpgradeCardData in eligible:
		if not seen_ids.has(card.card_id):
			seen_ids[card.card_id] = true
			result.append(card)
			if result.size() == 2:
				break
	return result


func apply_card(card: UpgradeCardData, state: UpgradeState, current_hp: int, max_hp: int) -> int:
	var updated_hp: int = clampi(current_hp, 0, max_hp)
	match card.effect_type:
		UpgradeCardData.EffectType.DAMAGE_PCT:
			state.damage_bonus_pct = minf(UpgradeState.MAX_PCT_BONUS, state.damage_bonus_pct + card.value)
		UpgradeCardData.EffectType.TIME_BONUS_SEC:
			state.time_bonus_sec = minf(UpgradeState.MAX_TIME_BONUS_SEC, state.time_bonus_sec + card.value)
		UpgradeCardData.EffectType.INSTANT_HEAL_PCT:
			var heal_amount: int = state.get_scaled_heal_amount(max_hp, card.value)
			updated_hp = mini(max_hp, updated_hp + heal_amount)
			state.heal_bonus_pct = minf(UpgradeState.MAX_PCT_BONUS, state.heal_bonus_pct + 0.25)
		UpgradeCardData.EffectType.HINT_CHARGES:
			state.hint_charges = mini(UpgradeState.MAX_HINT_CHARGES, state.hint_charges + int(round(card.value)))
		UpgradeCardData.EffectType.STREAK_BONUS_PCT:
			state.streak_bonus_pct = minf(UpgradeState.MAX_PCT_BONUS, state.streak_bonus_pct + card.value)
		UpgradeCardData.EffectType.MISTAKE_SHIELD:
			state.mistake_shields = mini(UpgradeState.MAX_MISTAKE_SHIELDS, state.mistake_shields + int(round(card.value)))

	state.increment_stack(card.card_id)
	if state.pending_upgrade_choices > 0:
		state.pending_upgrade_choices -= 1
	return updated_hp


func _can_card_have_effect(card: UpgradeCardData, state: UpgradeState) -> bool:
	match card.effect_type:
		UpgradeCardData.EffectType.DAMAGE_PCT:
			return state.damage_bonus_pct < UpgradeState.MAX_PCT_BONUS - 0.0001
		UpgradeCardData.EffectType.TIME_BONUS_SEC:
			return state.time_bonus_sec < UpgradeState.MAX_TIME_BONUS_SEC - 0.0001
		UpgradeCardData.EffectType.INSTANT_HEAL_PCT:
			return true
		UpgradeCardData.EffectType.HINT_CHARGES:
			return state.hint_charges < UpgradeState.MAX_HINT_CHARGES
		UpgradeCardData.EffectType.STREAK_BONUS_PCT:
			return state.streak_bonus_pct < UpgradeState.MAX_PCT_BONUS - 0.0001
		UpgradeCardData.EffectType.MISTAKE_SHIELD:
			return state.mistake_shields < UpgradeState.MAX_MISTAKE_SHIELDS
	return true
