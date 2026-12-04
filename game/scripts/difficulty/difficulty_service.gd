class_name DifficultyService
extends RefCounted

## Adjusts learning difficulty independently from combat difficulty.
## Never penalizes untimed accessibility mode.

const MIN_LEARNING_TIER: int = 1
const MAX_LEARNING_TIER: int = 4
const MIN_COMBAT_TIER: int = 1
const MAX_COMBAT_TIER: int = 3
const WINDOW_SIZE: int = 4
const FAST_ANSWER_THRESHOLD_MS: int = 12000

var learning_tier: int = 1
var combat_tier: int = 1

var _recent_learning: Array[Dictionary] = []
var _recent_combat: Array[Dictionary] = []


func _init(initial_learning_tier: int = 1, initial_combat_tier: int = 1) -> void:
	learning_tier = clampi(initial_learning_tier, MIN_LEARNING_TIER, MAX_LEARNING_TIER)
	combat_tier = clampi(initial_combat_tier, MIN_COMBAT_TIER, MAX_COMBAT_TIER)


func record_challenge_attempt(result: ChallengeResult, untimed_mode: bool) -> int:
	if result == null:
		return learning_tier
	_recent_learning.append({
		"correct": result.correct,
		"hints_used": result.hints_used,
		"elapsed_ms": result.elapsed_ms,
		"untimed": untimed_mode,
	})
	if _recent_learning.size() < WINDOW_SIZE:
		return learning_tier

	var correct_count: int = 0
	var total_hints: int = 0
	var timed_fast_enough: bool = true

	for entry: Dictionary in _recent_learning:
		if bool(entry["correct"]):
			correct_count += 1
		total_hints += int(entry["hints_used"])
		if not bool(entry["untimed"]) and int(entry["elapsed_ms"]) > FAST_ANSWER_THRESHOLD_MS:
			timed_fast_enough = false

	var accuracy: float = float(correct_count) / float(_recent_learning.size())
	var avg_hints: float = float(total_hints) / float(_recent_learning.size())

	if accuracy >= 0.75 and avg_hints <= 0.5 and timed_fast_enough:
		learning_tier = clampi(learning_tier + 1, MIN_LEARNING_TIER, MAX_LEARNING_TIER)
		_recent_learning.clear()
	elif accuracy <= 0.25:
		learning_tier = clampi(learning_tier - 1, MIN_LEARNING_TIER, MAX_LEARNING_TIER)
		_recent_learning.clear()
	else:
		_recent_learning.pop_front()

	return learning_tier


func record_ordinary_combat_encounter(player_won: bool, hp_lost_ratio: float) -> int:
	_recent_combat.append({
		"won": player_won,
		"hp_lost_ratio": clampf(hp_lost_ratio, 0.0, 1.0),
	})
	if _recent_combat.size() < 3:
		return combat_tier

	var wins: int = 0
	var avg_loss: float = 0.0
	for entry: Dictionary in _recent_combat:
		if bool(entry["won"]):
			wins += 1
		avg_loss += float(entry["hp_lost_ratio"])
	avg_loss /= float(_recent_combat.size())

	if wins == _recent_combat.size() and avg_loss <= 0.20:
		combat_tier = clampi(combat_tier + 1, MIN_COMBAT_TIER, MAX_COMBAT_TIER)
		_recent_combat.clear()
	elif wins <= 1 or avg_loss >= 0.70:
		combat_tier = clampi(combat_tier - 1, MIN_COMBAT_TIER, MAX_COMBAT_TIER)
		_recent_combat.clear()
	else:
		_recent_combat.pop_front()

	return combat_tier


func get_combat_enemy_speed_multiplier() -> float:
	match combat_tier:
		1:
			return 0.90
		2:
			return 1.00
		3:
			return 1.15
	return 1.00


func set_learning_tier_from_preset(preset_tier: int) -> void:
	learning_tier = clampi(preset_tier, MIN_LEARNING_TIER, MAX_LEARNING_TIER)
	_recent_learning.clear()


func get_recent_learning_window_count() -> int:
	return _recent_learning.size()


func get_recent_learning_accuracy_pct() -> int:
	if _recent_learning.is_empty():
		return -1
	var c: int = 0
	for entry: Dictionary in _recent_learning:
		if bool(entry["correct"]):
			c += 1
	return int(round(100.0 * float(c) / float(_recent_learning.size())))
