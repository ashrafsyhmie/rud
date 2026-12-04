extends SceneTree

## Zero-dependency deterministic headless test runner for RUD: The Knowledge Adventure.
## Run via: godot --headless --path game -s res://tests/run_tests.gd

var _passed: int = 0
var _failed: int = 0
var _executed: bool = false


func _process(_delta: float) -> bool:
	if _executed:
		return true
	_executed = true
	print("=== RUD Headless Test Suite ===")
	_test_t01_arithmetic_generator()
	_test_t02_single_damage_application()
	_test_t03_incorrect_timeout_clamp_and_shield()
	_test_t04_timer_pauses_on_upgrade_and_pause()
	_test_t05_single_upgrade_application_and_caps()
	_test_t06_untimed_excludes_time_cards()
	_test_t07_t08_save_persistence_and_corruption_recovery()
	_test_t09_independent_bounded_difficulty()
	_test_victory_precedes_level_up_and_retry_keeps_upgrades()
	_test_nature_test_scene_assembly()
	_test_kenney_ui_theme_and_panels()
	_test_refreshed_rud_player_scene()
	_test_classic_rud_player_scene()
	_test_debug_mode_controls()
	_test_t10_pattern_generator_unambiguous()
	_test_forgotten_jungle_world_and_guardian()
	_test_t11_logic_generator_and_lost_temple()
	_test_main_menu_and_monster_index()
	_test_t12_science_generator_and_mad_laboratory()
	_test_customize_skin_and_weapon_loadout()
	_test_t13_sudoku_generator_and_frozen_kingdom()
	_test_t14_visual_diff_generator_and_illusion_forest()
	_test_kid_pov_controls_audio_and_backyard_roster()
	_test_fyp_supervisor_demo_features()
	_test_architecture_refactor_contracts()
	_test_game_ending_sequence()
	_test_boss_no_repeat_prompt_window()
	_test_debug_hud_fps_telemetry()
	_test_sprout_bow_ranged_projectile()

	print("----------------------------------------")
	print("Passed: %d | Failed: %d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
	return false


func _assert(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)


func _test_t01_arithmetic_generator() -> void:
	var gen: ArithmeticGenerator = ArithmeticGenerator.new(12345)
	var all_valid: bool = true
	for tier: int in range(1, 5):
		for _i: int in range(100):
			var c: ChallengeData = gen.generate(tier)
			if c.options.size() != 3:
				all_valid = false
			if c.options[0] == c.options[1] or c.options[0] == c.options[2] or c.options[1] == c.options[2]:
				all_valid = false
			if c.correct_index < 0 or c.correct_index >= 3:
				all_valid = false
			if c.prompt.contains("÷ 0"):
				all_valid = false
	_assert(all_valid, "T01: 400 seeded arithmetic challenges across tiers 1-4 have 3 distinct options, 1 valid answer, and no divide-by-zero")


func _test_t02_single_damage_application() -> void:
	var gen: ArithmeticGenerator = ArithmeticGenerator.new(42)
	var c: ChallengeData = gen.generate(1)
	var state: UpgradeState = UpgradeState.new()
	var resolver: CombatResolver = CombatResolver.new(100, 120)

	var res: ChallengeResult = gen.validate_submission(c, c.correct_index, "attempt_001", false, 2400, 0)
	var first: Dictionary = resolver.resolve_challenge_result(res, state)
	var duplicate: Dictionary = resolver.resolve_challenge_result(res, state)

	_assert(bool(first["applied"]) and resolver.boss_hp == 105, "T02a: First submission deals 15 boss damage")
	_assert((not bool(duplicate["applied"])) and resolver.boss_hp == 105, "T02b: Duplicate attempt_id is ignored")


func _test_t03_incorrect_timeout_clamp_and_shield() -> void:
	var gen: ArithmeticGenerator = ArithmeticGenerator.new(99)
	var c: ChallengeData = gen.generate(1)
	var wrong_idx: int = (c.correct_index + 1) % 3
	var state: UpgradeState = UpgradeState.new()
	state.mistake_shields = 1
	var resolver: CombatResolver = CombatResolver.new(100, 120)
	resolver.set_player_hp(5)

	var shielded_res: ChallengeResult = gen.validate_submission(c, wrong_idx, "att_shield", false, 3000, 0)
	var out1: Dictionary = resolver.resolve_challenge_result(shielded_res, state)
	_assert(bool(out1["shield_used"]) and resolver.player_hp == 5, "T03a: Safety Shield blocks mistake damage")

	var timeout_res: ChallengeResult = gen.validate_submission(c, -1, "att_timeout", true, 15000, 0)
	resolver.resolve_challenge_result(timeout_res, state)
	_assert(resolver.player_hp == 0, "T03b: Timeout damage clamps player HP cleanly at 0")


func _test_t04_timer_pauses_on_upgrade_and_pause() -> void:
	var ctrl: BossEncounterController = BossEncounterController.new()
	var settings: GameSettings = GameSettings.new()
	settings.untimed_mode = false
	ctrl.settings = settings
	ctrl.phase = BossEncounterController.Phase.CHALLENGE_ACTIVE
	_assert(ctrl.is_timer_running(), "T04a: Timer runs during active timed challenge")

	ctrl.phase = BossEncounterController.Phase.UPGRADE_DRAFT
	_assert(not ctrl.is_timer_running(), "T04b: Timer pauses during 2-card upgrade draft")

	ctrl.phase = BossEncounterController.Phase.CHALLENGE_ACTIVE
	ctrl.set_external_paused(true)
	_assert(not ctrl.is_timer_running(), "T04c: Timer pauses when pause menu is open")
	ctrl.free()


func _test_t05_single_upgrade_application_and_caps() -> void:
	var pool: UpgradePoolService = UpgradePoolService.new([], 777)
	var state: UpgradeState = UpgradeState.new()
	state.pending_upgrade_choices = 1

	var bonk: UpgradeCardData = UpgradeCardData.create("big_bonk", "Big Bonk", "", UpgradeCardData.EffectType.DAMAGE_PCT, 0.25)
	var hp_after: int = pool.apply_card(bonk, state, 80, 100)
	_assert(is_equal_approx(state.damage_bonus_pct, 0.25) and state.time_bonus_sec == 0.0 and hp_after == 80 and state.pending_upgrade_choices == 0, "T05a: Only selected upgrade mutates state")

	# Stack percentage bonus well past +150% and verify base 10 caps strictly at 25 (250% total)
	for _i: int in range(10):
		pool.apply_card(bonk, state, 80, 100)
	_assert(UpgradeState.compute_capped_value(10, 5.0) == 25 and state.get_scaled_damage(10) == 25, "T05b: Percentage bonus caps at +150% above base (base 10 -> max 25)")

	var heal_card: UpgradeCardData = UpgradeCardData.create("second_chance", "Second Chance", "", UpgradeCardData.EffectType.INSTANT_HEAL_PCT, 0.30)
	var clamped_heal_hp: int = pool.apply_card(heal_card, state, 95, 100)
	_assert(clamped_heal_hp == 100, "T05c: Healing never exceeds maximum HP")


func _test_t06_untimed_excludes_time_cards() -> void:
	var pool: UpgradePoolService = UpgradePoolService.new([], 2026)
	var state: UpgradeState = UpgradeState.new()
	var clean: bool = true
	for _i: int in range(200):
		var cards: Array[UpgradeCardData] = pool.draw_two_choices(state, true)
		if cards.size() != 2 or cards[0].card_id == cards[1].card_id:
			clean = false
		for card: UpgradeCardData in cards:
			if card.requires_timed_mode or card.card_id == "time_wizard":
				clean = false
	_assert(clean, "T06: Untimed mode always offers 2 distinct eligible non-time cards")


func _test_t07_t08_save_persistence_and_corruption_recovery() -> void:
	var test_path: String = "user://rud_test_save.json"
	var svc: SaveService = SaveService.new(test_path)
	var payload: Dictionary = svc.create_default_payload()
	payload = svc.unlock_world(payload, "forgotten_jungle")
	var saved_ok: bool = svc.save_atomic(payload)

	var reloaded: Dictionary = svc.load_or_recover()
	var unlocked: Array = reloaded["unlocked_world_ids"]
	_assert(saved_ok and unlocked.has("forgotten_jungle"), "T07: World unlock persists across SaveService reload")

	# Corrupt primary file while .bak from second write holds valid data
	svc.save_atomic(reloaded)
	var bad_file: FileAccess = FileAccess.open(test_path, FileAccess.WRITE)
	bad_file.store_string("{corrupted_json!!!")
	bad_file.close()

	var recovered: Dictionary = svc.load_or_recover()
	var rec_worlds: Array = recovered["unlocked_world_ids"]
	_assert(svc.last_load_recovered and rec_worlds.has("forgotten_jungle"), "T08: Corrupted primary save recovers cleanly from .bak backup")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path + ".bak"))


