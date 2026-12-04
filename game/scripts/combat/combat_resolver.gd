class_name CombatResolver
extends RefCounted

## Resolves boss challenge outcomes, clamps HP, prevents duplicate attempt resolution,
## and enforces Victory priority before any post-defeat level-up upgrade.

const NEXT_CONTINUE: String = "CONTINUE"
const NEXT_UPGRADE: String = "UPGRADE"
const NEXT_VICTORY: String = "VICTORY"
const NEXT_DEFEAT: String = "DEFEAT"

var player_max_hp: int = 100
var player_hp: int = 100
var boss_max_hp: int = 120
var boss_hp: int = 120

var base_correct_damage: int = 15
var base_wrong_player_damage: int = 10
var base_streak_bonus_damage: int = 10
var xp_per_correct_answer: int = 35
var god_mode: bool = false

var consecutive_correct: int = 0
var _resolved_attempts: Dictionary = {}


func _init(p_player_max_hp: int = 100, p_boss_max_hp: int = 120) -> void:
	player_max_hp = maxi(1, p_player_max_hp)
	boss_max_hp = maxi(1, p_boss_max_hp)
	player_hp = player_max_hp
	boss_hp = boss_max_hp


func apply_ordinary_damage_to_player(amount: int, state: UpgradeState) -> int:
	if god_mode or amount <= 0 or player_hp <= 0:
		return 0
	if state != null and state.consume_shield():
		return 0
	var actual: int = mini(player_hp, amount)
	player_hp = clampi(player_hp - amount, 0, player_max_hp)
	return actual


func heal_player_full() -> void:
	player_hp = player_max_hp


func set_player_hp(new_hp: int) -> void:
	player_hp = clampi(new_hp, 0, player_max_hp)


func prepare_boss_encounter(reset_player_hp: bool = false) -> void:
	boss_hp = boss_max_hp
	if reset_player_hp or player_hp <= 0:
		player_hp = player_max_hp
	consecutive_correct = 0
	_resolved_attempts.clear()


func prepare_retry() -> void:
	# Approved rule: Retry restores combat actors while caller retains UpgradeState.
	player_hp = player_max_hp
	boss_hp = boss_max_hp
	consecutive_correct = 0
	_resolved_attempts.clear()


func resolve_challenge_result(result: ChallengeResult, state: UpgradeState) -> Dictionary:
	if result == null or result.attempt_id.is_empty():
		return _empty_outcome()
	if _resolved_attempts.has(result.attempt_id):
		return _empty_outcome()
	_resolved_attempts[result.attempt_id] = true

	var boss_damage_dealt: int = 0
	var player_damage_taken: int = 0
	var shield_used: bool = false
	var streak_triggered: bool = false
	var levels_gained: int = 0

	if result.correct and not result.timed_out:
		consecutive_correct += 1
		boss_damage_dealt = state.get_scaled_damage(base_correct_damage)
		if consecutive_correct % 3 == 0:
			streak_triggered = true
			boss_damage_dealt += state.get_scaled_streak_bonus(base_streak_bonus_damage)
		boss_hp = clampi(boss_hp - boss_damage_dealt, 0, boss_max_hp)
		levels_gained = state.add_xp(xp_per_correct_answer)
	else:
		consecutive_correct = 0
		if god_mode:
			player_damage_taken = 0
		elif state.consume_shield():
			shield_used = true
		else:
			player_damage_taken = base_wrong_player_damage
			player_hp = clampi(player_hp - player_damage_taken, 0, player_max_hp)

	var victory: bool = boss_hp <= 0
	var defeat: bool = (not victory) and (player_hp <= 0)
	var next_step: String = NEXT_CONTINUE

	# Approved clarification: Victory ALWAYS takes priority when the boss dies,
	# even if that killing answer also leveled up the player.
	if victory:
		next_step = NEXT_VICTORY
	elif defeat:
		next_step = NEXT_DEFEAT
	elif state.pending_upgrade_choices > 0:
		next_step = NEXT_UPGRADE

	return {
		"applied": true,
		"boss_damage_dealt": boss_damage_dealt,
		"player_damage_taken": player_damage_taken,
		"shield_used": shield_used,
		"streak_triggered": streak_triggered,
		"levels_gained": levels_gained,
		"pending_upgrades": state.pending_upgrade_choices,
		"victory": victory,
		"defeat": defeat,
		"next_step": next_step,
		"boss_hp": boss_hp,
		"player_hp": player_hp,
	}


func _empty_outcome() -> Dictionary:
	return {
		"applied": false,
		"boss_damage_dealt": 0,
		"player_damage_taken": 0,
		"shield_used": false,
		"streak_triggered": false,
		"levels_gained": 0,
		"pending_upgrades": 0,
		"victory": boss_hp <= 0,
		"defeat": boss_hp > 0 and player_hp <= 0,
		"next_step": NEXT_CONTINUE,
		"boss_hp": boss_hp,
		"player_hp": player_hp,
	}
