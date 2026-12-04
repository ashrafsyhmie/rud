class_name BossEncounterController
extends Node3D

## Orchestrates the Pumpkin King knowledge-combat encounter:
## Intro -> Challenge -> Feedback -> Victory-first check -> 2-Card Upgrade Draft -> Retry/Complete.

signal encounter_started(boss_name: String, boss_hp: int, boss_max_hp: int)
signal challenge_presented(challenge: ChallengeData, time_limit_sec: float, untimed: bool, hint_charges: int)
signal timer_updated(remaining_sec: float, total_sec: float)
signal feedback_presented(correct: bool, headline: String, explanation: String, boss_hp: int, player_hp: int)
signal upgrade_choices_offered(cards: Array[UpgradeCardData], is_post_victory: bool)
signal victory_presented(boss_name: String, unlocked_world_id: String, has_post_victory_upgrade: bool)
signal defeat_presented(boss_name: String)
signal encounter_finished_victory()
signal hp_changed(player_hp: int, player_max_hp: int, boss_hp: int, boss_max_hp: int)

enum Phase {
	INACTIVE,
	CHALLENGE_ACTIVE,
	FEEDBACK_PAUSE,
	UPGRADE_DRAFT,
	VICTORY_SCREEN,
	POST_VICTORY_UPGRADE,
	DEFEAT_SCREEN,
	COMPLETED,
}

@export var world_config: WorldConfigData

var phase: int = Phase.INACTIVE
var boss_actor: PumpkinKingActor

var arithmetic_gen: ArithmeticGenerator
var pattern_gen: PatternGenerator
var logic_gen: LogicGenerator
var science_gen: ScienceGenerator
var sudoku_gen: SudokuGenerator
var visual_diff_gen: VisualDiffGenerator
var combat_resolver: CombatResolver
var upgrade_pool: UpgradePoolService
var upgrade_state: UpgradeState
var difficulty_service: DifficultyService
var metrics_recorder: SessionMetricsRecorder
var settings: GameSettings

const RECENT_PROMPT_WINDOW: int = 4
const MAX_DEDUP_RETRIES: int = 8

var _generators: Dictionary = {}
var _recent_prompts: Array[String] = []
var _current_challenge: ChallengeData
var _current_attempt_id: String = ""
var _attempt_seq: int = 0
var _hints_used_this_question: int = 0
var _time_total_sec: float = 15.0
var _time_remaining_sec: float = 15.0
var _elapsed_sec: float = 0.0
var _feedback_timer: float = 0.0
var _next_step_after_feedback: String = CombatResolver.NEXT_CONTINUE
var _external_pause: bool = false
var _active_draft_cards: Array[UpgradeCardData] = []
var _trigger_area: Area3D


func _ready() -> void:
	if world_config == null:
		world_config = WorldConfigData.new()
	_build_arena_props_and_actor()


func configure_services(
	p_gen: ArithmeticGenerator,
	p_combat: CombatResolver,
	p_pool: UpgradePoolService,
	p_state: UpgradeState,
	p_diff: DifficultyService,
	p_metrics: SessionMetricsRecorder,
	p_settings: GameSettings,
	p_pattern_gen: PatternGenerator = null,
	p_logic_gen: LogicGenerator = null,
	p_science_gen: ScienceGenerator = null,
	p_sudoku_gen: SudokuGenerator = null,
	p_visual_diff_gen: VisualDiffGenerator = null
) -> void:
	arithmetic_gen = p_gen
	pattern_gen = p_pattern_gen if p_pattern_gen != null else PatternGenerator.new()
	logic_gen = p_logic_gen if p_logic_gen != null else LogicGenerator.new()
	science_gen = p_science_gen if p_science_gen != null else ScienceGenerator.new()
	sudoku_gen = p_sudoku_gen if p_sudoku_gen != null else SudokuGenerator.new()
	visual_diff_gen = p_visual_diff_gen if p_visual_diff_gen != null else VisualDiffGenerator.new()
	register_generator("arithmetic", arithmetic_gen)
	register_generator("patterns", pattern_gen)
	register_generator("logic", logic_gen)
	register_generator("science", science_gen)
	register_generator("sudoku", sudoku_gen)
	register_generator("visual_diff", visual_diff_gen)
	combat_resolver = p_combat
	upgrade_pool = p_pool
	upgrade_state = p_state
	difficulty_service = p_diff
	metrics_recorder = p_metrics
	settings = p_settings
	if boss_actor != null and settings != null:
		boss_actor.reduced_motion = settings.reduced_motion


