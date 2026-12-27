class_name CombatProjectile
extends Node3D

var velocity: Vector3 = Vector3.ZERO
var damage: float = 20.0
var life: float = 2.8
var proj_color: Color = Color(0.23, 0.88, 0.49)
var owner_node: Node = null
var attacker_peer: int = 1
var poison_dps: float = 0.0
var poison_duration: float = 0.0
var corruption_chance: float = 0.0
var corruption_duration: float = 6.0

var _mesh: MeshInstance3D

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
	p_corruption_dur: float = 6.0
) -> void:
	position = start_pos
	var norm_dir: Vector3 = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	velocity = norm_dir * p_speed
	damage = p_dmg
	proj_color = p_color
	owner_node = p_owner
	attacker_peer = p_peer
	poison_dps = p_poison_dps
	poison_duration = p_poison_dur
	corruption_chance = p_corruption_chance
	corruption_duration = p_corruption_dur

func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.08
	cap.height = 0.55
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
	if velocity.length_squared() > 0.001:
		var up_vec: Vector3 = Vector3.UP if absf(velocity.normalized().y) < 0.98 else Vector3.FORWARD
		look_at(position + velocity.normalized(), up_vec)

func _is_server_or_solo() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()

func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return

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
		VfxManager.spawn_burst(get_parent(), hit_pos, proj_color, 0.14, 0.72, 0.14)
		queue_free()
		return

	global_position = next
