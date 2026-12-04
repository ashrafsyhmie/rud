class_name RudModel
extends Node3D

## Drives RUD's in-game animations on top of the Blender-authored `rud_character.glb`
## instanced inside `scenes/player/rud_model.tscn`.
##
## Uses null-safe `find_child` lookups so tweaking, adding, or hiding parts inside
## `art/blender/rud_character.blend` never crashes the game.
##Inside `RudGlb` (exported from Blender -Y Front View -> +Z local forward, rotated 180 deg in scene):
##  - Local +Z is RUD's front, -Z is RUD's back (cape), -X is RUD's right (sword arm), +X is RUD's left.

const ARM_L_REST: Vector3 = Vector3(0.0, 0.0, -0.35)
const ARM_R_REST: Vector3 = Vector3(-0.85, 0.0, 0.35) # Right arm raised forward (+Z local) holding sword
const CAPE_REST_X: float = deg_to_rad(12.0)

const RUN_CLOCK_RATE: float = 11.0
const IDLE_CLOCK_RATE: float = 2.4
const AIR_CLOCK_RATE: float = 14.0
const ATTACK_DURATION: float = 0.34
const HIT_DURATION: float = 0.45
const CELEBRATE_DURATION: float = 1.8
const LAND_DURATION: float = 0.16

@export var reduced_motion: bool = false

var _visual: Node3D
var _upper: Node3D
var _eye_big: Node3D
var _eye_small: Node3D
var _pupil_big: Node3D
var _pupil_small: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _sprout: Node3D
var _scarf_tail: Node3D
var _cape: Node3D
var _cape_lower: Node3D
var _brow_r: Node3D
var _brow_l: Node3D

var _clock: float = 0.0
var _attack_t: float = 0.0
var _hit_t: float = 0.0
var _celebrate_t: float = 0.0
var _land_t: float = 0.0
var _was_on_floor: bool = true
var _pupil_big_rest: Vector3 = Vector3.ZERO
var _pupil_small_rest: Vector3 = Vector3.ZERO
var _brow_r_rest: Vector3 = Vector3.ZERO
var _brow_l_rest: Vector3 = Vector3.ZERO
var _meshes: Array[MeshInstance3D] = []
var _flash_mat: StandardMaterial3D


func _ready() -> void:
	_visual = find_child("Visual", true, false) as Node3D
	_upper = find_child("Upper", true, false) as Node3D
	_eye_big = find_child("EyeBig", true, false) as Node3D
	_eye_small = find_child("EyeSmall", true, false) as Node3D
	_pupil_big = find_child("PupilBig", true, false) as Node3D
	_pupil_small = find_child("PupilSmall", true, false) as Node3D
	_arm_l = find_child("ArmL", true, false) as Node3D
	_arm_r = find_child("ArmR", true, false) as Node3D
	_leg_l = find_child("LegL", true, false) as Node3D
	_leg_r = find_child("LegR", true, false) as Node3D
	_sprout = find_child("SproutPivot", true, false) as Node3D
	_scarf_tail = find_child("ScarfTail", true, false) as Node3D
	_cape = find_child("CapePivot", true, false) as Node3D
	_cape_lower = find_child("CapeLowerPivot", true, false) as Node3D
	_brow_r = find_child("BrowR", true, false) as Node3D
	_brow_l = find_child("BrowL", true, false) as Node3D

	if _pupil_big != null:
		_pupil_big_rest = _pupil_big.position
	if _pupil_small != null:
		_pupil_small_rest = _pupil_small.position
	if _brow_r != null:
		_brow_r_rest = _brow_r.position
		_brow_r.visible = false
	if _brow_l != null:
		_brow_l_rest = _brow_l.position
		_brow_l.visible = false

	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.albedo_color = Color(1.0, 0.3, 0.25, 0.0)

	for node: Node in find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)


func set_builtin_sword_visible(show_sword: bool) -> void:
	for mi: MeshInstance3D in _meshes:
		if not is_instance_valid(mi):
			continue
		var lower: String = mi.name.to_lower()
		if lower.contains("sword") or lower.contains("blade") or lower.contains("guard") or lower.contains("hilt") or lower.contains("pommel"):
			mi.visible = show_sword


func apply_skin_variant(skin_id: String) -> void:
	var body_node: Node = find_child("Body", true, false)
	if not (body_node is MeshInstance3D):
		return
	var body_mi: MeshInstance3D = body_node as MeshInstance3D
	match skin_id:
		"berry":
			var m: StandardMaterial3D = StandardMaterial3D.new()
			m.albedo_color = Color("#FF7A85")
			m.roughness = 0.72
			body_mi.material_override = m
		"jungle_leaf":
			var m: StandardMaterial3D = StandardMaterial3D.new()
			m.albedo_color = Color("#65C96C")
			m.roughness = 0.72
			body_mi.material_override = m
		"royal_gold":
			var m: StandardMaterial3D = StandardMaterial3D.new()
			m.albedo_color = Color("#F7C25A")
			m.roughness = 0.35
			m.metallic = 0.45
			body_mi.material_override = m
		_:
			body_mi.material_override = null


