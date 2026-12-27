class_name GymDummy
extends CharacterBody3D

@export var dummy_name: String = "STATIC"
@export var max_health: float = 250.0
@export var reset_after_seconds: float = 1.2
@export var patrol_speed: float = 0.0
@export var patrol_amplitude: float = 0.0
@export var patrol_axis: Vector3 = Vector3.RIGHT
@export var is_heavy: bool = false

var health: float = 250.0
var stagger_timer: float = 0.0

var _origin_pos: Vector3 = Vector3.ZERO
var _patrol_phase: float = 0.0
var _time_since_hit: float = 10.0
var _time_since_depleted: float = 10.0
var _flash_timer: float = 0.0
var _was_crit: bool = false

var _torso_mat: StandardMaterial3D
var _head_mat: StandardMaterial3D
var _hp_label: Label3D
var _weakpoint_y: float = 1.42
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 20.0) as float

func _ready() -> void:
	add_to_group("dummy")
	add_to_group("enemy")
	_origin_pos = position
	health = max_health
	_build_capsule()

func _build_capsule() -> void:
	var rad: float = 0.56 if is_heavy else 0.44
	var body_h: float = 2.45 if is_heavy else 2.05
	_weakpoint_y = body_h * 0.68

	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = rad
	cap.height = body_h
	col.shape = cap
	col.position = Vector3(0.0, body_h * 0.5, 0.0)
	add_child(col)

	var torso: MeshInstance3D = MeshInstance3D.new()
	var torso_mesh: CylinderMesh = CylinderMesh.new()
	torso_mesh.top_radius = rad
	torso_mesh.bottom_radius = rad
	torso_mesh.height = body_h * 0.58
	torso.mesh = torso_mesh
	torso.position = Vector3(0.0, body_h * 0.44, 0.0)
	_torso_mat = StandardMaterial3D.new()
	_torso_mat.albedo_color = Color(0.45, 0.48, 0.53)
	_torso_mat.roughness = 0.72
	torso.material_override = _torso_mat
	add_child(torso)

	var base_cap: MeshInstance3D = MeshInstance3D.new()
	var sph_bot: SphereMesh = SphereMesh.new()
	sph_bot.radius = rad
	sph_bot.height = rad * 2.0
	base_cap.mesh = sph_bot
	base_cap.position = Vector3(0.0, rad, 0.0)
	base_cap.material_override = _torso_mat
	add_child(base_cap)

	var head: MeshInstance3D = MeshInstance3D.new()
	var sph_head: SphereMesh = SphereMesh.new()
	sph_head.radius = rad
	sph_head.height = rad * 2.0
	head.mesh = sph_head
	head.position = Vector3(0.0, body_h - rad, 0.0)
	_head_mat = StandardMaterial3D.new()
	_head_mat.albedo_color = Color(1.0, 0.68, 0.24)
	_head_mat.emission_enabled = true
	_head_mat.emission = Color(1.0, 0.55, 0.15)
	_head_mat.emission_energy_multiplier = 0.45
	head.material_override = _head_mat
	add_child(head)

	_hp_label = Label3D.new()
	_hp_label.position = Vector3(0.0, body_h + 0.45, 0.0)
	_hp_label.font_size = 34
	_hp_label.outline_size = 7
	_hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_hp_label)
	_update_label()

func take_damage(amount: float, impulse: Vector3 = Vector3.ZERO, is_crit: bool = false, stagger_sec: float = 0.0, hit_pos: Vector3 = Vector3.ZERO) -> void:
	var final_dmg: float = amount * (1.5 if is_crit else 1.0)
	var was_alive: bool = health > 0.01
	health = maxf(0.0, health - final_dmg)
	_time_since_hit = 0.0
	_flash_timer = 0.10
	_was_crit = is_crit
	if was_alive and health <= 0.01:
		_time_since_depleted = 0.0
	if stagger_sec > stagger_timer:
		stagger_timer = stagger_sec
	velocity += impulse * (0.45 if is_heavy else 1.0)

	var pop_pos: Vector3 = hit_pos if hit_pos != Vector3.ZERO else (global_position + Vector3(0.0, 1.8, 0.0))
	var pop_col: Color = Color(1.0, 0.45, 0.15) if is_crit else Color(0.95, 0.98, 1.0)
	var pop_txt: String = "%d!" % roundi(final_dmg) if is_crit else "%d" % roundi(final_dmg)
	if final_dmg > 0.1:
		VfxManager.spawn_popup(get_parent(), pop_pos, pop_txt, pop_col)
	if stagger_sec > 0.4:
		VfxManager.spawn_popup(get_parent(), global_position + Vector3(0.0, 2.35, 0.0), "STAGGERED!", Color(1.0, 0.85, 0.25))
	_update_label()

func is_point_crit(world_hit_pos: Vector3) -> bool:
	return (world_hit_pos.y - global_position.y) >= _weakpoint_y

func _physics_process(delta: float) -> void:
	_time_since_hit += delta
	if health <= 0.01:
		_time_since_depleted += delta
		if _time_since_depleted >= reset_after_seconds:
			health = max_health
			position = _origin_pos
			velocity = Vector3.ZERO
			_update_label()
	elif _time_since_hit >= 2.8 and health < max_health:
		health = minf(max_health, health + max_health * 0.9 * delta)
		_update_label()

	if stagger_timer > 0.0:
		stagger_timer = maxf(0.0, stagger_timer - delta)
		if stagger_timer <= 0.0:
			_update_label()

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		_torso_mat.albedo_color = Color(1.0, 0.55, 0.22) if _was_crit else Color(0.95, 0.96, 0.98)
	elif stagger_timer > 0.0:
		_torso_mat.albedo_color = Color(1.0, 0.80, 0.22)
	elif health <= 0.01:
		_torso_mat.albedo_color = Color(0.24, 0.26, 0.30)
	else:
		_torso_mat.albedo_color = Color(0.54, 0.46, 0.38) if is_heavy else Color(0.45, 0.48, 0.53)

	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	if patrol_amplitude > 0.1 and patrol_speed > 0.1 and stagger_timer <= 0.0 and health > 0.01:
		var ang: float = patrol_speed / patrol_amplitude
		_patrol_phase += ang * delta
		var axis_dir: Vector3 = patrol_axis.normalized()
		var desired_offset: Vector3 = axis_dir * (sin(_patrol_phase) * patrol_amplitude)
		var target_xz: Vector3 = Vector3(_origin_pos.x + desired_offset.x, global_position.y, _origin_pos.z + desired_offset.z)
		var diff: Vector3 = target_xz - global_position
		velocity.x = lerpf(velocity.x, diff.x * 8.0, minf(1.0, delta * 10.0))
		velocity.z = lerpf(velocity.z, diff.z * 8.0, minf(1.0, delta * 10.0))
	else:
		velocity.x = lerpf(velocity.x, 0.0, minf(1.0, delta * 7.5))
		velocity.z = lerpf(velocity.z, 0.0, minf(1.0, delta * 7.5))

	move_and_slide()

func _update_label() -> void:
	if _hp_label == null:
		return
	var stg: String = " [STAGGER]" if stagger_timer > 0.0 else ""
	_hp_label.text = "%s\n%d / %d%s" % [dummy_name, roundi(health), roundi(max_health), stg]
	_hp_label.modulate = Color(1.0, 0.85, 0.25) if stagger_timer > 0.0 else Color(0.92, 0.96, 1.0)