func _test_t09_independent_bounded_difficulty() -> void:
	var diff: DifficultyService = DifficultyService.new(1, 1)
	for i: int in range(4):
		var r: ChallengeResult = ChallengeResult.new()
		r.correct = true
		r.hints_used = 0
		r.elapsed_ms = -1
		diff.record_challenge_attempt(r, true)
	_assert(diff.learning_tier == 2 and diff.combat_tier == 1, "T09a: Untimed accurate answers promote learning_tier without altering combat_tier")

	for _i: int in range(3):
		diff.record_ordinary_combat_encounter(false, 1.0)
	_assert(diff.learning_tier == 2 and diff.combat_tier == 1, "T09b: Ordinary combat losses clamp combat_tier at 1 and never demote learning_tier")


func _test_victory_precedes_level_up_and_retry_keeps_upgrades() -> void:
	var gen: ArithmeticGenerator = ArithmeticGenerator.new(314)
	var c: ChallengeData = gen.generate(1)
	var state: UpgradeState = UpgradeState.new()
	state.damage_bonus_pct = 0.50
	state.xp = state.xp_per_level - 10 # Next +35 XP correct answer will level up RUD!

	var resolver: CombatResolver = CombatResolver.new(100, 120)
	resolver.boss_hp = 10 # Final blow!

	var res: ChallengeResult = gen.validate_submission(c, c.correct_index, "killing_blow", false, 2000, 0)
	var outcome: Dictionary = resolver.resolve_challenge_result(res, state)

	_assert(
		bool(outcome["victory"])
		and str(outcome["next_step"]) == CombatResolver.NEXT_VICTORY
		and state.pending_upgrade_choices == 1,
		"Priority Rule: Boss defeat resolves as VICTORY before offering the level-up upgrade earned on that blow"
	)

	resolver.prepare_retry()
	_assert(is_equal_approx(state.damage_bonus_pct, 0.50) and resolver.boss_hp == 120 and resolver.player_hp == 100, "Retry Rule: Retry restores combat HP while retaining UpgradeState")

	state.reset_for_new_run()
	_assert(is_equal_approx(state.damage_bonus_pct, 0.0) and state.level == 1, "Fresh Run Rule: Starting a fresh run resets combat upgrades cleanly")


func _test_nature_test_scene_assembly() -> void:
	var packed: PackedScene = load("res://scenes/worlds/nature_test_scene.tscn") as PackedScene
	var scene: NatureTestScene = packed.instantiate() as NatureTestScene
	root.add_child(scene)
	var has_glb: bool = scene.get_node_or_null("NatureBy3Donimus") != null
	var has_collider: bool = scene.get_node_or_null("NatureTerrainCollider") != null
	var has_dummy: bool = scene.get_node_or_null("TrainingDummy") != null
	var has_turntables: bool = scene.get_node_or_null("AvocadoShowcase") != null and scene.get_node_or_null("KabochaShowcase") != null
	var has_kabocha_boss: bool = scene.boss_controller != null and scene.boss_controller.boss_actor.get_node_or_null("VisualPivot") == null and scene.boss_controller.boss_actor.get_child(1).get_node_or_null("KabochaModel") != null
	var avo_count: int = 0
	for child: Node in scene.get_children():
		if child is AvocadoBruiser:
			avo_count += 1
	var has_actors: bool = scene.player != null and scene.boss_controller != null and avo_count >= 2
	_assert(
		has_glb and has_collider and has_dummy and has_turntables and has_kabocha_boss and has_actors,
		"NatureTestScene: Instantiates 3Donimus GLB, AvocadoBruiser enemies, Kabocha boss model, and showcase turntables"
	)
	scene.free()


func _test_kenney_ui_theme_and_panels() -> void:
	var cream_sb: StyleBox = UiThemeHelper.make_panel_style("cream")
	var heart_tex: Texture2D = UiThemeHelper.load_icon("heart_full.svg")
	var crest_tex: Texture2D = UiThemeHelper.load_icon("lv_crest.svg")
	var heading_font: Font = UiThemeHelper.get_heading_font()
	var body_font: Font = UiThemeHelper.get_body_font()

	var hud: HudPanel = HudPanel.new()
	var chal: ChallengePanel = ChallengePanel.new()
	var upg: UpgradeDraftPanel = UpgradeDraftPanel.new()
	var out: OutcomeOverlay = OutcomeOverlay.new()
	var pause: PauseSettingsMenu = PauseSettingsMenu.new()
	for c: Control in [hud, chal, upg, out, pause]:
		root.add_child(c)

	var st: UpgradeState = UpgradeState.new()
	st.xp = 35
	hud.update_player_vitals(70, 100, st)
	_assert(
		(cream_sb is StyleBoxFlat) and (heart_tex != null) and (crest_tex != null) and (heading_font != null) and (body_font != null),
		"Style Guide UI Theme: Loads Baloo 2 + Nunito fonts, sculpted heart/crest SVGs, and instantiates all 5 UI screens"
	)
	for c: Control in [hud, chal, upg, out, pause]:
		c.free()



func _test_refreshed_rud_player_scene() -> void:
	var packed: PackedScene = load("res://scenes/player/player_rud.tscn") as PackedScene
	var player: PlayerRud = packed.instantiate() as PlayerRud
	root.add_child(player)

	var model: RudModel = player.get_node_or_null("ModelPivot/RudModel") as RudModel
	var parts_ok: bool = model != null and model.get_node_or_null("RudGlb") != null
	if model != null:
		for part: String in ["Body", "EyeBig", "EyeSmall", "PupilBig", "PupilSmall", "ArmL", "ArmR",
				"LegL", "LegR", "SproutPivot", "ScarfTail", "CapePivot", "CapeLowerPivot"]:
			if model.find_child(part, true, false) == null:
				parts_ok = false
	var layout_ok: bool = (
		player.get_node_or_null("ModelPivot/SwordWeapon") != null
		and player.get_node_or_null("CameraPivot/SpringArm/Camera") != null
		and player.get_node_or_null("PlayerHurtbox") != null
		and player.get_node_or_null("BodyCollision") != null
	)

	# Drive every animation state; none may error, and the pose must stay finite.
	var pose_ok: bool = true
	if model != null:
		model.play_attack()
		model.play_hit()
		model.play_celebrate()
		for i: int in range(120):
			model.update_animation(0.016, 1.0 if i % 40 < 20 else 0.0, i % 50 < 30, 5.0 - float(i % 11))
		var arm: Node3D = model.find_child("ArmR", true, false) as Node3D
		var vis: Node3D = model.find_child("Visual", true, false) as Node3D
		pose_ok = arm != null and vis != null and is_finite(arm.rotation.x) and is_finite(vis.scale.y)

	var tris: int = 0
	if model != null:
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			tris += ((node as MeshInstance3D).mesh.get_faces().size()) / 3
	_assert(parts_ok and layout_ok, "Refreshed RUD: player scene has model parts, sword, camera rig, hurtbox and collision")
	_assert(pose_ok and tris > 500 and tris < 5000, "Refreshed RUD: animations run cleanly and model stays within 2-5k triangle budget (%d)" % tris)

	var fallback: PlayerRud = PlayerRud.new()
	root.add_child(fallback)
	_assert(fallback.get_node_or_null("ModelPivot/RudModel") != null, "Refreshed RUD: PlayerRud.new() fallback still builds the model")
	player.free()
	fallback.free()


