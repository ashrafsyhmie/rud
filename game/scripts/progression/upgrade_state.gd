class_name UpgradeState
extends RefCounted

## Tracks run-scoped upgrades, XP progression, and enforces the approved +150% cap (250% total).

const MAX_PCT_BONUS: float = 1.50
const MAX_TIME_BONUS_SEC: float = 15.0
const MAX_HINT_CHARGES: int = 5
const MAX_MISTAKE_SHIELDS: int = 3
const DEFAULT_XP_PER_LEVEL: int = 60

var xp: int = 0
var level: int = 1
var xp_per_level: int = DEFAULT_XP_PER_LEVEL
var pending_upgrade_choices: int = 0

var damage_bonus_pct: float = 0.0
var streak_bonus_pct: float = 0.0
var heal_bonus_pct: float = 0.0
var time_bonus_sec: float = 0.0
var hint_charges: int = 1
var mistake_shields: int = 0
var card_stacks: Dictionary = {}


static func compute_capped_value(base_value: int, bonus_pct: float) -> int:
	var clamped_bonus: float = clampf(bonus_pct, 0.0, MAX_PCT_BONUS)
	return int(round(float(base_value) * (1.0 + clamped_bonus)))


func get_scaled_damage(base_damage: int) -> int:
	return compute_capped_value(base_damage, damage_bonus_pct)


func get_scaled_streak_bonus(base_streak_damage: int) -> int:
	return compute_capped_value(base_streak_damage, streak_bonus_pct)


func get_scaled_heal_amount(max_hp: int, base_heal_ratio: float) -> int:
	var base_heal: int = maxi(1, int(round(float(max_hp) * clampf(base_heal_ratio, 0.0, 1.0))))
	return compute_capped_value(base_heal, heal_bonus_pct)


func add_xp(amount: int) -> int:
	if amount <= 0:
		return 0
	xp += amount
	var gained_levels: int = 0
	while xp >= xp_per_level:
		xp -= xp_per_level
		level += 1
		pending_upgrade_choices += 1
		gained_levels += 1
	return gained_levels


func get_stacks(card_id: String) -> int:
	if card_stacks.has(card_id):
		return int(card_stacks[card_id])
	return 0


func increment_stack(card_id: String) -> void:
	card_stacks[card_id] = get_stacks(card_id) + 1


func consume_hint() -> bool:
	if hint_charges <= 0:
		return false
	hint_charges -= 1
	return true


func consume_shield() -> bool:
	if mistake_shields <= 0:
		return false
	mistake_shields -= 1
	return true


func reset_for_new_run() -> void:
	xp = 0
	level = 1
	pending_upgrade_choices = 0
	damage_bonus_pct = 0.0
	streak_bonus_pct = 0.0
	heal_bonus_pct = 0.0
	time_bonus_sec = 0.0
	hint_charges = 1
	mistake_shields = 0
	card_stacks.clear()
