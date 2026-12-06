extends CharacterBody3D
## 2.5D Ninja-Warrior Hero with double jump, wall jump, shadow dash,
## 3-hit melee combo, ranged energy blade, hit-stop, and dynamic ground shadow.

signal health_changed(current: int, max_val: int)
signal energy_changed(current: float, max_val: float)
signal died

@export var move_speed: float = 9.5
@export var acceleration: float = 65.0
@export var gravity: float = 34.0
@export var jump_velocity: float = 13.6
@export var wall_slide_speed: float = 3.2
@export var dash_speed: float = 24.0
@export var dash_duration: float = 0.18
@export var dash_cooldown: float = 0.55
@export var max_hp: int = 100
@export var max_energy: float = 100.0

const ENERGY_BLADE_SCENE := preload("res://scenes/gameplay/EnergyBlade.tscn")

@onready var visual_root: Node3D = $VisualRoot
@onready var sword_pivot: Node3D = $VisualRoot/SwordPivot
@onready var slash_arc: MeshInstance3D = $VisualRoot/SlashArc
@onready var melee_hitbox: Area3D = $VisualRoot/MeleeHitbox
@onready var shadow_ray: RayCast3D = $ShadowRay
@onready var ground_shadow: MeshInstance3D = $GroundShadow
@onready var dash_particles: CPUParticles3D = $DashParticles

var hp: int = 100
var energy: float = 100.0
var facing_dir: int = 1
var touch_move_x: float = 0.0
var camera_rig: Node3D = null

var _jumps_left: int = 2
var _coyote_timer: float = 0.0
var _jump_buffer: float = 0.0
var _is_dashing: bool = false
var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _invuln_timer: float = 0.0

var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _attack_cd_timer: float = 0.0
var _ranged_cd_timer: float = 0.0
var _slash_vis_timer: float = 0.0
var _hit_this_swing: Array[Node3D] = []
var _hitstop_end_msec: int = 0
var _walk_time: float = 0.0


func _ready() -> void:
	hp = max_hp
	energy = max_energy
	slash_arc.visible = false
	melee_hitbox.monitoring = false
	melee_hitbox.body_entered.connect(_on_melee_body_entered)
	_ensure_visual_fallback()
	health_changed.emit(hp, max_hp)
	energy_changed.emit(energy, max_energy)


func _ensure_visual_fallback() -> void:
	var hero := visual_root.get_node_or_null("HeroModel")
	if hero != null and _has_mesh(hero):
		return
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.35
	cap.height = 1.65
	mi.mesh = cap
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.85, 0.95)
	mat.emission_enabled = true
	mat.emission = Color(0.15, 0.72, 0.88)
	mi.material_override = mat
	mi.position = Vector3(0, 0.9, 0)
	visual_root.add_child(mi)


func _has_mesh(node: Node) -> bool:
	if node is MeshInstance3D:
		return true
	for c in node.get_children():
		if _has_mesh(c):
			return true
	return false


func _process(delta: float) -> void:
	# Restore time_scale after hit-stop using real wall-clock msec
	if _hitstop_end_msec > 0 and Time.get_ticks_msec() >= _hitstop_end_msec:
		_hitstop_end_msec = 0
		Engine.time_scale = 1.0

	if _slash_vis_timer > 0.0:
		_slash_vis_timer -= delta
		if _slash_vis_timer <= 0.0:
			slash_arc.visible = false
			melee_hitbox.monitoring = false


func _physics_process(delta: float) -> void:
	position.z = 0.0 # Enforce strict 2.5D X/Y gameplay plane

	_update_timers(delta)
	_update_ground_shadow()

	# Regenerate energy
	if energy < max_energy:
		energy = minf(max_energy, energy + 9.0 * delta)
		energy_changed.emit(energy, max_energy)

	if _is_dashing:
		velocity.x = float(facing_dir) * dash_speed
		velocity.y = 0.0
		move_and_slide()
		return

	var input_x := _get_move_x()
	if absf(input_x) > 0.1:
		facing_dir = 1 if input_x > 0.0 else -1
		visual_root.rotation.y = 0.0 if facing_dir > 0 else PI

	# Horizontal movement
	var target_vx := input_x * move_speed
	velocity.x = move_toward(velocity.x, target_vx, acceleration * delta)

	# Gravity & Wall Slide
	if is_on_floor():
		_jumps_left = 2
		_coyote_timer = 0.12
	else:
		if is_on_wall_only() and velocity.y < 0.0 and absf(input_x) > 0.1:
			velocity.y = maxf(velocity.y - gravity * delta, -wall_slide_speed)
		else:
			velocity.y -= gravity * delta

	# Jump / Double Jump / Wall Jump
	if Input.is_action_just_pressed("jump"):
		_jump_buffer = 0.12

	if _jump_buffer > 0.0:
		if _coyote_timer > 0.0:
			velocity.y = jump_velocity
			_jumps_left = 1
			_coyote_timer = 0.0
			_jump_buffer = 0.0
			AudioManager.play_sfx("jump")
		elif is_on_wall_only():
			var wall_normal := get_wall_normal()
			velocity.x = wall_normal.x * 11.0
			velocity.y = jump_velocity * 0.96
			facing_dir = 1 if wall_normal.x > 0.0 else -1
			visual_root.rotation.y = 0.0 if facing_dir > 0 else PI
			_jumps_left = 1
			_jump_buffer = 0.0
			AudioManager.play_sfx("jump")
		elif _jumps_left > 0:
			velocity.y = jump_velocity * 0.92
			_jumps_left -= 1
			_jump_buffer = 0.0
			AudioManager.play_sfx("jump")

	# Shadow Dash
	if Input.is_action_just_pressed("dash") and _dash_cd_timer <= 0.0:
		_start_dash()

	# 3-Hit Melee Combo
	if Input.is_action_just_pressed("attack") and _attack_cd_timer <= 0.0:
		_perform_melee_attack()

	# Ranged Energy Blade
	if Input.is_action_just_pressed("ranged") and _ranged_cd_timer <= 0.0 and energy >= 20.0:
		_perform_ranged_attack()

	move_and_slide()
	_animate_procedural(delta, input_x)

	# Fall out of bounds failsafe
	if global_position.y < -25.0:
		die()