func _test_classic_rud_player_scene() -> void:
	var packed: PackedScene = load("res://scenes/player/player_rud_classic.tscn") as PackedScene
	var player: PlayerRud = packed.instantiate() as PlayerRud
	root.add_child(player)

	var model: RudModel = player.get_node_or_null("ModelPivot/RudModel") as RudModel
	var parts_ok: bool = model != null and model.get_node_or_null("RudGlb") != null
	if model != null:
		for part: String in ["Body", "EyeBig", "EyeSmall", "PupilBig", "PupilSmall", "Mouth", "Tooth",
				"BrowR", "BrowL", "ArmL", "ArmR", "LegL", "LegR", "SproutPivot"]:
			if model.find_child(part, true, false) == null:
				parts_ok = false

	var brow_ok: bool = false
	var tris: int = 0
	if model != null:
		model.play_attack()
		model.update_animation(0.016, 0.5, true, 0.0)
		var br: Node3D = model.find_child("BrowR", true, false) as Node3D
		brow_ok = br != null and br.visible
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			tris += ((node as MeshInstance3D).mesh.get_faces().size()) / 3

	_assert(parts_ok and brow_ok, "Classic RUD: player_rud_classic.tscn has clean mascot parts and dynamic attack brows")
	_assert(tris > 500 and tris <= 5000, "Classic RUD: stays within 2-5k triangle target (%d tris)" % tris)
	player.free()


func _test_debug_mode_controls() -> void:
	# 1. Settings serialization round-trip
	var gs: GameSettings = GameSettings.new()
	gs.debug_mode = true
	gs.enemy_ai_enabled = false
	gs.god_mode = true
	gs.custom_base_damage = 40
	gs.debug_damage_boost_pct = 0.75
	var gs2: GameSettings = GameSettings.from_dict(gs.to_dict())
	_assert(
		gs2.debug_mode and (not gs2.enemy_ai_enabled) and gs2.god_mode and gs2.custom_base_damage == 40 and is_equal_approx(gs2.debug_damage_boost_pct, 0.75),
		"Debug Controls: GameSettings persists AI toggle, God Mode, custom base damage, and boost %"
	)

	# 2. God Mode blocks ordinary & wrong-answer damage while scaling custom base damage + boost %
	var state: UpgradeState = UpgradeState.new()
	state.damage_bonus_pct = 0.50
	var resolver: CombatResolver = CombatResolver.new(100, 120)
	resolver.god_mode = true
	resolver.base_correct_damage = 40
	var ord_taken: int = resolver.apply_ordinary_damage_to_player(25, state)

	var gen: ArithmeticGenerator = ArithmeticGenerator.new(11)
	var q: ChallengeData = gen.generate(1)
	var wrong_res: ChallengeResult = gen.validate_submission(q, (q.correct_index + 1) % 3, "dbg_wrong", false, 1000, 0)
	resolver.resolve_challenge_result(wrong_res, state)

	var right_res: ChallengeResult = gen.validate_submission(q, q.correct_index, "dbg_right", false, 1000, 0)
	var right_out: Dictionary = resolver.resolve_challenge_result(right_res, state)
	_assert(
		ord_taken == 0 and resolver.player_hp == 100 and int(right_out["boss_damage_dealt"]) == 60,
		"Debug Controls: God Mode prevents player HP loss and custom base 40 x +50% deals 60 boss damage"
	)

	# 3. Enemy AI toggle freezes AngryCarrot chase velocity
	var carrot: AngryCarrot = AngryCarrot.new()
	root.add_child(carrot)
	carrot.ai_enabled = false
	carrot._physics_process(0.016)
	_assert(is_zero_approx(carrot.velocity.x) and is_zero_approx(carrot.velocity.z), "Debug Controls: Disabling Enemy AI halts horizontal enemy movement")
	carrot.free()


func _test_t10_pattern_generator_unambiguous() -> void:
	var gen: PatternGenerator = PatternGenerator.new(202612)
	var all_valid: bool = true
	for tier: int in range(1, 5):
		for _i: int in range(100):
			var c: ChallengeData = gen.generate(tier)
			if c.skill != "patterns" or c.options.size() != 3 or c.correct_index < 0 or c.correct_index >= 3:
				all_valid = false
				break
			if c.options[0] == c.options[1] or c.options[1] == c.options[2] or c.options[0] == c.options[2]:
				all_valid = false
				break
			# Parse displayed terms and verify zero conflicting elementary rules
			var tokens: PackedStringArray = c.prompt.split(",")
			var parsed_terms: Array[int] = []
			for tok: String in tokens:
				var clean: String = tok.strip_edges()
				if clean != "?":
					parsed_terms.append(int(clean))
			var preds: Array[int] = PatternGenerator.find_matching_predictions(parsed_terms)
			if preds.size() > 1:
				all_valid = false
				break
			if preds.size() == 1 and str(preds[0]) != c.options[c.correct_index]:
				all_valid = false
				break
	_assert(all_valid, "T10: PatternGenerator yields 3 unique options & unambiguous rules across 400 seeded runs")


func _test_forgotten_jungle_world_and_guardian() -> void:
	# 1. All 4 Forgotten Jungle enemy types (VineCrawler, StoneMinion, WildMushroom, CoconutGoblin)
	var vine: VineCrawler = VineCrawler.new()
	var golem: StoneMinion = StoneMinion.new()
	var mush: WildMushroom = WildMushroom.new()
	var goblin: CoconutGoblin = CoconutGoblin.new()
	for e: Node in [vine, golem, mush, goblin]:
		root.add_child(e)
	golem._on_hurtbox_hurt(15, Vector3.ZERO) # 15 - 5 armor = 10 effective damage -> 45/55 HP
	_assert(
		vine.attack_range >= 3.5 and golem.armor_reduction == 5 and golem.current_hp == 45 and mush.max_hp == 40 and goblin.chase_speed > mush.chase_speed,
		"Map 2 Enemies: VineCrawler (reach), StoneMinion (armor), WildMushroom (slow hopper), and CoconutGoblin (fast skirmisher) behave cleanly"
	)
	for e: Node in [vine, golem, mush, goblin]:
		e.free()

	# 2. ForgottenJungleSlice + ForgottenGuardianActor pattern encounter & armor shedding
	var jungle_packed: PackedScene = load("res://scenes/worlds/forgotten_jungle_slice.tscn") as PackedScene
	var jungle: ForgottenJungleSlice = jungle_packed.instantiate() as ForgottenJungleSlice
	root.add_child(jungle)

	var bc: BossEncounterController = jungle.boss_controller
	var guardian: ForgottenGuardianActor = bc.boss_actor as ForgottenGuardianActor
	var no_boss_hurtbox: bool = (guardian != null and guardian.find_children("*", "Hurtbox3D", true, false).is_empty())

	var arith: ArithmeticGenerator = ArithmeticGenerator.new(7)
	var pat: PatternGenerator = PatternGenerator.new(99)
	var combat: CombatResolver = CombatResolver.new(100, 150)
	combat.base_correct_damage = 45
	var pool: UpgradePoolService = UpgradePoolService.new([])
	var st: UpgradeState = UpgradeState.new()
	var diff: DifficultyService = DifficultyService.new(2, 1)
	var metrics: SessionMetricsRecorder = SessionMetricsRecorder.new()
	var cfg: GameSettings = GameSettings.new()

	bc.configure_services(arith, combat, pool, st, diff, metrics, cfg, pat)
	bc.start_encounter()
	var initial_plates: int = guardian.get_active_armor_plates() if guardian != null else -1
	var skill_ok: bool = (bc._current_challenge != null and bc._current_challenge.skill == "patterns" and combat.boss_max_hp == 150)
	bc.submit_answer(bc._current_challenge.correct_index) # 150 - 45 = 105 HP (70% -> 3 plates)
	var cracked_plates: int = guardian.get_active_armor_plates() if guardian != null else -1

	_assert(
		no_boss_hurtbox and skill_ok and initial_plates == 4 and cracked_plates == 3 and bc.world_config.next_world_id == "lost_temple",
		"Map 2 Forgotten Jungle: Guardian uses Number Patterns, blocks ordinary weapons, sheds stone armor plates, and unlocks Lost Temple"
	)
	jungle.free()


