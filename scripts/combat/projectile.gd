class_name CombatProjectile
extends Node3D
## Physical combat projectile supporting hero-distinct visuals & trails:
##  - "dart": Sleek energy crossbow dart with pointed nose, glowing fletching, and continuous cyan dart tracer.
##  - "lmg_needle": Pressurized heavy LMG slug with crisp bright streak.
##  - "purple_gas": Swirling toxic purple gas-cloud bullet shedding drifting vapor puffs and bursting into gas on impact.

var velocity: Vector3 = Vector3.ZERO
var damage: float = 20.0
var life: float = 2.8
var proj_color: Color = Color(0.23, 0.88, 0.49)
var proj_style: String = "lmg_needle"
var owner_node: Node = null
var attacker_peer: int = 1
var poison_dps: float = 0.0
var poison_duration: float = 0.0
var corruption_chance: float = 0.0
var corruption_duration: float = 6.0

var _mesh: MeshInstance3D
var _outer_halo: MeshInstance3D = null
var _trail_accum: float = 0.0
var _spin_time: float = 0.0

func setup(
	start_pos: Vector3,
	dir: Vector3,
	p_speed: float,
	p_dmg: float,
	p_color: Color,
	p_owner: Node = null,
	p_peer: int = 1,
	p_poison_dps: float = 0.0,
	p_poison_dur: float = 0.0,
	p_corruption_chance: float = 0.0,
	p_corruption_dur: float = 6.0,
	p_style: String = "lmg_needle"
) -> void:
	position = start_pos
	var norm_dir: Vector3 = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	velocity = norm_dir * p_speed
	damage = p_dmg
	proj_color = p_color
	proj_style = p_style
	owner_node = p_owner
	attacker_peer = p_peer
	poison_dps = p_poison_dps
	poison_duration = p_poison_dur
	corruption_chance = p_corruption_chance
	corruption_duration = p_corruption_dur

func _ready() -> void:
	if proj_style == "dart":
		_build_dart_visual()
	elif proj_style == "purple_gas":
		_build_purple_gas_visual()
	else:
		_build_lmg_needle_visual()

	if velocity.length_squared() > 0.001:
		var up_vec: Vector3 = Vector3.UP if absf(velocity.normalized().y) < 0.98 else Vector3.FORWARD
		look_at(position + velocity.normalized(), up_vec)

func _build_dart_visual() -> void:
	# Sleek tapered energy dart shaft + glowing pointed tip + cyan stabilizer fins
	_mesh = MeshInstance3D.new()
	var shaft: CylinderMesh = CylinderMesh.new()
	shaft.top_radius = 0.008
	shaft.bottom_radius = 0.034
	shaft.height = 0.62
	shaft.radial_segments = 8
	_mesh.mesh = shaft
	_mesh.rotation.x = -PI * 0.5

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.86, 0.98, 1.0)
	mat.emission_enabled = true
	mat.emission = proj_color
	mat.emission_energy_multiplier = 3.2
	_mesh.material_override = mat
	add_child(_mesh)

	# Glowing tail fletching fins
	var fin_mat: StandardMaterial3D = StandardMaterial3D.new()
	fin_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fin_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fin_mat.albedo_color = Color(proj_color.r, proj_color.g, proj_color.b, 0.85)
	fin_mat.emission_enabled = true
	fin_mat.emission = proj_color
	fin_mat.emission_energy_multiplier = 2.6
	for rot_z: float in [0.0, PI * 0.5]:
		var fin: MeshInstance3D = MeshInstance3D.new()
		var fbox: BoxMesh = BoxMesh.new()
		fbox.size = Vector3(0.14, 0.014, 0.18)
		fin.mesh = fbox
		fin.position = Vector3(0.0, 0.0, 0.22)
		fin.rotation.z = rot_z
		fin.material_override = fin_mat
		add_child(fin)

