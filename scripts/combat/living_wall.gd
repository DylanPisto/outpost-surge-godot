class_name LivingWall
extends StaticBody3D

var max_hp: float = 600.0
var hp: float = 600.0
var lifetime: float = 8.0
var width: float = 6.0
var height: float = 3.5
var thickness: float = 0.65

var _hp_label: Label3D
var _bark_mat: StandardMaterial3D

func setup(p_pos: Vector3, p_yaw: float, p_width: float = 6.0, p_height: float = 3.5, p_hp: float = 600.0, p_duration: float = 8.0) -> void:
	position = p_pos
	rotation.y = p_yaw
	width = p_width
	height = p_height
	max_hp = p_hp
	hp = p_hp
	lifetime = p_duration

func _ready() -> void:
	# Layer 8 blocks Enemies (mask includes 8) and EnemyOrb (mask includes 8);
	# Players (mask 1|4) & Ally projectiles (mask 1|4) pass through cleanly.
	collision_layer = 8
	collision_mask = 0

	var col_shape: CollisionShape3D = CollisionShape3D.new()
	var box_shape: BoxShape3D = BoxShape3D.new()
	box_shape.size = Vector3(width, height, thickness)
	col_shape.shape = box_shape
	col_shape.position = Vector3(0.0, height * 0.5, 0.0)
	add_child(col_shape)

	var body_mesh: MeshInstance3D = MeshInstance3D.new()
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = Vector3(width, height, thickness)
	body_mesh.mesh = box_mesh
	body_mesh.position = Vector3(0.0, height * 0.5, 0.0)
	_bark_mat = StandardMaterial3D.new()
	_bark_mat.albedo_color = Color(0.24, 0.36, 0.22, 0.88)
	_bark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bark_mat.roughness = 0.78
	_bark_mat.emission_enabled = true
	_bark_mat.emission = Color(0.16, 0.68, 0.34)
	_bark_mat.emission_energy_multiplier = 0.45
	body_mesh.material_override = _bark_mat
	add_child(body_mesh)

	var vine_cap: MeshInstance3D = MeshInstance3D.new()
	var cap_box: BoxMesh = BoxMesh.new()
	cap_box.size = Vector3(width + 0.16, 0.22, thickness + 0.16)
	vine_cap.mesh = cap_box
	vine_cap.position = Vector3(0.0, height + 0.06, 0.0)
	var vine_mat: StandardMaterial3D = StandardMaterial3D.new()
	vine_mat.albedo_color = Color(0.24, 0.92, 0.48)
	vine_mat.emission_enabled = true
	vine_mat.emission = Color(0.24, 0.92, 0.48)
	vine_mat.emission_energy_multiplier = 1.4
	vine_cap.material_override = vine_mat
	add_child(vine_cap)

	_hp_label = Label3D.new()
	_hp_label.position = Vector3(0.0, height + 0.55, 0.0)
	_hp_label.font_size = 34
	_hp_label.outline_size = 7
	_hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_hp_label)
	_update_label()

func _is_server_or_solo() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()

func take_damage(amount: float, _impulse: Vector3 = Vector3.ZERO, _is_crit: bool = false, _stagger_sec: float = 0.0, hit_pos: Vector3 = Vector3.ZERO, _attacker_peer: int = 0) -> void:
	if not _is_server_or_solo() or amount <= 0.0:
		return
	hp = maxf(0.0, hp - amount)
	if hit_pos != Vector3.ZERO:
		VfxManager.spawn_burst(get_parent(), hit_pos, Color(0.32, 0.92, 0.48), 0.16, 0.9, 0.18)
	if multiplayer.has_multiplayer_peer():
		_sync_wall_hp_rpc.rpc(hp)
	else:
		_update_label()
	if hp <= 0.01:
		VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, height * 0.5, 0.0), Color(0.28, 0.85, 0.42), 0.6, 3.2, 0.30)
		if multiplayer.has_multiplayer_peer():
			_destroy_wall_rpc.rpc()
		else:
			queue_free()

@rpc("authority", "call_local", "reliable")
func _sync_wall_hp_rpc(new_hp: float) -> void:
	hp = new_hp
	_update_label()

@rpc("authority", "call_local", "reliable")
func _destroy_wall_rpc() -> void:
	queue_free()

func _physics_process(delta: float) -> void:
	lifetime -= delta
	_update_label()
	if lifetime <= 0.0:
		queue_free()

func _update_label() -> void:
	if _hp_label != null:
		_hp_label.text = "LIVING WALL\n%d / %d HP (%.1fs)" % [roundi(hp), roundi(max_hp), maxf(0.0, lifetime)]
		_hp_label.modulate = Color(0.36, 0.96, 0.52)