func play_attack() -> void:
	_attack_t = ATTACK_DURATION


func play_hit() -> void:
	_hit_t = HIT_DURATION


func play_celebrate() -> void:
	_celebrate_t = CELEBRATE_DURATION


func is_celebrating() -> bool:
	return _celebrate_t > 0.0


func update_animation(delta: float, move_ratio: float, on_floor: bool, vertical_velocity: float) -> void:
	var calm: float = 0.25 if reduced_motion else 1.0
	move_ratio = clampf(move_ratio, 0.0, 1.0)
	_attack_t = maxf(0.0, _attack_t - delta)
	_hit_t = maxf(0.0, _hit_t - delta)
	_celebrate_t = maxf(0.0, _celebrate_t - delta)
	_land_t = maxf(0.0, _land_t - delta)
	if on_floor and not _was_on_floor:
		_land_t = LAND_DURATION
	_was_on_floor = on_floor

	var celebrating: bool = _celebrate_t > 0.0
	var rising: bool = (not on_floor) and vertical_velocity > 0.5
	var falling: bool = (not on_floor) and vertical_velocity <= 0.5
	var running: bool = on_floor and move_ratio > 0.05 and not celebrating

	var rate: float = IDLE_CLOCK_RATE
	if celebrating:
		rate = 7.0
	elif not on_floor:
		rate = AIR_CLOCK_RATE
	elif running:
		rate = RUN_CLOCK_RATE * (0.6 + 0.4 * move_ratio)
	_clock += delta * rate
	var s: float = sin(_clock)

	var bob: float = 0.0
	var hop: float = 0.0
	var roll: float = 0.0
	var lean: float = 0.0
	var spin: float = 0.0
	var squash: float = 0.0
	var twist: float = 0.0
	var lunge: float = 0.0
	var leg_phase: float = 0.0
	var sprout_x: float = 0.0
	var sprout_z: float = s * 0.07
	var flare: float = 0.0
	var al_phi: float = ARM_L_REST.x
	var al_theta: float = ARM_L_REST.z
	var ar_phi: float = ARM_R_REST.x
	var ar_theta: float = ARM_R_REST.z

	if celebrating:
		var p: float = _celebrate_t / CELEBRATE_DURATION
		hop = absf(s) * 0.24
		squash = absf(s) * 0.10 - 0.03
		al_phi = -2.4 - sin(_clock * 2.0) * 0.3
		ar_phi = -2.4 - sin(_clock * 2.0 + 1.5) * 0.3
		al_theta = -0.9
		ar_theta = 0.9
		leg_phase = s * 0.4
		sprout_z = sin(_clock * 2.5) * 0.35
		roll = sin(_clock * 0.5) * 0.08
		flare = 0.45
		if not reduced_motion:
			spin = clampf((1.0 - p) / 0.6, 0.0, 1.0) * TAU
	elif rising:
		squash = 0.12
		al_phi = -2.2
		ar_phi = -2.0
		al_theta = -0.85
		ar_theta = 0.85
		leg_phase = 0.35 * (1.0 if s >= 0.0 else -1.0)
		sprout_x = -0.25
		flare = 0.70
	elif falling:
		squash = 0.05
		al_phi = -1.4 - s * 0.85
		ar_phi = -1.4 + s * 0.85
		al_theta = -1.0
		ar_theta = 1.0
		leg_phase = s * 0.65
		sprout_x = 0.30
		flare = 0.85
	elif running:
		bob = absf(s) * 0.075 * move_ratio
		roll = s * 0.10 * move_ratio
		lean = 0.16 * move_ratio # +X pitch leans +Z local forward!
		leg_phase = s * 0.85 * move_ratio
		al_phi = s * 0.85 * move_ratio
		ar_phi = ARM_R_REST.x - s * 0.08
		sprout_z = sin(_clock * 2.0 + 1.0) * 0.22 * move_ratio
		flare = 0.20 + 0.48 * move_ratio
	else:
		bob = s * 0.012
		roll = s * 0.045
		al_phi = -s * 0.06
		ar_phi = ARM_R_REST.x - sin(_clock + 1.0) * 0.03

	if _land_t > 0.0:
		squash = -0.18 * (_land_t / LAND_DURATION)

	if _attack_t > 0.0:
		var t: float = 1.0 - _attack_t / ATTACK_DURATION
		ar_phi = _attack_arm_angle(t)
		twist = -sin(t * PI) * 0.35
		lunge = sin(t * PI) * 0.08

	var hit_p: float = _hit_t / HIT_DURATION
	if hit_p > 0.0:
		squash += -0.12 * hit_p
		roll += sin(hit_p * 30.0) * 0.18 * hit_p
		flare += 0.4 * hit_p

	var swing_calm: float = maxf(calm, 0.4)
	if _upper != null:
		_upper.position = Vector3(0.0, bob * calm, lunge)
		_upper.rotation = Vector3(0.0, twist * calm, roll * calm)
	if _visual != null:
		_visual.position = Vector3(0.0, hop * calm, 0.0)
		_visual.rotation = Vector3(lean * calm, spin, 0.0)
		_visual.scale = Vector3(1.0 - squash * 0.5 * calm, 1.0 + squash * calm, 1.0 - squash * 0.5 * calm)
	if _arm_l != null:
		_arm_l.rotation = Vector3(al_phi * swing_calm, 0.0, al_theta)
	if _arm_r != null:
		_arm_r.rotation = Vector3(ar_phi, 0.0, ar_theta)
	if _leg_l != null:
		_leg_l.rotation = Vector3(-leg_phase * swing_calm, 0.0, 0.0)
	if _leg_r != null:
		_leg_r.rotation = Vector3(leg_phase * swing_calm, 0.0, 0.0)
	if _sprout != null:
		_sprout.rotation = Vector3(sprout_x * calm, 0.0, sprout_z * calm)

	var flutter: float = sin(_clock * 2.0 + 1.0) * 0.05 * clampf(flare, 0.0, 1.0) * calm
	if _cape != null:
		_cape.rotation = Vector3(CAPE_REST_X + flare * calm, 0.0, 0.0)
	if _cape_lower != null:
		_cape_lower.rotation = Vector3(0.10 + flare * 0.55 * calm + flutter, 0.0, 0.0)
	if _scarf_tail != null:
		_scarf_tail.rotation = Vector3(flare * 0.65 * calm, 0.0, 0.17 + sin(_clock * 2.0) * 0.08 * flare * calm)

	var eye_scale: float = 1.0 + 0.25 * hit_p
	if _eye_big != null:
		_eye_big.scale = Vector3.ONE * eye_scale
	if _eye_small != null:
		_eye_small.scale = Vector3.ONE * eye_scale
	var wander: Vector3 = Vector3(sin(_clock * 0.7) * 0.011, cos(_clock * 0.9) * 0.008, 0.0) * calm
	if _pupil_big != null:
		_pupil_big.position = _pupil_big_rest + wander
	if _pupil_small != null:
		_pupil_small.position = _pupil_small_rest - wander

	# Dynamic expression brows from `Rud_ Small Brain, Big Adventure.png` Expressions panel:
	# Determined V-brows during sword swings; raised surprised brows when hit!
	if _brow_r != null and _brow_l != null:
		if _attack_t > 0.0:
			_brow_r.visible = true
			_brow_l.visible = true
			_brow_r.position = _brow_r_rest + Vector3(0.0, -0.015, 0.075)
			_brow_l.position = _brow_l_rest + Vector3(0.0, -0.015, 0.075)
			_brow_r.rotation_degrees = Vector3(0.0, 0.0, -22.0)
			_brow_l.rotation_degrees = Vector3(0.0, 0.0, 22.0)
		elif hit_p > 0.0:
			_brow_r.visible = true
			_brow_l.visible = true
			_brow_r.position = _brow_r_rest + Vector3(0.0, 0.025, 0.075)
			_brow_l.position = _brow_l_rest + Vector3(0.0, 0.025, 0.075)
			_brow_r.rotation_degrees = Vector3(0.0, 0.0, 18.0)
			_brow_l.rotation_degrees = Vector3(0.0, 0.0, -18.0)
		else:
			_brow_r.visible = false
			_brow_l.visible = false

	_apply_flash(hit_p, reduced_motion)


func _attack_arm_angle(t: float) -> float:
	if t < 0.15:
		return lerpf(ARM_R_REST.x, 0.55, t / 0.15)
	if t < 0.45:
		return lerpf(0.55, -2.05, (t - 0.15) / 0.30)
	return lerpf(-2.05, ARM_R_REST.x, (t - 0.45) / 0.55)


func _apply_flash(hit_p: float, steady_only: bool) -> void:
	if _flash_mat == null:
		return
	if hit_p <= 0.0:
		if not _meshes.is_empty() and _meshes[0].material_overlay != null:
			for mi: MeshInstance3D in _meshes:
				if is_instance_valid(mi):
					mi.material_overlay = null
		return
	var alpha: float = 0.3 if steady_only else 0.55 * hit_p
	_flash_mat.albedo_color = Color(1.0, 0.3, 0.25, alpha)
	for mi: MeshInstance3D in _meshes:
		if is_instance_valid(mi):
			mi.material_overlay = _flash_mat
