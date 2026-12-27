class_name GymDummy
extends CharacterBody3D

const U := 0.025 # 40 Source-2 units = 1.0m

@export var dummy_name: String = "STATIC"
@export var max_health: float = 250.0
@export var reset_after_seconds: float = 1.2
@export var patrol_speed_u: float = 0.0
@export var patrol_amplitude_u: float = 0.0
@export var patrol_axis: Vector3 = Vector3.RIGHT
@export var is_heavy: bool = false

var health: float = 250.0
var stagger_timer: float = 0.0

var _origin_pos: Vector3
var _patrol_phase: float = 0.0
var _time_since_hit: float = 10.0
var _time_since_depleted: float = 10.0
var _flash_timer: float = 0.0
var _was_crit: bool = false

var _torso_mat: StandardMaterial3D
var _head_mat: StandardMaterial3D
var _hp_label: Label3D
var _weakpoint_y: float = 1.42

func _ready() -> void:
	add_to_group("dummy")
	add_to_group("enemy")
	_origin_pos = position
	health = max_health
	_build_capsule()

func _build_capsule() -> void:
	var rad := 0.56 if is_heavy else 0.44
	var body_h := 2.45 if is_heavy else 2.05
	_weakpoint_y = body_h * 0.68

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = rad
	cap.height = body_h
	col.shape = cap
	col.position = Vector3(0, body_h * 0.5, 0)
	add_child(col)

	var torso := MeshInstance3D.new()
	var torso_mesh := CylinderMesh.new()
	torso_mesh.top_radius = rad
	torso_mesh.bottom_radius = rad
	torso_mesh.height = body_h * 0.58
	torso.mesh = torso_mesh
	torso.position = Vector3(0, body_h * 0.44, 0)
	_torso_mat = StandardMaterial3D.new()
	_torso_mat.albedo_color = Color(0.45, 0.48, 0.53)
	_torso_mat.roughness = 0.72
	torso.material_override = _torso_mat
	add_child(torso)

	var base_cap := MeshInstance3D.new()
	var sph_bot := SphereMesh.new()
	sph_bot.radius = rad
	sph_bot.height = rad * 2.0
	base_cap.mesh = sph_bot
	base_cap.position = Vector3(0, rad, 0)
	base_cap.material_override = _torso_mat
	add_child(base_cap)

	var head := MeshInstance3D.new()
	var sph_head := SphereMesh.new()
	sph_head.radius = rad
	sph_head.height = rad * 2.0
	head.mesh = sph_head
	head.position = Vector3(0, body_h - rad, 0)
	_head_mat = StandardMaterial3D.new()
	_head_mat.albedo_color = Color(1.0, 0.68, 0.24)
	_head_mat.emission_enabled = true
	_head_mat.emission = Color(1.0, 0.55, 0.15)
	_head_mat.emission_energy_multiplier = 0.45
	head.material_override = _head_mat
	add_child(head)

	_hp_label = Label3D.new()
	_hp_label.position = Vector3(0, body_h + 0.45, 0)
	_hp_label.font_size = 30
	_hp_label.outline_size = 7
	_hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_hp_label)
	_update_label()

func take_damage(amount: float, impulse: Vector3 = Vector3.ZERO, is_crit: bool = false, stagger_sec: float = 0.0, hit_pos: Vector3 = Vector3.ZERO) -> void:
	var final_dmg := amount * (1.5 if is_crit else 1.0)
	var was_alive := health > 0.01
	health = maxf(0.0, health - final_dmg)
	_time_since_hit = 0.0
	_flash_timer = 0.10
	_was_crit = is_crit
	if was_alive and health <= 0.01:
		_time_since_depleted = 0.0
	if stagger_sec > 0.0:
		stagger_timer = maxf(stagger_timer, stagger_sec)
	if impulse.length_squared() > 0.01:
		velocity += impulse

	var pop_pos := (hit_pos if hit_pos.length_squared() > 0.01 else global_position + Vector3(0, _weakpoint_y, 0)) + Vector3(0, 0.2, 0)
	var lbl_txt := ("%d CRIT!" % roundi(final_dmg)) if is_crit else ("%d" % roundi(final_dmg))
	var lbl_col := Color(1.0, 0.86, 0.25) if is_crit else Color.WHITE
	VfxManager.spawn_popup(get_parent(), pop_pos, lbl_txt, lbl_col)
	_update_label()