func register_generator(skill: String, generator: ChallengeGenerator) -> void:
	if skill.is_empty() or generator == null:
		return
	_generators[skill] = generator


func get_generator(skill: String) -> ChallengeGenerator:
	if _generators.has(skill) and _generators[skill] is ChallengeGenerator:
		return _generators[skill] as ChallengeGenerator
	var created: ChallengeGenerator = _create_default_generator(skill)
	_generators[skill] = created
	return created


func _create_default_generator(skill: String) -> ChallengeGenerator:
	match skill:
		"patterns":
			if pattern_gen == null:
				pattern_gen = PatternGenerator.new()
			return pattern_gen
		"logic":
			if logic_gen == null:
				logic_gen = LogicGenerator.new()
			return logic_gen
		"science":
			if science_gen == null:
				science_gen = ScienceGenerator.new()
			return science_gen
		"sudoku":
			if sudoku_gen == null:
				sudoku_gen = SudokuGenerator.new()
			return sudoku_gen
		"visual_diff":
			if visual_diff_gen == null:
				visual_diff_gen = VisualDiffGenerator.new()
			return visual_diff_gen
		_:
			if arithmetic_gen == null:
				arithmetic_gen = ArithmeticGenerator.new()
			return arithmetic_gen


func set_external_paused(paused: bool) -> void:
	_external_pause = paused


func is_timer_running() -> bool:
	return (
		phase == Phase.CHALLENGE_ACTIVE
		and not _external_pause
		and settings != null
		and not settings.untimed_mode
	)


func start_encounter() -> void:
	if phase != Phase.INACTIVE:
		return
	_recent_prompts.clear()
	combat_resolver.boss_max_hp = world_config.boss_max_hp
	combat_resolver.prepare_boss_encounter(false)
	boss_actor.reset_visuals()
	encounter_started.emit(world_config.guardian_name, combat_resolver.boss_hp, combat_resolver.boss_max_hp)
	_emit_hp()
	_present_next_challenge()


func retry_encounter() -> void:
	# Approved rule: Retry restores HP & boss while retaining all earned UpgradeState bonuses.
	_recent_prompts.clear()
	combat_resolver.prepare_retry()
	boss_actor.reset_visuals()
	encounter_started.emit(world_config.guardian_name, combat_resolver.boss_hp, combat_resolver.boss_max_hp)
	_emit_hp()
	_present_next_challenge()


func use_hint_on_current_challenge() -> String:
	if phase != Phase.CHALLENGE_ACTIVE or _current_challenge == null:
		return ""
	if not upgrade_state.consume_hint():
		return ""
	_hints_used_this_question += 1
	return _current_challenge.hint_text


func submit_answer(option_index: int) -> void:
	if phase != Phase.CHALLENGE_ACTIVE or _current_challenge == null:
		return
	_resolve_active_challenge(option_index, false)