func _build_purple_gas_visual() -> void:
	# Dense glowing violet plasma-gas core + billowing outer toxic vapor aura
	_mesh = MeshInstance3D.new()
	var core: SphereMesh = SphereMesh.new()
	core.radius = 0.12
	core.height = 0.34
	core.radial_segments = 10
	core.rings = 6
	_mesh.mesh = core
	_mesh.rotation.x = PI * 0.5

	var cmat: StandardMaterial3D = StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = Color(0.88, 0.56, 1.0)
	cmat.emission_enabled = true
	cmat.emission = Color(0.74, 0.22, 1.0)
	cmat.emission_energy_multiplier = 3.0
	_mesh.material_override = cmat
	add_child(_mesh)

	_outer_halo = MeshInstance3D.new()
	var gas: SphereMesh = SphereMesh.new()
	gas.radius = 0.26
	gas.height = 0.56
	gas.radial_segments = 10
	gas.rings = 6
	_outer_halo.mesh = gas
	_outer_halo.rotation.x = PI * 0.5

	var gmat: StandardMaterial3D = StandardMaterial3D.new()
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.albedo_color = Color(0.48, 0.12, 0.86, 0.46)
	gmat.emission_enabled = true
	gmat.emission = Color(0.58, 0.18, 0.96)
	gmat.emission_energy_multiplier = 2.0
	_outer_halo.material_override = gmat
	add_child(_outer_halo)

func _build_lmg_needle_visual() -> void:
	_mesh = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.068
	cap.height = 0.52
	_mesh.mesh = cap
	_mesh.rotation.x = PI * 0.5

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = proj_color
	mat.emission_enabled = true
	mat.emission = proj_color
	mat.emission_energy_multiplier = 2.6
	_mesh.material_override = mat
	add_child(_mesh)

func _is_server_or_solo() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()

func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return

	_spin_time += delta
	if _outer_halo != null:
		var pulse: float = 1.0 + 0.18 * sin(_spin_time * 28.0)
		_outer_halo.scale = Vector3(pulse, pulse, 1.0 + 0.12 * cos(_spin_time * 22.0))

	var prev: Vector3 = global_position
	var next: Vector3 = prev + velocity * delta
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(prev, next)
	q.collide_with_areas = false
	q.collide_with_bodies = true
	# Hit World (1) and Enemies (4); pass cleanly through Allies (2) and LivingWall (8)
	q.collision_mask = 1 | 4
	if owner_node != null and is_instance_valid(owner_node) and owner_node is CollisionObject3D:
		q.exclude = [(owner_node as CollisionObject3D).get_rid()]

	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		var col: Object = hit.get("collider")
		var hit_pos: Vector3 = hit["position"] as Vector3
		if proj_style == "dart":
			VfxManager.spawn_dart_tracer(get_parent(), prev, hit_pos, proj_color, 0.11)
		elif proj_style == "purple_gas":
			VfxManager.spawn_purple_gas_puff(get_parent(), hit_pos, Vector3(0.0, 0.9, 0.0), 0.28, 1.35, 0.42)
			VfxManager.spawn_purple_gas_puff(get_parent(), hit_pos + Vector3(0.22, 0.1, -0.18), Vector3(0.6, 0.7, -0.4), 0.20, 0.95, 0.36)

		var is_enemy_hit: bool = col != null and col.has_method("take_damage")
		if _is_server_or_solo() and is_enemy_hit:
			var is_crit: bool = col.has_method("is_point_crit") and bool(col.call("is_point_crit", hit_pos))
			col.call("take_damage", damage, velocity.normalized() * 1.6, is_crit, 0.0, hit_pos, attacker_peer)
			if poison_dps > 0.0 and col.has_method("apply_poison_dot"):
				col.call("apply_poison_dot", poison_dps, poison_duration, attacker_peer)
			if corruption_chance > 0.0 and randf() <= corruption_chance and col.has_method("apply_corruption"):
				col.call("apply_corruption", corruption_duration)
			if owner_node != null and is_instance_valid(owner_node):
				if owner_node.has_method("notify_damage_dealt"):
					owner_node.call("notify_damage_dealt")
				if owner_node.has_method("_server_notify_projectile_hit"):
					owner_node.call("_server_notify_projectile_hit", attacker_peer, is_crit)
		VfxManager.spawn_burst(get_parent(), hit_pos, proj_color, 0.14, 0.78 if proj_style == "purple_gas" else 0.65, 0.15)
		queue_free()
		return

	# Live in-flight trails
	if proj_style == "dart":
		VfxManager.spawn_dart_tracer(get_parent(), prev, next, proj_color, 0.11)
	elif proj_style == "purple_gas":
		_trail_accum += delta
		if _trail_accum >= 0.036:
			_trail_accum = 0.0
			var jitter: Vector3 = Vector3(randf_range(-0.14, 0.14), randf_range(0.2, 0.65), randf_range(-0.14, 0.14))
			VfxManager.spawn_purple_gas_puff(get_parent(), prev, jitter, 0.14, 0.68, 0.30)
	elif proj_style == "lmg_needle":
		VfxManager.spawn_tracer(get_parent(), prev, next, proj_color, 0.034, 0.065)

	global_position = next
