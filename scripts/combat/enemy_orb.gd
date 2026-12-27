class_name EnemyOrb
extends Node3D

var velocity: Vector3 = Vector3.ZERO
var radius: float = 0.36
var damage: float = 24.0
var life: float = 3.5
var orb_color: Color = Color(1.0, 0.78, 0.28)
var owner_node: Node = null
var is_deflected: bool = false
var deflected_by_peer: int = 0

var _mesh: MeshInstance3D
var _mat: StandardMaterial3D

func setup(start_pos: Vector3, vel: Vector3, dmg: float, color: Color, p_owner: Node = null, deflected: bool = false) -> void:
	position = start_pos
	velocity = vel
	damage = dmg
	orb_color = color
	owner_node = p_owner
	is_deflected = deflected
	radius = 0.28 if deflected else 0.36

func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 14
	sphere.rings = 8
	_mesh.mesh = sphere

	_mat = StandardMaterial3D.new()
	_mat.albedo_color = orb_color
	_mat.emission_enabled = true
	_mat.emission = orb_color
	_mat.emission_energy_multiplier = 2.8 if is_deflected else 2.2
	_mesh.material_override = _mat
	add_child(_mesh)

func _is_server_or_solo() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()

func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return

	var prev: Vector3 = global_position
	var next: Vector3 = prev + velocity * delta

	if _is_server_or_solo():
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(prev, next)
		q.collide_with_areas = true
		q.collide_with_bodies = true
		q.collision_mask = (1 | 4) if is_deflected else (1 | 2 | 8)
		var excl: Array[RID] = []
		if owner_node != null and is_instance_valid(owner_node) and owner_node is CollisionObject3D:
			var col_owner: CollisionObject3D = owner_node as CollisionObject3D
			excl.append(col_owner.get_rid())
		if not is_deflected:
			for p_node: Node in get_tree().get_nodes_in_group("player"):
				if p_node != null and is_instance_valid(p_node) and (p_node is CollisionObject3D) and bool(p_node.get("is_wraith_smoke")):
					excl.append((p_node as CollisionObject3D).get_rid())
		q.exclude = excl
		var hit: Dictionary = space.intersect_ray(q)

		if not hit.is_empty():
			var col: Object = hit.get("collider")
			var hit_pos: Vector3 = hit["position"] as Vector3
			if is_deflected:
				if col != null and col.has_method("take_damage"):
					col.call("take_damage", damage, velocity.normalized() * 10.0, false, 0.8, hit_pos, deflected_by_peer)
					_despawn(hit_pos, Color(1.0, 0.85, 0.25), 0.35, 1.9, 0.24)
					return
				elif col != null and col is Node and not (col as Node).is_in_group("player"):
					_despawn(hit_pos, orb_color, 0.25, 1.2, 0.18)
					return
			else:
				if col != null and col is Node and (col as Node).is_in_group("player") and col.has_method("receive_hit"):
					var res: String = str(col.call("receive_hit", damage, owner_node, prev, true))
					if res == "parried":
						var return_dir: Vector3 = -velocity.normalized()
						if owner_node != null and is_instance_valid(owner_node) and owner_node is Node3D:
							var target_pt: Vector3 = (owner_node as Node3D).global_position + Vector3(0.0, 1.2, 0.0)
							return_dir = (target_pt - prev).normalized()
						var parry_peer: int = (col as Node).get_multiplayer_authority()
						var new_pos: Vector3 = prev + return_dir * 0.6
						var new_vel: Vector3 = return_dir * 45.0
						var new_dmg: float = maxf(48.0, damage * 2.2)
						owner_node = col
						deflected_by_peer = parry_peer
						if multiplayer.has_multiplayer_peer():
							_deflect_rpc.rpc(new_pos, new_vel, new_dmg)
						else:
							_deflect_rpc(new_pos, new_vel, new_dmg)
						return
					else:
						_despawn(hit_pos, orb_color, 0.25, 1.3, 0.20)
						return
				elif col != null and col is Node and not (col as Node).is_in_group("dummy"):
					if col.has_method("take_damage"):
						col.call("take_damage", damage, velocity.normalized(), false, 0.0, hit_pos, 0)
					_despawn(hit_pos, orb_color, 0.20, 1.0, 0.16)
					return

	global_position = next
	if _is_server_or_solo() and global_position.y <= 0.15:
		_despawn(global_position, orb_color, 0.20, 1.0, 0.16)

func _despawn(pos: Vector3, color: Color, r0: float, r1: float, dur: float) -> void:
	if multiplayer.has_multiplayer_peer():
		_despawn_rpc.rpc(pos, color, r0, r1, dur)
	else:
		_despawn_rpc(pos, color, r0, r1, dur)

@rpc("authority", "call_local", "reliable")
func _deflect_rpc(new_pos: Vector3, new_vel: Vector3, new_dmg: float) -> void:
	is_deflected = true
	velocity = new_vel
	damage = new_dmg
	life = 1.6
	global_position = new_pos
	if _mat != null:
		_mat.albedo_color = Color(1.0, 0.86, 0.22)
		_mat.emission = Color(1.0, 0.86, 0.22)
		_mat.emission_energy_multiplier = 3.2

@rpc("authority", "call_local", "reliable")
func _despawn_rpc(pos: Vector3, color: Color, r0: float, r1: float, dur: float) -> void:
	VfxManager.spawn_burst(get_parent(), pos, color, r0, r1, dur)
	queue_free()