func _get_move_x() -> float:
	var kb := Input.get_axis("move_left", "move_right")
	if absf(touch_move_x) > absf(kb):
		return clampf(touch_move_x, -1.0, 1.0)
	return kb


func _update_timers(delta: float) -> void:
	_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_jump_buffer = maxf(0.0, _jump_buffer - delta)
	_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_attack_cd_timer = maxf(0.0, _attack_cd_timer - delta)
	_ranged_cd_timer = maxf(0.0, _ranged_cd_timer - delta)

	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_step = 0

	if _is_dashing:
		_dash_timer -= delta
		if _dash_timer <= 0.0:
			_is_dashing = false


func _start_dash() -> void:
	_is_dashing = true
	_dash_timer = dash_duration
	_dash_cd_timer = dash_cooldown
	_invuln_timer = dash_duration + 0.06
	dash_particles.emitting = true
	AudioManager.play_sfx("dash")


func _perform_melee_attack() -> void:
	_hit_this_swing.clear()
	_attack_cd_timer = 0.20
	_combo_reset_timer = 0.55

	var swing_angles := [Vector3(0, 0, -1.3), Vector3(0, 0, 1.2), Vector3(0, 0, -1.8)]
	sword_pivot.rotation = swing_angles[_combo_step]

	slash_arc.visible = true
	slash_arc.rotation.z = (_combo_step - 1) * 0.35
	slash_arc.scale = Vector3.ONE * (1.25 if _combo_step == 2 else 1.0)
	_slash_vis_timer = 0.14
	melee_hitbox.monitoring = true

	AudioManager.play_sfx("slash%d" % (_combo_step + 1))
	velocity.x += float(facing_dir) * (4.5 if _combo_step == 2 else 2.0)

	_combo_step = (_combo_step + 1) % 3


func _perform_ranged_attack() -> void:
	energy -= 20.0
	energy_changed.emit(energy, max_energy)
	_ranged_cd_timer = 0.28
	AudioManager.play_sfx("ranged")

	var blade := ENERGY_BLADE_SCENE.instantiate()
	get_parent().add_child(blade)
	blade.global_position = global_position + Vector3(float(facing_dir) * 1.0, 1.1, 0.0)
	blade.setup(facing_dir, false, 28)


func _on_melee_body_entered(body: Node3D) -> void:
	if body in _hit_this_swing:
		return
	if body.has_method("take_damage"):
		_hit_this_swing.append(body)
		var is_finisher := (_combo_step == 0) # already incremented
		var dmg := 38 if is_finisher else 22
		var kb := Vector3(float(facing_dir) * (10.0 if is_finisher else 5.5), 4.0, 0.0)
		body.take_damage(dmg, kb)
		AudioManager.play_sfx("hit")
		if camera_rig and camera_rig.has_method("add_shake"):
			camera_rig.add_shake(0.32 if is_finisher else 0.18)
		_trigger_hitstop(65 if is_finisher else 38)


func _trigger_hitstop(msec: int) -> void:
	Engine.time_scale = 0.08
	_hitstop_end_msec = Time.get_ticks_msec() + msec


func take_damage(amount: int, knockback: Vector3 = Vector3.ZERO) -> void:
	if _invuln_timer > 0.0 or hp <= 0:
		return
	hp = maxi(0, hp - amount)
	_invuln_timer = 0.65
	velocity += knockback
	health_changed.emit(hp, max_hp)
	AudioManager.play_sfx("hit")
	if camera_rig and camera_rig.has_method("add_shake"):
		camera_rig.add_shake(0.38)
	if hp <= 0:
		die()


func heal_full() -> void:
	hp = max_hp
	energy = max_energy
	health_changed.emit(hp, max_hp)
	energy_changed.emit(energy, max_energy)


func die() -> void:
	Engine.time_scale = 1.0
	died.emit()


func _update_ground_shadow() -> void:
	if shadow_ray.is_colliding():
		ground_shadow.visible = true
		var hit_pt := shadow_ray.get_collision_point()
		ground_shadow.global_position = Vector3(global_position.x, hit_pt.y + 0.04, 0.0)
		var dist := maxf(0.0, global_position.y - hit_pt.y)
		var s := clampf(1.0 - dist * 0.06, 0.35, 1.0)
		ground_shadow.scale = Vector3(s, 1.0, s)
	else:
		ground_shadow.visible = false


func _animate_procedural(delta: float, input_x: float) -> void:
	# Return sword pivot smoothly to ready pose
	sword_pivot.rotation = sword_pivot.rotation.lerp(Vector3(0.0, 0.0, 0.35), delta * 12.0)

	if not is_on_floor():
		visual_root.scale = visual_root.scale.lerp(Vector3(0.92, 1.08, 0.95), delta * 10.0)
	elif absf(input_x) > 0.1:
		_walk_time += delta * 14.0
		var bob := absf(sin(_walk_time)) * 0.08
		visual_root.position.y = bob
		visual_root.scale = visual_root.scale.lerp(Vector3.ONE, delta * 12.0)
	else:
		visual_root.position.y = lerpf(visual_root.position.y, 0.0, delta * 10.0)
		visual_root.scale = visual_root.scale.lerp(Vector3.ONE, delta * 10.0)
