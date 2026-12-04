class_name GameRoot
extends Node

## Top-level vertical slice orchestrator connecting SaveService, DifficultyService,
## BackyardSlice 3D world, BossEncounterController, and UI layers.

@export var world_scene: PackedScene
@export var alternate_world_scene: PackedScene
@export var jungle_world_scene: PackedScene
@export var lab_world_scene: PackedScene
@export var frozen_world_scene: PackedScene
@export var illusion_world_scene: PackedScene
@export var sandbox_world_scene: PackedScene
@export var hud_scene: PackedScene
@export var challenge_panel_scene: PackedScene
@export var upgrade_panel_scene: PackedScene
@export var outcome_overlay_scene: PackedScene
@export var pause_menu_scene: PackedScene
@export var main_menu_scene: PackedScene

var save_service: SaveService
var save_payload: Dictionary = {}
var settings: GameSettings
var upgrade_state: UpgradeState
var upgrade_pool: UpgradePoolService
var arithmetic_gen: ArithmeticGenerator
var pattern_gen: PatternGenerator
var logic_gen: LogicGenerator
var science_gen: ScienceGenerator
var sudoku_gen: SudokuGenerator
var visual_diff_gen: VisualDiffGenerator
var combat_resolver: CombatResolver
var difficulty_service: DifficultyService
var metrics_recorder: SessionMetricsRecorder
var sfx_service: SfxService

var _world_container: Node3D
var _ui_layer: CanvasLayer
var _backyard: BackyardSlice
var _hud: HudPanel
var _challenge_ui: ChallengePanel
var _upgrade_ui: UpgradeDraftPanel
var _outcome_ui: OutcomeOverlay
var _pause_ui: PauseSettingsMenu
var _main_menu_ui: MainMenuOverlay

var _field_draft_cards: Array[UpgradeCardData] = []
var _draft_source: String = "" # "field" or "boss"
var _hp_at_last_carrot_start: int = 100
var _world_index: int = 0
var _using_cape_character: bool = false
var _return_to_main_menu_after_settings: bool = false
var _debug_boost_was_active: bool = false


