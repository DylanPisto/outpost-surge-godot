class_name SmokeBlade
extends Node3D

var velocity: Vector3 = Vector3.ZERO
var max_distance: float = 16.0
var blade_width: float = 2.8
var damage: float = 55.0
var dot_dps: float = 15.0
var dot_duration: float = 4.0
var owner_node: Node = null
var attacker_peer: int = 1
var deal_damage: bool = true

var _traveled: float = 0.0
var _hit_ids: Dictionary = {}
var _visual_pivot: Node3D
var _core_mat: StandardMaterial3D
var _trail_mat: StandardMaterial3D

func setup(
	start_pos: Vector3,
	dir: Vector3,
	p_speed: float,
	p_range: float,
	p_width: float,
	p_dmg: float,
	p_dot_dps: float,
	p_dot_dur: float,
	p_owner: Node = null,
	p_peer: int = 1,
	p_deal_damage: bool = true
) -> void:
	position = start_pos
	var norm_dir: Vector3 = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	velocity = norm_dir * p_speed
	max_distance = maxf(2.0, p_range)
	blade_width = maxf(0.8, p_width)
	damage = p_dmg
	dot_dps = p_dot_dps
	dot_duration = p_dot_dur
	owner_node = p_owner
	attacker_peer = p_peer
	deal_damage = p_deal_damage

func _ready() -> void:
	if velocity.length_squared() > 0.001:
		var flat_dir: Vector3 = velocity.normalized()
		var up_vec: Vector3 = Vector3.UP if absf(flat_dir.y) < 0.96 else Vector3.FORWARD
		look_at(position + flat_dir, up_vec)

	_visual_pivot = Node3D.new()
	_visual_pivot.rotation.z = deg_to_rad(22.0)
	add_child(_visual_pivot)

	_core_mat = StandardMaterial3D.new()
	_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_mat.albedo_color = Color(0.42, 0.96, 0.62, 0.92)
	_core_mat.emission_enabled = true
	_core_mat.emission = Color(0.32, 0.96, 0.56)
	_core_mat.emission_energy_multiplier = 2.6

	_trail_mat = StandardMaterial3D.new()
	_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_mat.albedo_color = Color(0.54, 0.24, 0.88, 0.68)
	_trail_mat.emission_enabled = true
	_trail_mat.emission = Color(0.52, 0.22, 0.86)
	_trail_mat.emission_energy_multiplier = 1.8

	# Sweeping curved smoke blade crescent built from angled leading edge + trailing smoke arc
	var center_edge: MeshInstance3D = MeshInstance3D.new()
	var center_box: BoxMesh = BoxMesh.new()
	center_box.size = Vector3(blade_width * 0.62, 0.14, 0.42)
	center_edge.mesh = center_box
	center_edge.position = Vector3(0.0, 0.0, -0.22)
	center_edge.material_override = _core_mat
	_visual_pivot.add_child(center_edge)

	for side: float in [-1.0, 1.0]:
		var wing: MeshInstance3D = MeshInstance3D.new()
		var wing_box: BoxMesh = BoxMesh.new()
		wing_box.size = Vector3(blade_width * 0.44, 0.11, 0.34)
		wing.mesh = wing_box
		wing.position = Vector3(side * blade_width * 0.36, 0.0, 0.12)
		wing.rotation.y = side * deg_to_rad(-34.0)
		wing.material_override = _core_mat
		_visual_pivot.add_child(wing)

	var wake: MeshInstance3D = MeshInstance3D.new()
	var wake_box: BoxMesh = BoxMesh.new()
	wake_box.size = Vector3(blade_width * 0.96, 0.09, 0.95)
	wake.mesh = wake_box
	wake.position = Vector3(0.0, 0.0, 0.45)
	wake.material_override = _trail_mat
	_visual_pivot.add_child(wake)

func _is_server_or_solo() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()

func _physics_process(delta: float) -> void:
	var step: Vector3 = velocity * delta
	var step_dist: float = step.length()
	var prev: Vector3 = global_position
	var next: Vector3 = prev + step

	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	# Check Enemy layer 4 piercing hits across sweeping blade width
	if deal_damage and _is_server_or_solo():
		var shape_q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		var sph: SphereShape3D = SphereShape3D.new()
		sph.radius = blade_width * 0.55
		shape_q.shape = sph
		shape_q.collision_mask = 4
		shape_q.transform = Transform3D(Basis.IDENTITY, next)
		if owner_node != null and is_instance_valid(owner_node) and owner_node is CollisionObject3D:
			shape_q.exclude = [(owner_node as CollisionObject3D).get_rid()]
		for res: Dictionary in space.intersect_shape(shape_q, 16):
			var col: Object = res.get("collider")
			if col == null or not (col is Node3D) or not col.has_method("take_damage"):
				continue
			var iid: int = col.get_instance_id()
			if _hit_ids.has(iid):
				continue
			_hit_ids[iid] = true
			var enemy_node: Node3D = col as Node3D
			var hit_pos: Vector3 = enemy_node.global_position + Vector3(0.0, 1.1, 0.0)
			enemy_node.call("take_damage", damage, Vector3.ZERO, false, 0.0, hit_pos, attacker_peer)
			if dot_dps > 0.0 and enemy_node.has_method("apply_poison_dot"):
				enemy_node.call("apply_poison_dot", dot_dps, dot_duration, attacker_peer)
			if owner_node != null and is_instance_valid(owner_node) and owner_node.has_method("_server_notify_projectile_hit"):
				owner_node.call("_server_notify_projectile_hit", attacker_peer, false)
			VfxManager.spawn_burst(get_parent(), hit_pos, Color(0.45, 0.96, 0.58), 0.25, 1.5, 0.22)

	# Stop cleanly if center ray hits solid World geometry (Layer 1)
	var wall_q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(prev, next)
	wall_q.collision_mask = 1
	wall_q.collide_with_areas = false
	wall_q.collide_with_bodies = true
	if owner_node != null and is_instance_valid(owner_node) and owner_node is CollisionObject3D:
		wall_q.exclude = [(owner_node as CollisionObject3D).get_rid()]
	var wall_hit: Dictionary = space.intersect_ray(wall_q)
	if not wall_hit.is_empty():
		VfxManager.spawn_burst(get_parent(), wall_hit["position"] as Vector3, Color(0.48, 0.92, 0.62), 0.25, 1.4, 0.20)
		queue_free()
		return

	global_position = next
	_traveled += step_dist
	var frac: float = clampf(_traveled / max_distance, 0.0, 1.0)
	if _visual_pivot != null:
		# Subtle sweeping roll + widening slash arc as the smoke blade cuts forward
		_visual_pivot.rotation.z = lerpf(deg_to_rad(28.0), deg_to_rad(-18.0), frac)
		var arc_scale: float = lerpf(0.85, 1.28, frac)
		_visual_pivot.scale = Vector3(arc_scale, 1.0, 1.0)
	if frac > 0.65:
		var fade_alpha: float = clampf((1.0 - frac) / 0.35, 0.0, 1.0)
		if _core_mat != null:
			_core_mat.albedo_color.a = 0.92 * fade_alpha
		if _trail_mat != null:
			_trail_mat.albedo_color.a = 0.68 * fade_alpha

	if _traveled >= max_distance:
		queue_free()
