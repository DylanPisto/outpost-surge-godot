class_name SuffocatingFogZone
extends Area3D

var radius: float = 7.0
var duration: float = 6.0
var delay_sec: float = 1.5
var dot_dps: float = 35.0
var owner_peer: int = 1

var _inside_timers: Dictionary = {}
var _dot_accums: Dictionary = {}
var _mat: StandardMaterial3D

func setup(p_pos: Vector3, p_radius: float = 7.0, p_duration: float = 6.0, p_delay: float = 1.5, p_dot_dps: float = 35.0, p_owner_peer: int = 1) -> void:
	position = p_pos
	radius = p_radius
	duration = p_duration
	delay_sec = p_delay
	dot_dps = p_dot_dps
	owner_peer = p_owner_peer

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4

	var col: CollisionShape3D = CollisionShape3D.new()
	var sph: SphereShape3D = SphereShape3D.new()
	sph.radius = radius
	col.shape = sph
	col.position = Vector3(0.0, 1.5, 0.0)
	add_child(col)

	var cloud: MeshInstance3D = MeshInstance3D.new()
	var cloud_mesh: CylinderMesh = CylinderMesh.new()
	cloud_mesh.top_radius = radius * 0.94
	cloud_mesh.bottom_radius = radius
	cloud_mesh.height = 3.2
	cloud.mesh = cloud_mesh
	cloud.position = Vector3(0.0, 1.6, 0.0)
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = Color(0.28, 0.16, 0.42, 0.34)
	_mat.emission_enabled = true
	_mat.emission = Color(0.22, 0.62, 0.36)
	_mat.emission_energy_multiplier = 0.85
	cloud.material_override = _mat
	add_child(cloud)

func _is_server_or_solo() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()

func get_enemy_time_inside(enemy: Node) -> float:
	if enemy == null:
		return 0.0
	return float(_inside_timers.get(enemy.get_instance_id(), 0.0))

func _physics_process(delta: float) -> void:
	duration -= delta
	if _mat != null:
		_mat.albedo_color.a = clampf(minf(duration * 0.25, 0.34), 0.0, 0.36)

	if _is_server_or_solo():
		for enemy: Node in get_tree().get_nodes_in_group("enemy"):
			if enemy == null or not is_instance_valid(enemy) or not (enemy is Node3D):
				continue
			var e3: Node3D = enemy as Node3D
			var iid: int = enemy.get_instance_id()
			var horiz_dist: float = Vector2(e3.global_position.x - global_position.x, e3.global_position.z - global_position.z).length()
			if horiz_dist <= radius and absf(e3.global_position.y - global_position.y) <= 4.2:
				if enemy.has_method("apply_blind"):
					enemy.call("apply_blind", 0.55)
				var t_in: float = float(_inside_timers.get(iid, 0.0)) + delta
				_inside_timers[iid] = t_in
				if t_in >= delay_sec:
					var acc: float = float(_dot_accums.get(iid, 0.0)) + delta
					if acc >= 0.25:
						var tick_dmg: float = dot_dps * acc
						acc = 0.0
						if enemy.has_method("take_damage"):
							enemy.call("take_damage", tick_dmg, Vector3.ZERO, false, 0.0, e3.global_position + Vector3(0.0, 1.2, 0.0), owner_peer)
					_dot_accums[iid] = acc
			else:
				_inside_timers[iid] = 0.0
				_dot_accums[iid] = 0.0

	if duration <= 0.0:
		queue_free()