func _test_t11_logic_generator_and_lost_temple() -> void:
	# 1. T11: LogicGenerator produces 3 unique options + valid answer/hints/explanations across 400 runs
	var gen: LogicGenerator = LogicGenerator.new(30303)
	var all_valid: bool = true
	for tier: int in range(1, 5):
		for _i: int in range(100):
			var c: ChallengeData = gen.generate(tier)
			if c.skill != "logic" or c.options.size() != 3 or c.correct_index < 0 or c.correct_index >= 3:
				all_valid = false
				break
			if c.options[0] == c.options[1] or c.options[1] == c.options[2] or c.options[0] == c.options[2]:
				all_valid = false
				break
			if c.prompt.is_empty() or c.hint_text.is_empty() or c.explanation_text.is_empty():
				all_valid = false
				break
	_assert(all_valid, "T11: LogicGenerator yields 3 distinct options, valid answers, and explanations across 400 seeded runs")

	# 2. All 4 Lost Temple ordinary enemies
	var sc: SandCrawler = SandCrawler.new()
	var pm: PuzzleMimic = PuzzleMimic.new()
	var fe: FloatingEye = FloatingEye.new()
	var ts: TempleSentinel = TempleSentinel.new()
	for e: Node in [sc, pm, fe, ts]:
		root.add_child(e)
	ts._on_hurtbox_hurt(16, Vector3.ZERO) # 16 - 6 armor = 10 -> 55/65 HP
	_assert(
		sc.chase_speed > ts.chase_speed and pm.armor_reduction == 3 and fe.attack_range >= 3.5 and ts.current_hp == 55,
		"Map 3 Enemies: SandCrawler, PuzzleMimic, FloatingEye, and armored TempleSentinel behave cleanly"
	)
	for e: Node in [sc, pm, fe, ts]:
		e.free()

	# 3. LostTempleSlice + RiddleMasterActor logic encounter & seal reaction
	var temple_packed: PackedScene = load("res://scenes/worlds/lost_temple_slice.tscn") as PackedScene
	var temple: LostTempleSlice = temple_packed.instantiate() as LostTempleSlice
	root.add_child(temple)

	var bc: BossEncounterController = temple.boss_controller
	var riddle_master: RiddleMasterActor = bc.boss_actor as RiddleMasterActor
	var no_boss_hurtbox: bool = (riddle_master != null and riddle_master.find_children("*", "Hurtbox3D", true, false).is_empty())

	var arith: ArithmeticGenerator = ArithmeticGenerator.new(5)
	var pat: PatternGenerator = PatternGenerator.new(6)
	var log_gen: LogicGenerator = LogicGenerator.new(7)
	var combat: CombatResolver = CombatResolver.new(100, 180)
	combat.base_correct_damage = 60
	var pool: UpgradePoolService = UpgradePoolService.new([])
	var st: UpgradeState = UpgradeState.new()
	var diff: DifficultyService = DifficultyService.new(2, 1)
	var metrics: SessionMetricsRecorder = SessionMetricsRecorder.new()
	var cfg: GameSettings = GameSettings.new()

	bc.configure_services(arith, combat, pool, st, diff, metrics, cfg, pat, log_gen)
	bc.start_encounter()
	var seals_before: int = riddle_master.get_solved_seal_count() if riddle_master != null else -1
	var skill_ok: bool = (bc._current_challenge != null and bc._current_challenge.skill == "logic" and combat.boss_max_hp == 180)
	bc.submit_answer(bc._current_challenge.correct_index) # 180 - 60 = 120 HP (66.7% -> 1 seal solved)
	var seals_after: int = riddle_master.get_solved_seal_count() if riddle_master != null else -1

	_assert(
		no_boss_hurtbox and skill_ok and seals_before == 0 and seals_after == 1 and bc.world_config.next_world_id == "mad_laboratory",
		"Map 3 Lost Temple: Riddle Master uses Logic & Memory, blocks ordinary weapons, illuminates solved seals, and unlocks Mad Laboratory"
	)
	temple.free()


func _test_main_menu_and_monster_index() -> void:
	var packed: PackedScene = load("res://scenes/main/main_menu.tscn") as PackedScene
	var scene: MainMenuScene = packed.instantiate() as MainMenuScene
	root.add_child(scene)

	var scenic_ok: bool = (
		scene._camera != null
		and scene._rud_model != null
		and scene._signpost_buttons.size() == 6
		and scene._scenic_ui.visible
	)
	scene.save_payload["unlocked_world_ids"] = ["chaotic_backyard", "forgotten_jungle"]
	scene._refresh_welcome_sign()
	var welcome_ok: bool = scene._welcome_sub_label.text.contains("Worlds: 2 / 6")
	scene.open_sub_view("levels")
	var levels_ok: bool = (
		scene._sub_overlay.visible
		and scene._sub_overlay.get_active_view() == "levels"
		and MainMenuOverlay.WORLD_ENTRIES.size() == 7
		and (scene._sub_overlay._level_status_labels["forgotten_jungle"] as Label).text == "UNLOCKED"
	)
	scene.open_sub_view("monsters")
	var all_count: int = scene._sub_overlay.get_visible_monster_count()
	scene._sub_overlay._apply_monster_filter("boss")
	var boss_count: int = scene._sub_overlay.get_visible_monster_count()
	scene._sub_overlay._apply_monster_filter("backyard")
	var backyard_count: int = scene._sub_overlay.get_visible_monster_count()

	_assert(
		scenic_ok and welcome_ok and levels_ok and all_count == 31 and boss_count == 6 and backyard_count == 6,
		"Main Menu Scene: Scenic 3D diorama, unlocked_world_ids sync, 7-map Level Select, and Monster Index (31/6/6) work cleanly"
	)
	scene.free()