func _ready() -> void:
	InputMapSetup.ensure_actions()
	_initialize_services()
	sfx_service = SfxService.ensure_attached(self)
	sfx_service.apply_volumes(settings.master_volume, settings.sfx_volume)
	_setup_containers_and_ui()
	if not SceneLaunchState.selected_skin.is_empty():
		settings.selected_skin = SceneLaunchState.selected_skin
	if not SceneLaunchState.selected_weapon.is_empty():
		settings.selected_weapon = SceneLaunchState.selected_weapon
	_using_cape_character = settings.selected_skin in ["adventurer", "jungle_leaf", "royal_gold"]
	SceneLaunchState.using_cape_character = _using_cape_character
	match SceneLaunchState.requested_world_id:
		"chaotic_backyard":
			_world_index = 0
		"forgotten_jungle":
			_world_index = 1
		"lost_temple":
			_world_index = 2
		"mad_laboratory":
			_world_index = 3
		"frozen_kingdom":
			_world_index = 4
		"illusion_forest":
			_world_index = 5
		"nature_sandbox":
			_world_index = 6
		_:
			_world_index = 0
	if _main_menu_ui != null:
		_main_menu_ui.close_menu()
	_load_backyard_world(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _main_menu_ui != null and _main_menu_ui.visible:
			if _main_menu_ui.get_active_view() != "home":
				_main_menu_ui.show_view("home")
			get_viewport().set_input_as_handled()
			return
		_toggle_pause_menu()
		get_viewport().set_input_as_handled()


func _initialize_services() -> void:
	save_service = SaveService.new()
	save_payload = save_service.load_or_recover()
	settings = GameSettings.from_dict(save_payload.get("settings", {}) as Dictionary)

	difficulty_service = DifficultyService.new(
		int(save_payload.get("learning_tier", 1)),
		int(save_payload.get("combat_tier", 1))
	)
	metrics_recorder = SessionMetricsRecorder.new()
	if save_payload.has("skill_metrics") and save_payload["skill_metrics"] is Dictionary:
		metrics_recorder.load_from_dict(save_payload["skill_metrics"] as Dictionary)

	upgrade_state = UpgradeState.new()
	var card_resources: Array[UpgradeCardData] = _load_upgrade_card_resources()
	upgrade_pool = UpgradePoolService.new(card_resources)
	arithmetic_gen = ArithmeticGenerator.new()
	pattern_gen = PatternGenerator.new()
	logic_gen = LogicGenerator.new()
	science_gen = ScienceGenerator.new()
	sudoku_gen = SudokuGenerator.new()
	visual_diff_gen = VisualDiffGenerator.new()
	combat_resolver = CombatResolver.new(100, 120)


func _load_upgrade_card_resources() -> Array[UpgradeCardData]:
	var paths: Array[String] = [
		"res://resources/upgrades/big_bonk.tres",
		"res://resources/upgrades/time_wizard.tres",
		"res://resources/upgrades/second_chance.tres",
		"res://resources/upgrades/brain_boost.tres",
		"res://resources/upgrades/combo_master.tres",
		"res://resources/upgrades/safety_shield.tres",
	]
	var loaded: Array[UpgradeCardData] = []
	for p: String in paths:
		if ResourceLoader.exists(p):
			var res: Resource = load(p)
			if res is UpgradeCardData:
				loaded.append(res as UpgradeCardData)
	return loaded


func _setup_containers_and_ui() -> void:
	_world_container = Node3D.new()
	_world_container.name = "WorldContainer"
	add_child(_world_container)

	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "UILayer"
	add_child(_ui_layer)

	_hud = (hud_scene.instantiate() as HudPanel) if hud_scene != null else HudPanel.new()
	_challenge_ui = (challenge_panel_scene.instantiate() as ChallengePanel) if challenge_panel_scene != null else ChallengePanel.new()
	_upgrade_ui = (upgrade_panel_scene.instantiate() as UpgradeDraftPanel) if upgrade_panel_scene != null else UpgradeDraftPanel.new()
	_outcome_ui = (outcome_overlay_scene.instantiate() as OutcomeOverlay) if outcome_overlay_scene != null else OutcomeOverlay.new()
	_pause_ui = (pause_menu_scene.instantiate() as PauseSettingsMenu) if pause_menu_scene != null else PauseSettingsMenu.new()
	_main_menu_ui = (main_menu_scene.instantiate() as MainMenuOverlay) if main_menu_scene != null else MainMenuOverlay.new()

	_ui_layer.add_child(_hud)
	_ui_layer.add_child(_challenge_ui)
	_ui_layer.add_child(_upgrade_ui)
	_ui_layer.add_child(_outcome_ui)
	_ui_layer.add_child(_pause_ui)
	_ui_layer.add_child(_main_menu_ui)

	_hud.pause_requested.connect(_toggle_pause_menu)
	_challenge_ui.answer_selected.connect(_on_challenge_answer_selected)
	_challenge_ui.hint_requested.connect(_on_challenge_hint_requested)
	_upgrade_ui.card_chosen.connect(_on_upgrade_card_chosen)
	_outcome_ui.primary_pressed.connect(_on_outcome_primary)
	_outcome_ui.secondary_pressed.connect(_on_outcome_secondary)
	_pause_ui.settings_changed.connect(_on_settings_changed)
	_pause_ui.resume_requested.connect(_on_pause_resumed)
	_pause_ui.fresh_run_requested.connect(func() -> void: _start_fresh_run())
	_pause_ui.main_menu_requested.connect(_open_main_menu)
	_pause_ui.switch_map_requested.connect(_on_switch_map_requested)
	_pause_ui.switch_character_requested.connect(_on_switch_character_requested)
	_pause_ui.debug_action_requested.connect(_on_debug_action_requested)
	_pause_ui.age_band_changed.connect(_on_age_band_changed)

	_main_menu_ui.play_world_requested.connect(_on_main_menu_play_world)
	_main_menu_ui.settings_requested.connect(_on_main_menu_settings_requested)
	_main_menu_ui.quit_requested.connect(_on_main_menu_quit_requested)


func _load_backyard_world(reset_upgrades: bool) -> void:
	if _backyard != null and is_instance_valid(_backyard):
		_backyard.queue_free()
		_backyard = null

	if reset_upgrades:
		upgrade_state.reset_for_new_run()
	combat_resolver.heal_player_full()
	_hp_at_last_carrot_start = combat_resolver.player_hp

	_challenge_ui.hide_panel()
	_upgrade_ui.hide_panel()
	_outcome_ui.hide_overlay()
	_hud.hide_boss_bar()

	var scenes_list: Array[PackedScene] = []
	for sc: PackedScene in [world_scene, alternate_world_scene, jungle_world_scene, lab_world_scene, frozen_world_scene, illusion_world_scene, sandbox_world_scene]:
		if sc != null:
			scenes_list.append(sc)
	var active_packed: PackedScene = scenes_list[_world_index % scenes_list.size()] if not scenes_list.is_empty() else null
	_backyard = (active_packed.instantiate() as BackyardSlice) if active_packed != null else BackyardSlice.new()
	var chosen_player_path: String = "res://scenes/player/player_rud.tscn" if _using_cape_character else "res://scenes/player/player_rud_classic.tscn"
	if ResourceLoader.exists(chosen_player_path):
		_backyard.player_scene = load(chosen_player_path) as PackedScene
	_world_container.add_child(_backyard)

	if _backyard is NatureTestScene:
		var nature_world: NatureTestScene = _backyard as NatureTestScene
		nature_world.bonus_xp_pedestal_triggered.connect(_on_bonus_xp_pedestal)
		nature_world.test_hazard_touched.connect(func(dmg: int) -> void:
			_backyard.player.play_hit_reaction()
			_on_player_took_ordinary_hit(dmg, Vector3.ZERO)
		)
	elif _backyard is ForgottenJungleSlice:
		var jungle_world: ForgottenJungleSlice = _backyard as ForgottenJungleSlice
		jungle_world.jungle_hazard_touched.connect(func(dmg: int) -> void:
			_backyard.player.play_hit_reaction()
			_on_player_took_ordinary_hit(dmg, Vector3.ZERO)
		)
	elif _backyard is LostTempleSlice:
		var temple_world: LostTempleSlice = _backyard as LostTempleSlice
		temple_world.temple_hazard_touched.connect(func(dmg: int) -> void:
			_backyard.player.play_hit_reaction()
			_on_player_took_ordinary_hit(dmg, Vector3.ZERO)
		)
	elif _backyard is MadLaboratorySlice:
		var lab_world: MadLaboratorySlice = _backyard as MadLaboratorySlice
		lab_world.lab_hazard_touched.connect(func(dmg: int) -> void:
			_backyard.player.play_hit_reaction()
			_on_player_took_ordinary_hit(dmg, Vector3.ZERO)
		)
	elif _backyard is FrozenKingdomSlice:
		var frozen_world: FrozenKingdomSlice = _backyard as FrozenKingdomSlice
		frozen_world.frozen_hazard_touched.connect(func(dmg: int) -> void:
			_backyard.player.play_hit_reaction()
			_on_player_took_ordinary_hit(dmg, Vector3.ZERO)
		)
	elif _backyard is IllusionForestSlice:
		var illusion_world: IllusionForestSlice = _backyard as IllusionForestSlice
		illusion_world.illusion_hazard_touched.connect(func(dmg: int) -> void:
			_backyard.player.play_hit_reaction()
			_on_player_took_ordinary_hit(dmg, Vector3.ZERO)
		)

	_backyard.player.upgrade_state = upgrade_state
	_backyard.player.reduced_motion = settings.reduced_motion
	_backyard.player.apply_customization(settings.selected_skin, settings.selected_weapon)
	_backyard.player.took_ordinary_hit.connect(_on_player_took_ordinary_hit)
	_backyard.update_carrot_speeds(difficulty_service.get_combat_enemy_speed_multiplier())

	for child: Node in _backyard.get_children():
		if child is AngryCarrot:
			(child as AngryCarrot).defeated.connect(_on_carrot_defeated)

	_backyard.checkpoint_reached.connect(func(msg: String) -> void:
		SfxService.trigger("checkpoint")
		_hud.set_objective(msg)
	)
	_backyard.exit_portal_entered.connect(_on_exit_portal_entered)

	var boss_ctrl: BossEncounterController = _backyard.boss_controller
	boss_ctrl.configure_services(
		arithmetic_gen,
		combat_resolver,
		upgrade_pool,
		upgrade_state,
		difficulty_service,
		metrics_recorder,
		settings,
		pattern_gen,
		logic_gen,
		science_gen,
		sudoku_gen,
		visual_diff_gen
	)
	boss_ctrl.encounter_started.connect(_on_boss_encounter_started)
	boss_ctrl.challenge_presented.connect(_on_boss_challenge_presented)
	boss_ctrl.timer_updated.connect(_challenge_ui.update_timer)
	boss_ctrl.feedback_presented.connect(_on_boss_feedback_presented)
	boss_ctrl.upgrade_choices_offered.connect(_on_boss_upgrade_offered)
	boss_ctrl.victory_presented.connect(_on_boss_victory_presented)
	boss_ctrl.defeat_presented.connect(_on_boss_defeat_presented)
	boss_ctrl.encounter_finished_victory.connect(_on_boss_encounter_completed)
	boss_ctrl.hp_changed.connect(_on_encounter_hp_changed)

	_hud.update_player_vitals(combat_resolver.player_hp, combat_resolver.player_max_hp, upgrade_state)
	if _backyard is IllusionForestSlice:
		_hud.set_objective("World 6 — Illusion Forest: Cross the mirror bridge, dodge Mirage Rings, and spot Visual Differences against The Copycat!")
	elif _backyard is FrozenKingdomSlice:
		_hud.set_objective("World 5 — Frozen Kingdom: Cross the crystal ice bridge, dodge Frost Spikes, and solve 4x4 Mini-Sudoku against the Frost King!")
	elif _backyard is MadLaboratorySlice:
		_hud.set_objective("World 4 — Mad Laboratory: Cross the ooze catwalk, dodge Chemical Spills, and complete Science Experiments against Professor Goo!")
	elif _backyard is LostTempleSlice:
		_hud.set_objective("World 3 — Lost Temple: Cross the sand chasm, dodge Rune Traps, and solve Logic & Memory riddles against the Riddle Master!")
	elif _backyard is ForgottenJungleSlice:
		_hud.set_objective("World 2 — Forgotten Jungle: Cross the log bridge, dodge Spore Pools, and solve Number Patterns against the Forgotten Guardian!")
	else:
		_hud.set_objective("World 1 — Chaotic Backyard: Defeat Carrots for XP & reach Pumpkin King's stone ring!")
	_apply_debug_settings_to_runtime()
	_sync_player_input_lock()


func _start_fresh_run() -> void:
	# Approved rule: Fresh run resets combat upgrades while preserving unlocked worlds & saved metrics.
	_load_backyard_world(true)


func _on_switch_map_requested() -> void:
	_world_index = (_world_index + 1) % 7
	_load_backyard_world(false)


func _on_switch_character_requested() -> void:
	_using_cape_character = not _using_cape_character
	settings.selected_skin = "adventurer" if _using_cape_character else "classic"
	SceneLaunchState.selected_skin = settings.selected_skin
	SceneLaunchState.using_cape_character = _using_cape_character
	_persist_progress()
	_load_backyard_world(false)


func _on_bonus_xp_pedestal(xp_amount: int) -> void:
	var gained: int = upgrade_state.add_xp(xp_amount)
	_hud.update_player_vitals(combat_resolver.player_hp, combat_resolver.player_max_hp, upgrade_state)
	if gained > 0 and _backyard != null and _backyard.boss_controller.phase == BossEncounterController.Phase.INACTIVE:
		_try_present_field_upgrade()


func _on_player_took_ordinary_hit(damage: int, _knockback: Vector3) -> void:
	SfxService.trigger("hurt")
	combat_resolver.apply_ordinary_damage_to_player(damage, upgrade_state)
	_hud.update_player_vitals(combat_resolver.player_hp, combat_resolver.player_max_hp, upgrade_state)

	if combat_resolver.player_hp <= 0:
		difficulty_service.record_ordinary_combat_encounter(false, 1.0)
		_backyard.update_carrot_speeds(difficulty_service.get_combat_enemy_speed_multiplier())
		combat_resolver.heal_player_full()
		_hp_at_last_carrot_start = combat_resolver.player_hp
		_backyard.respawn_player_at_checkpoint()
		_hud.update_player_vitals(combat_resolver.player_hp, combat_resolver.player_max_hp, upgrade_state)
		_hud.set_objective("Respawned at Checkpoint! Your earned upgrades are safe.")
		_refresh_telemetry_hud()
		_persist_progress()


func _on_carrot_defeated(xp_reward: int) -> void:
	var hp_lost_ratio: float = float(maxi(0, _hp_at_last_carrot_start - combat_resolver.player_hp)) / float(combat_resolver.player_max_hp)
	_hp_at_last_carrot_start = combat_resolver.player_hp
	difficulty_service.record_ordinary_combat_encounter(true, hp_lost_ratio)
	_backyard.update_carrot_speeds(difficulty_service.get_combat_enemy_speed_multiplier())

	var gained_levels: int = upgrade_state.add_xp(xp_reward)
	_hud.update_player_vitals(combat_resolver.player_hp, combat_resolver.player_max_hp, upgrade_state)
	_refresh_telemetry_hud()
	_persist_progress()

	if gained_levels > 0 and _backyard.boss_controller.phase == BossEncounterController.Phase.INACTIVE:
		_try_present_field_upgrade()


func _try_present_field_upgrade() -> void:
	if upgrade_state.pending_upgrade_choices <= 0:
		_sync_player_input_lock()
		return
	_field_draft_cards = upgrade_pool.draw_two_choices(upgrade_state, settings.untimed_mode)
	if _field_draft_cards.is_empty():
		upgrade_state.pending_upgrade_choices = 0
		_sync_player_input_lock()
		return
	_draft_source = "field"
	SfxService.trigger("level_up")
	_upgrade_ui.present_cards(_field_draft_cards, false)
	_sync_player_input_lock()


func _on_boss_encounter_started(boss_name: String, boss_hp: int, boss_max_hp: int) -> void:
	_hud.show_boss_bar(boss_name, boss_hp, boss_max_hp)
	var skill: String = _backyard.boss_controller.world_config.challenge_skill if _backyard != null else "arithmetic"
	var skill_label: String = "Find-the-Difference" if skill == "visual_diff" else ("4x4 Mini-Sudoku" if skill == "sudoku" else ("Virtual Science" if skill == "science" else ("Logic & Memory" if skill == "logic" else ("Number Patterns" if skill == "patterns" else "Arithmetic"))))
	_hud.set_objective("Solve %s ([1]/[2]/[3] or Click) to damage %s!" % [skill_label, boss_name])
	_sync_player_input_lock()


func _on_boss_challenge_presented(challenge: ChallengeData, time_limit: float, untimed: bool, hints: int) -> void:
	_upgrade_ui.hide_panel()
	_outcome_ui.hide_overlay()
	_challenge_ui.present_challenge(challenge, time_limit, untimed, hints)
	_sync_player_input_lock()


func _on_challenge_answer_selected(option_idx: int) -> void:
	if _backyard != null and _backyard.boss_controller != null:
		_backyard.boss_controller.submit_answer(option_idx)


func _on_challenge_hint_requested() -> void:
	if _backyard == null or _backyard.boss_controller == null:
		return
	var hint: String = _backyard.boss_controller.use_hint_on_current_challenge()
	if not hint.is_empty():
		_challenge_ui.show_hint_text(hint, upgrade_state.hint_charges)
		_hud.update_player_vitals(combat_resolver.player_hp, combat_resolver.player_max_hp, upgrade_state)


func _on_boss_feedback_presented(correct: bool, headline: String, explanation: String, boss_hp: int, _player_hp: int) -> void:
	_challenge_ui.show_feedback(correct, headline, explanation)
	_hud.show_boss_bar(_backyard.boss_controller.world_config.guardian_name, boss_hp, combat_resolver.boss_max_hp)
	_refresh_telemetry_hud()
	_persist_progress()


func _on_boss_upgrade_offered(cards: Array[UpgradeCardData], is_post_victory: bool) -> void:
	_draft_source = "boss"
	SfxService.trigger("level_up")
	_challenge_ui.hide_panel()
	_upgrade_ui.present_cards(cards, is_post_victory)
	_sync_player_input_lock()


func _on_upgrade_card_chosen(card_index: int) -> void:
	if _draft_source == "field":
		if card_index >= 0 and card_index < _field_draft_cards.size():
			var updated_hp: int = upgrade_pool.apply_card(
				_field_draft_cards[card_index],
				upgrade_state,
				combat_resolver.player_hp,
				combat_resolver.player_max_hp
			)
			combat_resolver.set_player_hp(updated_hp)
			_hud.update_player_vitals(combat_resolver.player_hp, combat_resolver.player_max_hp, upgrade_state)
		if upgrade_state.pending_upgrade_choices > 0:
			_try_present_field_upgrade()
		else:
			_draft_source = ""
			_sync_player_input_lock()
	elif _draft_source == "boss" and _backyard != null:
		_backyard.boss_controller.select_upgrade_card(card_index)
		_hud.update_player_vitals(combat_resolver.player_hp, combat_resolver.player_max_hp, upgrade_state)


func _on_boss_victory_presented(boss_name: String, unlocked_world_id: String, has_post_upgrade: bool) -> void:
	SfxService.trigger("victory")
	_challenge_ui.hide_panel()
	if _backyard != null and _backyard.player != null:
		_backyard.player.play_celebrate()
	save_payload = save_service.unlock_world(save_payload, unlocked_world_id)
	var cos_list: Array = save_payload.get("cosmetics", []) as Array
	if unlocked_world_id == "forgotten_jungle":
		for cid: String in ["jungle_leaf", "hunter_bow"]:
			if not cos_list.has(cid):
				cos_list.append(cid)
	elif unlocked_world_id == "lost_temple":
		for cid2: String in ["royal_gold", "battle_axe"]:
			if not cos_list.has(cid2):
				cos_list.append(cid2)
	save_payload["cosmetics"] = cos_list
	_persist_progress()
	_outcome_ui.show_boss_victory(boss_name, unlocked_world_id, has_post_upgrade)
	_sync_player_input_lock()


func _on_boss_defeat_presented(boss_name: String) -> void:
	_challenge_ui.hide_panel()
	_persist_progress()
	_outcome_ui.show_boss_defeat(boss_name)
	_sync_player_input_lock()


func _on_boss_encounter_completed() -> void:
	_hud.hide_boss_bar()
	_backyard.unlock_exit_portal()
	var g_name: String = _backyard.boss_controller.world_config.guardian_name if _backyard != null else "the Guardian"
	_hud.set_objective("Victory! Walk through the glowing Exit Gate behind %s!" % g_name)
	_sync_player_input_lock()


func _on_encounter_hp_changed(player_hp: int, player_max_hp: int, boss_hp: int, boss_max_hp: int) -> void:
	_hud.update_player_vitals(player_hp, player_max_hp, upgrade_state)
	if _backyard != null and _backyard.boss_controller.phase != BossEncounterController.Phase.INACTIVE and _backyard.boss_controller.phase != BossEncounterController.Phase.COMPLETED:
		_hud.show_boss_bar(_backyard.boss_controller.world_config.guardian_name, boss_hp, boss_max_hp)


func _on_outcome_primary(mode: String) -> void:
	if mode == "boss_victory":
		_backyard.boss_controller.acknowledge_victory()
		_sync_player_input_lock()
	elif mode == "boss_defeat":
		_backyard.boss_controller.retry_encounter()
		_sync_player_input_lock()
	elif mode == "slice_complete":
		var cur_id: String = _backyard.boss_controller.world_config.world_id if (_backyard != null and _backyard.boss_controller != null) else ""
		if cur_id == "chaotic_backyard":
			_world_index = 1 # Enter World 2 (Forgotten Jungle) keeping earned upgrades!
			_load_backyard_world(false)
		elif cur_id == "forgotten_jungle":
			_world_index = 2 # Enter World 3 (Lost Temple) keeping earned upgrades!
			_load_backyard_world(false)
		elif cur_id == "lost_temple":
			_world_index = 3 # Enter World 4 (Mad Laboratory) keeping earned upgrades!
			_load_backyard_world(false)
		elif cur_id == "mad_laboratory":
			_world_index = 4 # Enter World 5 (Frozen Kingdom) keeping earned upgrades!
			_load_backyard_world(false)
		elif cur_id == "frozen_kingdom":
			_world_index = 5 # Enter World 6 (Illusion Forest) keeping earned upgrades!
			_load_backyard_world(false)
		else:
			_start_fresh_run()


func _on_outcome_secondary(mode: String) -> void:
	if mode == "boss_defeat":
		_start_fresh_run()
	elif mode == "slice_complete":
		_sync_player_input_lock()


func _on_exit_portal_entered() -> void:
	var cfg: WorldConfigData = _backyard.boss_controller.world_config if (_backyard != null and _backyard.boss_controller != null) else null
	var cur_id: String = cfg.world_id if cfg != null else "chaotic_backyard"
	var next_id: String = cfg.next_world_id if cfg != null else "forgotten_jungle"
	_outcome_ui.show_slice_complete(cur_id, next_id)
	_sync_player_input_lock()


func _toggle_pause_menu() -> void:
	if _pause_ui.visible:
		_pause_ui.close_menu()
		_on_pause_resumed()
	else:
		if _backyard != null and _backyard.boss_controller != null:
			_backyard.boss_controller.set_external_paused(true)
		_pause_ui.open_with_settings(settings, upgrade_state.damage_bonus_pct if settings.debug_mode else -1.0)
		_sync_player_input_lock()


func _open_main_menu() -> void:
	_persist_progress()
	SceneLaunchState.using_cape_character = _using_cape_character
	SceneLaunchState.selected_skin = settings.selected_skin
	SceneLaunchState.selected_weapon = settings.selected_weapon
	if get_tree() != null and ResourceLoader.exists("res://scenes/main/main_menu.tscn"):
		get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")


func _on_main_menu_play_world(world_id: String) -> void:
	_return_to_main_menu_after_settings = false
	_main_menu_ui.close_menu()
	if _hud != null:
		_hud.visible = true
	match world_id:
		"chaotic_backyard":
			_world_index = 0
		"forgotten_jungle":
			_world_index = 1
		"lost_temple":
			_world_index = 2
		"mad_laboratory":
			_world_index = 3
		"frozen_kingdom":
			_world_index = 4
		"illusion_forest":
			_world_index = 5
		"nature_sandbox":
			_world_index = 6
		_:
			_world_index = 0
	_load_backyard_world(false)


func _on_main_menu_settings_requested() -> void:
	_return_to_main_menu_after_settings = true
	_main_menu_ui.close_menu()
	_pause_ui.open_with_settings(settings, upgrade_state.damage_bonus_pct)
	_sync_player_input_lock()


func _on_main_menu_quit_requested() -> void:
	_persist_progress()
	if DisplayServer.get_name() != "headless":
		get_tree().quit()


func _on_pause_resumed() -> void:
	if _return_to_main_menu_after_settings:
		_open_main_menu()
		return
	if _backyard != null and _backyard.boss_controller != null:
		_backyard.boss_controller.set_external_paused(false)
	_sync_player_input_lock()


func _on_settings_changed(updated: GameSettings) -> void:
	settings = updated
	if sfx_service != null:
		sfx_service.apply_volumes(settings.master_volume, settings.sfx_volume)
	if _backyard != null:
		_backyard.player.reduced_motion = settings.reduced_motion
		if _backyard.boss_controller != null and _backyard.boss_controller.boss_actor != null:
			_backyard.boss_controller.boss_actor.reduced_motion = settings.reduced_motion
	_apply_debug_settings_to_runtime()
	_persist_progress()


func _apply_debug_settings_to_runtime() -> void:
	if settings.debug_mode:
		_debug_boost_was_active = true
		combat_resolver.god_mode = settings.god_mode
		combat_resolver.base_correct_damage = settings.custom_base_damage
		upgrade_state.damage_bonus_pct = clampf(settings.debug_damage_boost_pct, 0.0, UpgradeState.MAX_PCT_BONUS)
		if _backyard != null:
			_backyard.set_enemy_ai_enabled(settings.enemy_ai_enabled)
			if _backyard.player != null:
				_backyard.player.set_sword_base_damage_override(settings.custom_base_damage)
	else:
		if _debug_boost_was_active:
			_debug_boost_was_active = false
			upgrade_state.damage_bonus_pct = clampf(float(upgrade_state.get_stacks("big_bonk")) * 0.25, 0.0, UpgradeState.MAX_PCT_BONUS)
		combat_resolver.god_mode = false
		combat_resolver.base_correct_damage = 15
		if _backyard != null:
			_backyard.set_enemy_ai_enabled(true)
			if _backyard.player != null:
				_backyard.player.set_sword_base_damage_override(-1)
	if _hud != null:
		_hud.update_player_vitals(combat_resolver.player_hp, combat_resolver.player_max_hp, upgrade_state)
		_refresh_telemetry_hud()


func _on_age_band_changed(band_id: String) -> void:
	if difficulty_service != null:
		difficulty_service.set_learning_tier_from_preset(GameSettings.get_base_tier_for_age_band(band_id))
	_refresh_telemetry_hud()
	_persist_progress()


func _refresh_telemetry_hud() -> void:
	if _hud == null or difficulty_service == null or settings == null:
		return
	_hud.update_supervisor_telemetry(
		settings.debug_mode,
		GameSettings.get_age_band_label(settings.learner_age_band),
		difficulty_service.learning_tier,
		difficulty_service.combat_tier,
		difficulty_service.get_recent_learning_accuracy_pct(),
		difficulty_service.get_recent_learning_window_count()
	)


func _on_debug_action_requested(action_id: String) -> void:
	if _backyard != null and _backyard.boss_controller != null:
		_backyard.boss_controller.set_external_paused(false)

	match action_id:
		"grant_level":
			upgrade_state.add_xp(upgrade_state.xp_per_level)
			_hud.update_player_vitals(combat_resolver.player_hp, combat_resolver.player_max_hp, upgrade_state)
			if _backyard != null and _backyard.boss_controller.phase == BossEncounterController.Phase.INACTIVE:
				_try_present_field_upgrade()
				return
		"full_heal":
			combat_resolver.heal_player_full()
			upgrade_state.hint_charges = mini(UpgradeState.MAX_HINT_CHARGES, upgrade_state.hint_charges + 2)
			upgrade_state.mistake_shields = mini(UpgradeState.MAX_MISTAKE_SHIELDS, upgrade_state.mistake_shields + 1)
			_hud.update_player_vitals(combat_resolver.player_hp, combat_resolver.player_max_hp, upgrade_state)
			_hud.set_objective("[Debug] Restored 100 HP, +2 Hints, and +1 Safety Shield!")
		"warp_boss":
			if _backyard != null and _backyard.player != null:
				_backyard.player.reset_at_position(_backyard.get_boss_warp_position())
				_hud.set_objective("[Debug] Warped to Pumpkin King's Arena — step forward into the stone ring!")

	_sync_player_input_lock()


func _persist_progress() -> void:
	save_payload["settings"] = settings.to_dict()
	save_payload["learning_tier"] = difficulty_service.learning_tier
	save_payload["combat_tier"] = difficulty_service.combat_tier
	save_payload["skill_metrics"] = metrics_recorder.to_dict()
	save_service.save_atomic(save_payload)


func _sync_player_input_lock() -> void:
	if _backyard == null or _backyard.player == null:
		return
	var boss_active: bool = (
		_backyard.boss_controller != null
		and _backyard.boss_controller.phase != BossEncounterController.Phase.INACTIVE
		and _backyard.boss_controller.phase != BossEncounterController.Phase.COMPLETED
	)
	var modal_open: bool = (
		(_main_menu_ui != null and _main_menu_ui.visible)
		or _pause_ui.visible
		or _upgrade_ui.visible
		or _outcome_ui.visible
		or _challenge_ui.visible
		or boss_active
	)
	if _hud != null:
		_hud.set_goal_banner_visible(not modal_open)
	if _backyard != null:
		var menu_blocking: bool = (_main_menu_ui != null and _main_menu_ui.visible) or _pause_ui.visible
		var ai_allowed: bool = (not menu_blocking) and ((not settings.debug_mode) or settings.enemy_ai_enabled)
		_backyard.set_enemy_ai_enabled(ai_allowed)
	_backyard.player.set_controls_enabled(not modal_open, false)