func select_upgrade_card(card_index: int) -> void:
	if phase != Phase.UPGRADE_DRAFT and phase != Phase.POST_VICTORY_UPGRADE:
		return
	if card_index < 0 or card_index >= _active_draft_cards.size():
		return
	var chosen: UpgradeCardData = _active_draft_cards[card_index]
	var updated_hp: int = upgrade_pool.apply_card(
		chosen,
		upgrade_state,
		combat_resolver.player_hp,
		combat_resolver.player_max_hp
	)
	combat_resolver.set_player_hp(updated_hp)
	_active_draft_cards.clear()
	_emit_hp()

	if phase == Phase.POST_VICTORY_UPGRADE:
		if upgrade_state.pending_upgrade_choices > 0 and _offer_upgrade_cards(true):
			return
		phase = Phase.COMPLETED
		encounter_finished_victory.emit()
	else:
		if upgrade_state.pending_upgrade_choices > 0 and _offer_upgrade_cards(false):
			return
		_present_next_challenge()


func acknowledge_victory() -> void:
	if phase != Phase.VICTORY_SCREEN:
		return
	# Approved clarification: If the killing blow also leveled up RUD, offer that earned upgrade AFTER Victory!
	if upgrade_state.pending_upgrade_choices > 0 and _offer_upgrade_cards(true):
		return
	phase = Phase.COMPLETED
	encounter_finished_victory.emit()


func _process(delta: float) -> void:
	if _external_pause:
		return

	if phase == Phase.CHALLENGE_ACTIVE:
		_elapsed_sec += delta
		if settings != null and not settings.untimed_mode:
			_time_remaining_sec = maxf(0.0, _time_remaining_sec - delta)
			timer_updated.emit(_time_remaining_sec, _time_total_sec)
			if _time_remaining_sec <= 0.0:
				_resolve_active_challenge(-1, true)
	elif phase == Phase.FEEDBACK_PAUSE:
		_feedback_timer = maxf(0.0, _feedback_timer - delta)
		if _feedback_timer <= 0.0:
			_advance_after_feedback()


func _present_next_challenge() -> void:
	_attempt_seq += 1
	_current_attempt_id = "boss_%s_%04d" % [world_config.world_id, _attempt_seq]
	_hints_used_this_question = 0
	_elapsed_sec = 0.0

	var tier: int = difficulty_service.learning_tier if difficulty_service != null else 1
	var generator: ChallengeGenerator = get_generator(world_config.challenge_skill)
	_current_challenge = _generate_non_repeating_challenge(generator, tier)
	_time_total_sec = world_config.base_time_limit_sec + upgrade_state.time_bonus_sec
	_time_remaining_sec = _time_total_sec
	phase = Phase.CHALLENGE_ACTIVE

	var untimed: bool = settings.untimed_mode if settings != null else false
	challenge_presented.emit(_current_challenge, _time_total_sec, untimed, upgrade_state.hint_charges)


func _generate_non_repeating_challenge(generator: ChallengeGenerator, tier: int) -> ChallengeData:
	var candidate: ChallengeData = generator.generate(tier)
	var retries: int = 0
	while candidate != null and _recent_prompts.has(candidate.prompt) and retries < MAX_DEDUP_RETRIES:
		candidate = generator.generate(tier)
		retries += 1
	if candidate != null and not candidate.prompt.is_empty():
		_recent_prompts.append(candidate.prompt)
		while _recent_prompts.size() > RECENT_PROMPT_WINDOW:
			_recent_prompts.pop_front()
	return candidate