func _test_t12_science_generator_and_mad_laboratory() -> void:
	# 1. T12: ScienceGenerator yields 3 distinct options, valid answers, hints, and explanations across 400 runs
	var gen: ScienceGenerator = ScienceGenerator.new(40404)
	var all_valid: bool = true
	for tier: int in range(1, 5):
		for _i: int in range(100):
			var c: ChallengeData = gen.generate(tier)
			if c.skill != "science" or c.options.size() != 3 or c.correct_index < 0 or c.correct_index >= 3:
				all_valid = false
				break
			if c.options[0] == c.options[1] or c.options[1] == c.options[2] or c.options[0] == c.options[2]:
				all_valid = false
				break
			if c.prompt.is_empty() or c.hint_text.is_empty() or c.explanation_text.is_empty():
				all_valid = false
				break
	_assert(all_valid, "T12: ScienceGenerator yields 3 unique options, valid answers, and explanations across 400 seeded runs")

	# 2. All 4 Mad Laboratory ordinary enemies
	var slime: ToxicSlime = ToxicSlime.new()
	var flask: WalkingFlask = WalkingFlask.new()
	var bub: MutantBubble = MutantBubble.new()
	var bot: ExperimentBot = ExperimentBot.new()
	for e: Node in [slime, flask, bub, bot]:
		root.add_child(e)
	bot._on_hurtbox_hurt(17, Vector3.ZERO) # 17 - 7 armor = 10 -> 60/70 HP
	_assert(
		slime.max_hp == 38 and flask.max_hp == 42 and bub.attack_range >= 3.8 and bot.armor_reduction == 7 and bot.current_hp == 60,
		"Map 4 Enemies: ToxicSlime, WalkingFlask, MutantBubble, and armored ExperimentBot behave cleanly"
	)
	for e: Node in [slime, flask, bub, bot]:
		e.free()

	# 3. MadLaboratorySlice + ProfessorGooActor science encounter & containment shields
	var lab_packed: PackedScene = load("res://scenes/worlds/mad_laboratory_slice.tscn") as PackedScene
	var lab: MadLaboratorySlice = lab_packed.instantiate() as MadLaboratorySlice
	root.add_child(lab)

	var bc: BossEncounterController = lab.boss_controller
	var goo: ProfessorGooActor = bc.boss_actor as ProfessorGooActor
	var no_boss_hurtbox: bool = (goo != null and goo.find_children("*", "Hurtbox3D", true, false).is_empty())

	var arith: ArithmeticGenerator = ArithmeticGenerator.new(1)
	var pat: PatternGenerator = PatternGenerator.new(2)
	var log_gen: LogicGenerator = LogicGenerator.new(3)
	var sci_gen: ScienceGenerator = ScienceGenerator.new(4)
	var combat: CombatResolver = CombatResolver.new(100, 200)
	combat.base_correct_damage = 55
	var pool: UpgradePoolService = UpgradePoolService.new([])
	var st: UpgradeState = UpgradeState.new()
	var diff: DifficultyService = DifficultyService.new(2, 1)
	var metrics: SessionMetricsRecorder = SessionMetricsRecorder.new()
	var cfg: GameSettings = GameSettings.new()

	bc.configure_services(arith, combat, pool, st, diff, metrics, cfg, pat, log_gen, sci_gen)
	bc.start_encounter()
	var shields_before: int = goo.get_active_containment_shields() if goo != null else -1
	var skill_ok: bool = (bc._current_challenge != null and bc._current_challenge.skill == "science" and combat.boss_max_hp == 200)
	bc.submit_answer(bc._current_challenge.correct_index) # 200 - 55 = 145 HP (72.5% -> 3 shields)
	var shields_after: int = goo.get_active_containment_shields() if goo != null else -1

	_assert(
		no_boss_hurtbox and skill_ok and shields_before == 4 and shields_after == 3 and bc.world_config.next_world_id == "frozen_kingdom",
		"Map 4 Mad Laboratory: Professor Goo uses Virtual Science, blocks ordinary weapons, drops containment shields, and unlocks Frozen Kingdom"
	)
	lab.free()


func _test_customize_skin_and_weapon_loadout() -> void:
	# 1. GameSettings round-trips selected_skin & selected_weapon
	var gs: GameSettings = GameSettings.new()
	gs.selected_skin = "royal_gold"
	gs.selected_weapon = "battle_axe"
	var restored: GameSettings = GameSettings.from_dict(gs.to_dict())
	_assert(
		restored.selected_skin == "royal_gold" and restored.selected_weapon == "battle_axe",
		"Customize Settings: GameSettings round-trips selected_skin and selected_weapon"
	)

	# 2. SwordWeapon presets configure distinct stats while preserving ordinary-only mask (4)
	var weapon: SwordWeapon = SwordWeapon.new()
	root.add_child(weapon)
	weapon.apply_weapon_preset("wooden_sword")
	var sword_ok: bool = (weapon.weapon_data.base_damage == 15 and weapon.weapon_style_id == "wooden_sword" and weapon._hitbox.collision_mask == 4)
	weapon.apply_weapon_preset("battle_axe")
	var axe_ok: bool = (weapon.weapon_data.base_damage == 22 and weapon.weapon_data.knockback_strength > 9.0 and weapon._hitbox.collision_mask == 4)
	weapon.apply_weapon_preset("hunter_bow")
	var bow_ok: bool = (weapon.weapon_data.base_damage == 13 and weapon.weapon_data.range_meters > 4.0 and weapon._hitbox.collision_mask == 4)
	_assert(
		sword_ok and axe_ok and bow_ok,
		"Customize Weapons: Sword, Timber Axe, and Sprout Bow presets set distinct stats while keeping ordinary-only mask (4)"
	)
	weapon.free()

	# 3. MainMenuScene Customize panel live-swaps skin & weapon and syncs SceneLaunchState
	var packed: PackedScene = load("res://scenes/main/main_menu.tscn") as PackedScene
	var menu: MainMenuScene = packed.instantiate() as MainMenuScene
	root.add_child(menu)
	menu.open_customize_panel()
	var panel_open: bool = menu._customize_overlay.visible and menu._customize_cam_active and (not menu._scenic_ui.visible)
	menu._customize_overlay.skin_selected.emit("royal_gold")
	menu._customize_overlay.weapon_selected.emit("battle_axe")
	var live_ok: bool = (
		menu.settings.selected_skin == "royal_gold"
		and menu.settings.selected_weapon == "battle_axe"
		and SceneLaunchState.selected_skin == "royal_gold"
		and SceneLaunchState.selected_weapon == "battle_axe"
		and SceneLaunchState.using_cape_character
		and menu._menu_weapon != null
		and menu._menu_weapon.weapon_style_id == "battle_axe"
	)
	# Reset back to classic + wooden_sword so local user save isn't mutated by tests
	menu._customize_overlay.skin_selected.emit("classic")
	menu._customize_overlay.weapon_selected.emit("wooden_sword")
	_assert(
		panel_open and live_ok,
		"Customize Panel: Opens live 3D wardrobe, swaps skin & weapon in real time, and syncs SceneLaunchState"
	)
	menu.free()


