class_name VineMendZone
extends Area3D

var radius: float = 5.5
var heal_pct: float = 0.15
var duration: float = 1.6
var healer_peer: int = 1
var _healed_peers: Dictionary = {}
var _mat: StandardMaterial3D

func setup(p_pos: Vector3, p_radius: float = 5.5, p_heal_pct: float = 0.15, p_healer_peer: int = 1) -> void:
	position = p_pos
	radius = p_radius
	heal_pct = p_heal_pct
	healer_peer = p_healer_peer

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2

	var col: CollisionShape3D = CollisionShape3D.new()
	var cyl_shape: CylinderShape3D = CylinderShape3D.new()
	cyl_shape.radius = radius
	cyl_shape.height = 3.2
	col.shape = cyl_shape
	col.position = Vector3(0.0, 1.4, 0.0)
	add_child(col)

	var disc: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.16
	disc.mesh = cyl
	disc.position = Vector3(0.0, 0.08, 0.0)
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = Color(0.24, 0.94, 0.52, 0.42)
	_mat.emission_enabled = true
	_mat.emission = Color(0.24, 0.94, 0.52)
	_mat.emission_energy_multiplier = 1.6
	disc.material_override = _mat
	add_child(disc)

	# Visual vine spires around perimeter
	for i: int in range(6):
		var ang: float = float(i) * (TAU / 6.0)
		var spire: MeshInstance3D = MeshInstance3D.new()
		var s_mesh: CylinderMesh = CylinderMesh.new()
		s_mesh.top_radius = 0.06
		s_mesh.bottom_radius = 0.18
		s_mesh.height = 1.6
		spire.mesh = s_mesh
		spire.position = Vector3(cos(ang) * (radius * 0.68), 0.8, sin(ang) * (radius * 0.68))
		spire.material_override = _mat
		add_child(spire)

	_apply_heal_wave()

func _is_server_or_solo() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()

func _apply_heal_wave() -> void:
	if not _is_server_or_solo():
		return
	for p: Node in get_tree().get_nodes_in_group("player"):
		if p == null or not is_instance_valid(p) or not (p is Node3D):
			continue
		var iid: int = p.get_instance_id()
		if _healed_peers.has(iid):
			continue
		var p3: Node3D = p as Node3D
		var horiz_dist: float = Vector2(p3.global_position.x - global_position.x, p3.global_position.z - global_position.z).length()
		if horiz_dist <= radius + 0.45 and absf(p3.global_position.y - global_position.y) <= 3.6:
			_healed_peers[iid] = true
			if p.has_method("apply_percent_heal"):
				p.call("apply_percent_heal", heal_pct, healer_peer)

func _physics_process(delta: float) -> void:
	duration -= delta
	if _mat != null:
		_mat.albedo_color.a = clampf(duration * 0.32, 0.0, 0.45)
	_apply_heal_wave()
	if duration <= 0.0:
		queue_free()