func is_point_crit(world_hit_pos: Vector3) -> bool:
	return world_hit_pos.y >= global_position.y + _weakpoint_y

func _physics_process(delta: float) -> void:
	_time_since_hit += delta
	if health <= 0.01:
		_time_since_depleted += delta
	if stagger_timer > 0.0:
		stagger_timer = maxf(0.0, stagger_timer - delta)
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)

	# Auto-refill after idle
	if (health <= 0.01 and _time_since_depleted >= reset_after_seconds) or (health < max_health and _time_since_hit >= reset_after_seconds):
		health = max_health
		VfxManager.spawn_burst(get_parent(), global_position + Vector3(0, 1.1, 0), Color(0.26, 0.90, 1.0), 0.25, 1.2, 0.22)
		_update_label()

	# Gravity + impulse damping
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	var drag := exp(-8.0 * delta)
	velocity.x *= drag
	velocity.z *= drag

	# Patrol when not staggered
	if patrol_speed_u > 0.1 and patrol_amplitude_u > 0.1 and stagger_timer <= 0.0:
		var ang_rate := patrol_speed_u / maxf(1.0, patrol_amplitude_u)
		_patrol_phase += ang_rate * delta
		var target := _origin_pos + patrol_axis.normalized() * (sin(_patrol_phase) * patrol_amplitude_u * U)
		var diff := Vector3(target.x - position.x, 0.0, target.z - position.z)
		velocity.x = diff.x * 10.0
		velocity.z = diff.z * 10.0
	elif stagger_timer <= 0.0 and velocity.length_squared() < 0.05:
		# Drift gently back toward origin when knockback recovers
		var back := Vector3(_origin_pos.x - position.x, 0.0, _origin_pos.z - position.z)
		if back.length() > 0.05:
			velocity.x = back.x * 4.0
			velocity.z = back.z * 4.0

	move_and_slide()
	_update_visuals()

func _update_visuals() -> void:
	if _torso_mat == null or _head_mat == null:
		return
	if _flash_timer > 0.0:
		_torso_mat.albedo_color = Color(1.0, 0.92, 0.38) if _was_crit else Color.WHITE
		_head_mat.albedo_color = Color.WHITE
	elif health <= 0.01:
		_torso_mat.albedo_color = Color(0.22, 0.24, 0.28)
		_head_mat.albedo_color = Color(0.30, 0.32, 0.36)
	elif stagger_timer > 0.0:
		var p := 0.82 + 0.18 * sin(Time.get_ticks_msec() * 0.025)
		_torso_mat.albedo_color = Color(0.95, 0.78, 0.25) * p
		_head_mat.albedo_color = Color(1.0, 0.88, 0.32)
	else:
		_torso_mat.albedo_color = Color(0.45, 0.48, 0.53)
		_head_mat.albedo_color = Color(1.0, 0.68, 0.24)
	_update_label()

func _update_label() -> void:
	if _hp_label == null:
		return
	var extra := " [STAGGERED]" if stagger_timer > 0.0 else ""
	_hp_label.text = "%s · %d / %d%s" % [dummy_name, ceili(health), ceili(max_health), extra]
	_hp_label.modulate = Color(1.0, 0.85, 0.25) if stagger_timer > 0.0 else (Color(0.30, 0.92, 0.62) if health > max_health * 0.35 else Color(1.0, 0.36, 0.44))