func _resolve_active_challenge(selected_index: int, timed_out: bool) -> void:
	# Lock phase BEFORE emitting signals to guarantee single-resolution safety.
	phase = Phase.FEEDBACK_PAUSE
	var untimed: bool = settings.untimed_mode if settings != null else false
	var elapsed_ms: int = -1 if untimed else int(round(_elapsed_sec * 1000.0))

	var validator: ChallengeGenerator = get_generator(_current_challenge.skill)
	var result: ChallengeResult = validator.validate_submission(
		_current_challenge,
		selected_index,
		_current_attempt_id,
		timed_out,
		elapsed_ms,
		_hints_used_this_question
	)
	var outcome: Dictionary = combat_resolver.resolve_challenge_result(result, upgrade_state)
	if not bool(outcome["applied"]):
		return

	if metrics_recorder != null:
		metrics_recorder.record(result)
	if difficulty_service != null:
		difficulty_service.record_challenge_attempt(result, untimed)

	_next_step_after_feedback = str(outcome["next_step"])
	_feedback_timer = 1.35 if result.correct else 2.10
	boss_actor.update_hp_ratio(float(combat_resolver.boss_hp) / float(maxi(1, combat_resolver.boss_max_hp)))
	_emit_hp()

	var headline: String = ""
	if result.correct:
		var dmg: int = int(outcome["boss_damage_dealt"])
		SfxService.trigger("streak" if bool(outcome["streak_triggered"]) else "correct")
		if bool(outcome["streak_triggered"]):
			headline = "3-Streak Bonk! -%d Boss HP!" % dmg
		elif world_config.challenge_skill == "patterns":
			headline = "Sequence Solved! Armor Cracked (-%d HP)!" % dmg
		elif world_config.challenge_skill == "logic":
			headline = "Riddle Solved! Seal Broken (-%d HP)!" % dmg
		elif world_config.challenge_skill == "science":
			headline = "Experiment Success! Shield Down (-%d HP)!" % dmg
		elif world_config.challenge_skill == "sudoku":
			headline = "Valid Placement! Ice Shield Shattered (-%d HP)!" % dmg
		elif world_config.challenge_skill == "visual_diff":
			headline = "Difference Spotted! Illusion Shattered (-%d HP)!" % dmg
		else:
			headline = "Correct! -%d Boss HP!" % dmg
		if bool(outcome["victory"]):
			boss_actor.play_defeat()
		else:
			boss_actor.play_hurt_reaction()
	else:
		SfxService.trigger("shield" if bool(outcome["shield_used"]) else "wrong")
		boss_actor.play_retaliation_slam()
		if bool(outcome["shield_used"]):
			headline = ("Time's Up! " if timed_out else "Not quite! ") + "Safety Shield blocked the hit!"
		else:
			var p_dmg: int = int(outcome["player_damage_taken"])
			if p_dmg <= 0:
				headline = ("Time's Up! " if timed_out else "Oops! ") + "God Mode active — 0 HP lost!"
			else:
				headline = ("Time's Up! " if timed_out else "Oops! ") + "%s slams for -%d HP!" % [world_config.guardian_name, p_dmg]

	feedback_presented.emit(
		result.correct,
		headline,
		result.explanation_text,
		combat_resolver.boss_hp,
		combat_resolver.player_hp
	)


func _advance_after_feedback() -> void:
	match _next_step_after_feedback:
		CombatResolver.NEXT_VICTORY:
			phase = Phase.VICTORY_SCREEN
			var has_post_upgrade: bool = (
				upgrade_state.pending_upgrade_choices > 0
				and upgrade_pool.draw_two_choices(upgrade_state, settings.untimed_mode).size() > 0
			)
			victory_presented.emit(world_config.guardian_name, world_config.next_world_id, has_post_upgrade)
		CombatResolver.NEXT_DEFEAT:
			phase = Phase.DEFEAT_SCREEN
			defeat_presented.emit(world_config.guardian_name)
		CombatResolver.NEXT_UPGRADE:
			if not _offer_upgrade_cards(false):
				_present_next_challenge()
		_:
			_present_next_challenge()


func _offer_upgrade_cards(is_post_victory: bool) -> bool:
	var untimed: bool = settings.untimed_mode if settings != null else false
	_active_draft_cards = upgrade_pool.draw_two_choices(upgrade_state, untimed)
	if _active_draft_cards.is_empty():
		upgrade_state.pending_upgrade_choices = 0
		return false
	phase = Phase.POST_VICTORY_UPGRADE if is_post_victory else Phase.UPGRADE_DRAFT
	upgrade_choices_offered.emit(_active_draft_cards, is_post_victory)
	return true