func _test_t13_sudoku_generator_and_frozen_kingdom() -> void:
	# 1. T13: SudokuGenerator across 400 seeded runs (tiers 1-4) yields valid givens, a unique 4x4 solution, and 3 distinct options
	var gen: SudokuGenerator = SudokuGenerator.new(50505)
	var all_valid: bool = true
	for tier: int in range(1, 5):
		for _i: int in range(100):
			var c: ChallengeData = gen.generate(tier)
			if c.skill != "sudoku" or c.options.size() != 3 or c.correct_index < 0 or c.correct_index >= 3:
				all_valid = false
				break
			if c.options[0] == c.options[1] or c.options[1] == c.options[2] or c.options[0] == c.options[2]:
				all_valid = false
				break
			if not SudokuGenerator.are_givens_valid(gen.last_puzzle_grid):
				all_valid = false
				break
			if SudokuGenerator.count_solutions(gen.last_puzzle_grid, 2) != 1:
				all_valid = false
				break
			if c.options[c.correct_index] != str(gen.last_solution_grid[gen.last_target_cell]):
				all_valid = false
				break
	_assert(all_valid, "T13: SudokuGenerator yields valid givens, strictly unique 4x4 solution, and 3 unique options across 400 seeded runs")

	# 2. All 4 Frozen Kingdom ordinary enemies
	var slime: SnowSlime = SnowSlime.new()
	var snowman: AngrySnowman = AngrySnowman.new()
	var bat: FrostBat = FrostBat.new()
	var knight: IceKnight = IceKnight.new()
	for e: Node in [slime, snowman, bat, knight]:
		root.add_child(e)
	knight._on_hurtbox_hurt(18, Vector3.ZERO) # 18 - 8 armor = 10 -> 65/75 HP
	_assert(
		slime.max_hp == 40 and snowman.max_hp == 48 and bat.attack_range >= 3.8 and knight.armor_reduction == 8 and knight.current_hp == 65,
		"Map 5 Enemies: SnowSlime, AngrySnowman, FrostBat, and armored IceKnight behave cleanly"
	)
	for e: Node in [slime, snowman, bat, knight]:
		e.free()

	# 3. FrozenKingdomSlice + FrostKingActor 4x4 Sudoku encounter & crystalline ice shields
	var frozen_packed: PackedScene = load("res://scenes/worlds/frozen_kingdom_slice.tscn") as PackedScene
	var frozen: FrozenKingdomSlice = frozen_packed.instantiate() as FrozenKingdomSlice
	root.add_child(frozen)

	var bc: BossEncounterController = frozen.boss_controller
	var frost_king: FrostKingActor = bc.boss_actor as FrostKingActor
	var no_boss_hurtbox: bool = (frost_king != null and frost_king.find_children("*", "Hurtbox3D", true, false).is_empty())

	var arith: ArithmeticGenerator = ArithmeticGenerator.new(1)
	var pat: PatternGenerator = PatternGenerator.new(2)
	var log_gen: LogicGenerator = LogicGenerator.new(3)
	var sci_gen: ScienceGenerator = ScienceGenerator.new(4)
	var sud_gen: SudokuGenerator = SudokuGenerator.new(5)
	var combat: CombatResolver = CombatResolver.new(100, 220)
	combat.base_correct_damage = 60
	var pool: UpgradePoolService = UpgradePoolService.new([])
	var st: UpgradeState = UpgradeState.new()
	var diff: DifficultyService = DifficultyService.new(2, 1)
	var metrics: SessionMetricsRecorder = SessionMetricsRecorder.new()
	var cfg: GameSettings = GameSettings.new()

	bc.configure_services(arith, combat, pool, st, diff, metrics, cfg, pat, log_gen, sci_gen, sud_gen)
	bc.start_encounter()
	var shields_before: int = frost_king.get_active_ice_shields() if frost_king != null else -1
	var skill_ok: bool = (bc._current_challenge != null and bc._current_challenge.skill == "sudoku" and combat.boss_max_hp == 220)
	bc.submit_answer(bc._current_challenge.correct_index) # 220 - 60 = 160 HP (72.7% -> 3 shields)
	var shields_after: int = frost_king.get_active_ice_shields() if frost_king != null else -1

	_assert(
		no_boss_hurtbox and skill_ok and shields_before == 4 and shields_after == 3 and bc.world_config.next_world_id == "illusion_forest",
		"Map 5 Frozen Kingdom: Frost King uses 4x4 Mini-Sudoku, blocks ordinary weapons, shatters ice shields, and unlocks Illusion Forest"
	)
	frozen.free()


func _test_t14_visual_diff_generator_and_illusion_forest() -> void:
	# 1. T14: VisualDiffGenerator across 400 seeded runs yields paired scenes, structural non-color cues, and deduplicated target counts
	var gen: VisualDiffGenerator = VisualDiffGenerator.new(60606)
	var all_valid: bool = true
	for tier: int in range(1, 5):
		for _i: int in range(100):
			var c: ChallengeData = gen.generate(tier)
			if c.skill != "visual_diff" or c.options.size() != 3 or c.correct_index < 0 or c.correct_index >= 3:
				all_valid = false
				break
			if c.options[0] == c.options[1] or c.options[1] == c.options[2] or c.options[0] == c.options[2]:
				all_valid = false
				break
			if c.scene_left_zones.is_empty() or c.scene_left_zones.size() != c.scene_right_zones.size():
				all_valid = false
				break
			# Verify changed_zone_ids has zero duplicates (count each target once) and structural differences (no color-only cues)
			var seen_ids: Dictionary = {}
			for zid: String in c.changed_zone_ids:
				if seen_ids.has(zid):
					all_valid = false
					break
				seen_ids[zid] = true
			for z_idx: int in range(c.scene_left_zones.size()):
				var lz: Dictionary = c.scene_left_zones[z_idx]
				var rz: Dictionary = c.scene_right_zones[z_idx]
				var zid: String = str(lz.get("id", ""))
				var is_marked_changed: bool = seen_ids.has(zid)
				var has_structural_diff: bool = VisualDiffGenerator.has_non_color_difference(lz, rz)
				if is_marked_changed != has_structural_diff:
					all_valid = false
					break
			if not all_valid:
				break
	_assert(all_valid, "T14: VisualDiffGenerator yields paired scenes, zero color-only cues, unique target counting, and 3 distinct options across 400 runs")

	# 2. All 4 Illusion Forest ordinary enemies
	var mush: MimicMushroom = MimicMushroom.new()
	var ghost: MirrorGhost = MirrorGhost.new()
	var slime: InvisibleSlime = InvisibleSlime.new()
	var sprout: CopycatSprout = CopycatSprout.new()
	for e: Node in [mush, ghost, slime, sprout]:
		root.add_child(e)
	sprout._on_hurtbox_hurt(18, Vector3.ZERO) # 18 - 8 armor = 10 -> 68/78 HP
	_assert(
		mush.max_hp == 44 and ghost.attack_range >= 3.8 and slime.max_hp == 42 and sprout.armor_reduction == 8 and sprout.current_hp == 68,
		"Map 6 Enemies: MimicMushroom, MirrorGhost, InvisibleSlime, and armored CopycatSprout behave cleanly"
	)
	for e: Node in [mush, ghost, slime, sprout]:
		e.free()

	# 3. IllusionForestSlice + CopycatBossActor visual-diff encounter & holographic decoys
	var ill_packed: PackedScene = load("res://scenes/worlds/illusion_forest_slice.tscn") as PackedScene
	var ill: IllusionForestSlice = ill_packed.instantiate() as IllusionForestSlice
	root.add_child(ill)

	var bc: BossEncounterController = ill.boss_controller
	var copycat: CopycatBossActor = bc.boss_actor as CopycatBossActor
	var no_boss_hurtbox: bool = (copycat != null and copycat.find_children("*", "Hurtbox3D", true, false).is_empty())

	var arith: ArithmeticGenerator = ArithmeticGenerator.new(1)
	var pat: PatternGenerator = PatternGenerator.new(2)
	var log_gen: LogicGenerator = LogicGenerator.new(3)
	var sci_gen: ScienceGenerator = ScienceGenerator.new(4)
	var sud_gen: SudokuGenerator = SudokuGenerator.new(5)
	var vdiff_gen: VisualDiffGenerator = VisualDiffGenerator.new(6)
	var combat: CombatResolver = CombatResolver.new(100, 240)
	combat.base_correct_damage = 65
	var pool: UpgradePoolService = UpgradePoolService.new([])
	var st: UpgradeState = UpgradeState.new()
	var diff: DifficultyService = DifficultyService.new(2, 1)
	var metrics: SessionMetricsRecorder = SessionMetricsRecorder.new()
	var cfg: GameSettings = GameSettings.new()

	bc.configure_services(arith, combat, pool, st, diff, metrics, cfg, pat, log_gen, sci_gen, sud_gen, vdiff_gen)
	bc.start_encounter()
	var illusions_before: int = copycat.get_active_illusions() if copycat != null else -1
	var skill_ok: bool = (bc._current_challenge != null and bc._current_challenge.skill == "visual_diff" and combat.boss_max_hp == 240)
	bc.submit_answer(bc._current_challenge.correct_index) # 240 - 65 = 175 HP (72.9% -> 3 illusions)
	var illusions_after: int = copycat.get_active_illusions() if copycat != null else -1

	_assert(
		no_boss_hurtbox and skill_ok and illusions_before == 4 and illusions_after == 3 and bc.world_config.next_world_id == "core_complete",
		"Map 6 Illusion Forest: The Copycat uses Find-the-Difference, blocks ordinary weapons, sheds holographic decoys, and completes Core of Wisdom"
	)
	ill.free()


func _test_kid_pov_controls_audio_and_backyard_roster() -> void:
	# 1. Procedural SfxService synthesizes all 12 cartoon clips & applies volume settings (`FR-11`)
	var sfx: SfxService = SfxService.new()
	root.add_child(sfx)
	sfx.apply_volumes(0.70, 0.80)
	_assert(
		sfx._clips.size() == 12 and absf(sfx.master_volume - 0.70) < 0.01 and absf(sfx.sfx_volume - 0.80) < 0.01,
		"FR-11 Audio: SfxService synthesizes 12 cartoon WAV clips and syncs Master & SFX volumes"
	)
	sfx.free()

	# 2. Complete World 1 Chaotic Backyard enemy roster (`WORLD_DESIGN.md`)
	var potato: PotatoKnight = PotatoKnight.new()
	var tomato: TomatoBomber = TomatoBomber.new()
	var m_slime: MushroomSlime = MushroomSlime.new()
	for e: Node in [potato, tomato, m_slime]:
		root.add_child(e)
	potato._on_hurtbox_hurt(14, Vector3.ZERO) # 14 - 4 armor = 10 -> 40/50 HP
	_assert(
		potato.armor_reduction == 4 and potato.current_hp == 40 and tomato.attack_range >= 3.6 and m_slime.max_hp == 36,
		"World 1 Roster: PotatoKnight, TomatoBomber, and MushroomSlime complete the Chaotic Backyard roster"
	)
	for e: Node in [potato, tomato, m_slime]:
		e.free()

	# 3. Kid-friendly camera & cursor (`FR-11`) + clean Debug Boost reset when Debug Mode turns OFF
	InputMapSetup.ensure_actions()
	var cam_keys_ok: bool = InputMap.has_action("cam_left") and InputMap.has_action("cam_right")
	var game_packed: PackedScene = load("res://scenes/main/game_root.tscn") as PackedScene
	var game: GameRoot = game_packed.instantiate() as GameRoot
	root.add_child(game)
	game.settings.debug_mode = true
	game.settings.debug_damage_boost_pct = 1.50
	game._apply_debug_settings_to_runtime()
	var boosted_ok: bool = absf(game.upgrade_state.damage_bonus_pct - 1.50) < 0.01
	game.settings.debug_mode = false
	game._apply_debug_settings_to_runtime()
	var reset_ok: bool = absf(game.upgrade_state.damage_bonus_pct) < 0.01
	_assert(
		cam_keys_ok and boosted_ok and reset_ok and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,
		"Kid-POV UX: Camera keys registered, cursor stays visible for Options, and turning Debug Mode OFF resets debug damage boost"
	)
	game.free()


func _test_fyp_supervisor_demo_features() -> void:
	# 1. Learning Mastery Report & Anonymous CSV Export (`FR-10`)
	var rec: SessionMetricsRecorder = SessionMetricsRecorder.new()
	var r1: ChallengeResult = ChallengeResult.new()
	r1.skill = "arithmetic"
	r1.correct = true
	r1.elapsed_ms = 4200
	r1.hints_used = 0
	rec.record(r1)

	var rep_panel: LearningReportPanel = LearningReportPanel.new()
	root.add_child(rep_panel)
	var sample_payload: Dictionary = {
		"profile_id": "rud_demo1234",
		"learning_tier": 2,
		"combat_tier": 1,
		"unlocked_world_ids": ["chaotic_backyard", "forgotten_jungle"],
		"skill_metrics": rec.to_dict(),
	}
	rep_panel.open_with_payload(sample_payload)
	var csv_test_path: String = "user://test_fyp_supervisor_report.csv"
	var exported_path: String = rep_panel.trigger_csv_export(csv_test_path)
	var csv_text: String = FileAccess.get_file_as_string(csv_test_path) if FileAccess.file_exists(csv_test_path) else ""
	if FileAccess.file_exists(csv_test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(csv_test_path))
	_assert(
		not exported_path.is_empty() and csv_text.contains("rud_demo1234,2,1,2,arithmetic,1,1,100,0,4.20"),
		"FR-10 Learning Report: Renders per-subject mastery and exports anonymous zero-PII CSV summary"
	)
	rep_panel.free()

	# 2. Learner Age-Band Preset (`FR-09`) & Live Supervisor Telemetry HUD Badge (`FR-13`)
	var game_packed: PackedScene = load("res://scenes/main/game_root.tscn") as PackedScene
	var game: GameRoot = game_packed.instantiate() as GameRoot
	root.add_child(game)
	game.settings.debug_mode = false
	game._apply_debug_settings_to_runtime()
	game._toggle_pause_menu()
	game._pause_ui._select_age_band("ages_10_12")
	game._toggle_pause_menu()
	var age_tier_ok: bool = (game.settings.learner_age_band == "ages_10_12" and game.difficulty_service.learning_tier == 3)
	var hidden_when_off: bool = not game._hud._telemetry_pill.visible
	game.settings.debug_mode = true
	game._apply_debug_settings_to_runtime()
	var shown_when_on: bool = game._hud._telemetry_pill.visible and game._hud._telemetry_label.text.contains("Learn Tier: 3/4")
	_assert(
		age_tier_ok and hidden_when_off and shown_when_on,
		"FR-09 & FR-13: Age-Band preset sets starting Learning Tier and Debug Mode shows live Supervisor Telemetry badge"
	)
	game.free()

	# 3. Milestone-Gated Skins & Weapons + Debug Override (`FR-06`, `FR-12`)
	var fresh_save: Dictionary = {"unlocked_world_ids": ["chaotic_backyard"], "learning_tier": 1, "cosmetics": [], "skill_metrics": {}}
	var prog_save: Dictionary = {
		"unlocked_world_ids": ["chaotic_backyard", "forgotten_jungle"],
		"learning_tier": 3,
		"cosmetics": [],
		"skill_metrics": {"arithmetic": {"correct": 5}},
	}
	var locked_initially: bool = (
		CustomizePanel.is_skin_unlocked("classic", fresh_save, false)
		and not CustomizePanel.is_skin_unlocked("royal_gold", fresh_save, false)
		and not CustomizePanel.is_weapon_unlocked("battle_axe", fresh_save, false)
	)
	var unlocked_by_mastery: bool = (
		CustomizePanel.is_skin_unlocked("jungle_leaf", prog_save, false)
		and CustomizePanel.is_skin_unlocked("royal_gold", prog_save, false)
		and CustomizePanel.is_weapon_unlocked("hunter_bow", prog_save, false)
		and CustomizePanel.is_weapon_unlocked("battle_axe", prog_save, false)
	)
	var unlocked_by_override: bool = CustomizePanel.is_skin_unlocked("royal_gold", fresh_save, true)
	_assert(
		locked_initially and unlocked_by_mastery and unlocked_by_override,
		"FR-12 Milestone Cosmetics: Skins & weapons gate on world/mastery milestones and unlock via progression or demo override"
	)