func _emit_hp() -> void:
	hp_changed.emit(
		combat_resolver.player_hp,
		combat_resolver.player_max_hp,
		combat_resolver.boss_hp,
		combat_resolver.boss_max_hp
	)


func _on_arena_body_entered(body: Node3D) -> void:
	if body is PlayerRud and phase == Phase.INACTIVE:
		start_encounter()


func _build_arena_props_and_actor() -> void:
	var is_jungle: bool = (world_config != null and world_config.world_id == "forgotten_jungle")
	var is_temple: bool = (world_config != null and world_config.world_id == "lost_temple")
	var is_lab: bool = (world_config != null and world_config.world_id == "mad_laboratory")
	var is_frozen: bool = (world_config != null and world_config.world_id == "frozen_kingdom")
	var is_illusion: bool = (world_config != null and world_config.world_id == "illusion_forest")

	# Circular arena platform
	var ring_mesh: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 7.2
	cyl.bottom_radius = 7.5
	cyl.height = 0.16
	cyl.radial_segments = 24
	ring_mesh.mesh = cyl
	var stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat.albedo_color = Color("#5A428A") if is_illusion else (Color("#7EC8F2") if is_frozen else (Color("#5A7185") if is_lab else (Color("#C2995E") if is_temple else (Color("#586C61") if is_jungle else Color("#8D857B")))))
	stone_mat.roughness = 0.35 if is_illusion else (0.25 if is_frozen else (0.65 if is_lab else 0.90))
	ring_mesh.material_override = stone_mat
	ring_mesh.position = Vector3(0.0, 0.08, 0.0)
	add_child(ring_mesh)

	if is_jungle or is_temple or is_lab or is_frozen or is_illusion:
		var rune_ring: MeshInstance3D = MeshInstance3D.new()
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 6.55
		torus.outer_radius = 6.85
		rune_ring.mesh = torus
		var rune_mat: StandardMaterial3D = StandardMaterial3D.new()
		var r_col: Color = Color("#FF5CE1") if is_illusion else (Color("#5CF2D6") if is_frozen else (Color("#7CE038") if is_lab else (Color("#F7C25A") if is_temple else Color("#5DD4D6"))))
		rune_mat.albedo_color = r_col
		rune_mat.emission_enabled = true
		rune_mat.emission = r_col * 0.68
		rune_ring.material_override = rune_mat
		rune_ring.position = Vector3(0.0, 0.16, 0.0)
		add_child(rune_ring)

	if is_illusion:
		boss_actor = CopycatBossActor.new()
		boss_actor.name = "CopycatBossActor"
	elif is_frozen:
		boss_actor = FrostKingActor.new()
		boss_actor.name = "FrostKingActor"
	elif is_lab:
		boss_actor = ProfessorGooActor.new()
		boss_actor.name = "ProfessorGooActor"
	elif is_temple:
		boss_actor = RiddleMasterActor.new()
		boss_actor.name = "RiddleMasterActor"
	elif is_jungle:
		boss_actor = ForgottenGuardianActor.new()
		boss_actor.name = "ForgottenGuardianActor"
	else:
		boss_actor = PumpkinKingActor.new()
		boss_actor.name = "PumpkinKingActor"
	boss_actor.position = Vector3(0.0, 0.16, -2.6)
	add_child(boss_actor)

	_trigger_area = Area3D.new()
	_trigger_area.name = "ArenaTrigger"
	_trigger_area.collision_layer = 16 # Triggers
	_trigger_area.collision_mask = 2   # Player
	var trig_col: CollisionShape3D = CollisionShape3D.new()
	var trig_cyl: CylinderShape3D = CylinderShape3D.new()
	trig_cyl.radius = 6.2
	trig_cyl.height = 4.0
	trig_col.shape = trig_cyl
	trig_col.position = Vector3(0.0, 2.0, 1.2)
	_trigger_area.add_child(trig_col)
	_trigger_area.body_entered.connect(_on_arena_body_entered)
	add_child(_trigger_area)