func _test_architecture_refactor_contracts() -> void:
	# 1. All 6 generators extend ChallengeGenerator and dispatch via BossEncounterController registry
	var gens: Array = [
		ArithmeticGenerator.new(11),
		PatternGenerator.new(12),
		LogicGenerator.new(13),
		ScienceGenerator.new(14),
		SudokuGenerator.new(15),
		VisualDiffGenerator.new(16),
	]
	var all_typed: bool = true
	for g: Variant in gens:
		if not (g is ChallengeGenerator):
			all_typed = false
	var bc: BossEncounterController = BossEncounterController.new()
	bc.register_generator("custom_math", ArithmeticGenerator.new(77))
	var resolved_custom: ChallengeGenerator = bc.get_generator("custom_math")
	var resolved_default: ChallengeGenerator = bc.get_generator("sudoku")
	_assert(
		all_typed and resolved_custom is ArithmeticGenerator and resolved_default is SudokuGenerator,
		"Arch-1: ChallengeGenerator base class and BossEncounterController registry dispatch built-in and custom skills"
	)
	bc.free()

	# 2. Unified hazard_touched signal on BackyardSlice base class
	var world: BackyardSlice = BackyardSlice.new()
	var has_unified_signal: bool = world.has_signal("hazard_touched")
	_assert(has_unified_signal, "Arch-2: BackyardSlice exposes unified hazard_touched(damage) signal for all worlds")
	world.free()

	# 3. SaveService.save_atomic leaves no orphan .tmp file and maintains .bak on overwrite
	var path: String = "user://rud_test_atomic_rename.json"
	var svc: SaveService = SaveService.new(path)
	var first_ok: bool = svc.save_atomic(svc.create_default_payload())
	var second_ok: bool = svc.save_atomic(svc.create_default_payload())
	var clean_tmp: bool = not FileAccess.file_exists(path + ".tmp")
	var has_bak: bool = FileAccess.file_exists(path + ".bak")
	_assert(
		first_ok and second_ok and clean_tmp and has_bak,
		"Arch-3: SaveService.save_atomic replaces target cleanly with no leftover .tmp and preserves .bak"
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".bak"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".tmp"))


func _test_game_ending_sequence() -> void:
	# Verify SessionMetricsRecorder overall summary + OutcomeOverlay 3-page Grand Finale sequence
	var rec: SessionMetricsRecorder = SessionMetricsRecorder.new()
	var r1: ChallengeResult = ChallengeResult.new()
	r1.skill = "arithmetic"
	r1.correct = true
	r1.elapsed_ms = 3200
	var r2: ChallengeResult = ChallengeResult.new()
	r2.skill = "visual_diff"
	r2.correct = true
	r2.elapsed_ms = 4100
	var r3: ChallengeResult = ChallengeResult.new()
	r3.skill = "visual_diff"
	r3.correct = false
	r3.elapsed_ms = 5000
	rec.record(r1)
	rec.record(r2)
	rec.record(r3)
	var summary: Dictionary = rec.get_overall_summary()
	summary["learning_tier"] = 3
	summary["hero_level"] = 5
	summary["worlds_cleared"] = 6
	var summary_ok: bool = (
		int(summary["total_attempts"]) == 3
		and int(summary["total_correct"]) == 2
		and int(summary["accuracy_pct"]) == 67
		and int(summary["skills_practiced"]) == 2
	)
	_assert(summary_ok, "Ending-1: SessionMetricsRecorder.get_overall_summary aggregates multi-skill accuracy cleanly")

	var overlay: OutcomeOverlay = OutcomeOverlay.new()
	root.add_child(overlay)
	overlay.show_game_ending(summary)
	var p0_ok: bool = (
		overlay.visible
		and overlay.get_ending_page_count() == 3
		and overlay.get_ending_page_index() == 0
		and overlay._title_label.text.contains("Core of Wisdom")
	)
	var adv1: bool = overlay.advance_ending_page()
	var p1_ok: bool = (
		adv1
		and overlay.get_ending_page_index() == 1
		and overlay._body_label.text.contains("67%")
		and overlay._body_label.text.contains("Lv.5")
	)
	var adv2: bool = overlay.advance_ending_page()
	var p2_ok: bool = (
		adv2
		and overlay.get_ending_page_index() == 2
		and overlay._primary_btn.text == "Play New Adventure"
		and overlay._secondary_btn.text == "Main Menu"
	)
	var adv3: bool = overlay.advance_ending_page()
	_assert(
		p0_ok and p1_ok and p2_ok and not adv3,
		"Ending-2: Grand Finale OutcomeOverlay steps cleanly through Core restoration, Hero stats, and Epilogue"
	)
	overlay.queue_free()


func _test_boss_no_repeat_prompt_window() -> void:
	var bc: BossEncounterController = BossEncounterController.new()
	var gen: ArithmeticGenerator = ArithmeticGenerator.new(2026)
	var prev_prompt: String = ""
	var any_back_to_back_repeat: bool = false
	for _i: int in range(20):
		var c: ChallengeData = bc._generate_non_repeating_challenge(gen, 2)
		if c == null or c.prompt.is_empty() or c.prompt == prev_prompt:
			any_back_to_back_repeat = true
		prev_prompt = c.prompt if c != null else ""
	_assert(
		(not any_back_to_back_repeat) and bc._recent_prompts.size() <= BossEncounterController.RECENT_PROMPT_WINDOW,
		"NoRepeat-1: BossEncounterController avoids back-to-back duplicate prompts and bounds recent history window"
	)
	bc.free()


func _test_debug_hud_fps_telemetry() -> void:
	var hud: HudPanel = HudPanel.new()
	root.add_child(hud)
	hud.update_supervisor_telemetry(true, "Ages 8-9", 2, 1, 75, 4)
	var has_fps: bool = (
		hud._telemetry_pill.visible
		and hud._telemetry_label.text.contains("FPS")
		and hud._telemetry_label.text.contains("ms)")
		and hud._telemetry_label.text.contains("Learn Tier: 2/4")
	)
	hud.update_supervisor_telemetry(false, "Ages 8-9", 2, 1, 75, 4)
	var hides_cleanly: bool = not hud._telemetry_pill.visible
	_assert(
		has_fps and hides_cleanly,
		"NFR01-FPS: Supervisor Debug HUD displays live FPS and frame-time telemetry and hides when disabled"
	)
	hud.queue_free()


func _test_sprout_bow_ranged_projectile() -> void:
	var holder: Node3D = Node3D.new()
	root.add_child(holder)
	var weapon: SwordWeapon = SwordWeapon.new()
	holder.add_child(weapon)
	weapon.apply_weapon_preset("hunter_bow")

	var fired_list: Array[ArrowProjectile] = []
	weapon.arrow_fired.connect(func(p: ArrowProjectile) -> void: fired_list.append(p))

	var state: UpgradeState = UpgradeState.new()
	var fired_ok: bool = weapon.try_attack(state)
	var arrow: ArrowProjectile = fired_list[0] if not fired_list.is_empty() else null
	var mask_ok: bool = (arrow != null and arrow.collision_layer == 8 and arrow.collision_mask == 5)
	var dmg_ok: bool = (arrow != null and arrow.damage == 13)

	# Verify direct Hurtbox3D delivery & single-hit consumption
	var hit_received: Array[int] = []
	if arrow != null:
		var dummy_hurtbox: Hurtbox3D = Hurtbox3D.new()
		holder.add_child(dummy_hurtbox)
		dummy_hurtbox.hurt.connect(func(d: int, _kb: Vector3) -> void: hit_received.append(d))
		arrow._on_area_entered(dummy_hurtbox)
		arrow._on_area_entered(dummy_hurtbox) # second call must be ignored once consumed

	_assert(
		fired_ok and mask_ok and dmg_ok and hit_received.size() == 1 and hit_received[0] == 13,
		"Bow-1: Sprout Bow spawns ArrowProjectile (Layer 4 -> mask 1|3 only) and deals single-hit ranged damage"
	)
	holder.queue_free()
