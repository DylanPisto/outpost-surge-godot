class_name EnemyOrb
extends Node3D

var velocity: Vector3 = Vector3.ZERO
var radius: float = 0.36
var damage: float = 24.0
var life: float = 3.5
var orb_color: Color = Color(1.0, 0.78, 0.28)
var owner_node: Node = null
var is_deflected: bool = false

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

func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return

	var prev: Vector3 = global_position
	var next: Vector3 = prev + velocity * delta
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(prev, next)
	q.collide_with_areas = true
	q.collide_with_bodies = true
	if owner_node != null and is_instance_valid(owner_node) and owner_node is CollisionObject3D:
		var col_owner: CollisionObject3D = owner_node as CollisionObject3D
		q.exclude = [col_owner.get_rid()]
	var hit: Dictionary = space.intersect_ray(q)

	if not hit.is_empty():
		var col: Object = hit.get("collider")
		var hit_pos: Vector3 = hit["position"] as Vector3
		if is_deflected:
			if col != null and col.has_method("take_damage"):
				col.call("take_damage", damage, velocity.normalized() * 10.0, false, 0.8, hit_pos)
				VfxManager.spawn_burst(get_parent(), hit_pos, Color(1.0, 0.85, 0.25), 0.35, 1.9, 0.24)
				queue_free()
				return
			elif col != null and col is Node and not (col as Node).is_in_group("player"):
				VfxManager.spawn_burst(get_parent(), hit_pos, orb_color, 0.25, 1.2, 0.18)
				queue_free()
				return
		else:
			if col != null and col is Node and (col as Node).is_in_group("player") and col.has_method("receive_hit"):
				var res: String = str(col.call("receive_hit", damage, owner_node, prev, true))
				if res == "parried":
					var return_dir: Vector3 = -velocity.normalized()
					if owner_node != null and is_instance_valid(owner_node) and owner_node is Node3D:
						var target_pt: Vector3 = (owner_node as Node3D).global_position + Vector3(0.0, 1.2, 0.0)
						return_dir = (target_pt - prev).normalized()
					is_deflected = true
					owner_node = col
					velocity = return_dir * 45.0
					damage = maxf(48.0, damage * 2.2)
					life = 1.6
					_mat.albedo_color = Color(1.0, 0.86, 0.22)
					_mat.emission = Color(1.0, 0.86, 0.22)
					_mat.emission_energy_multiplier = 3.2
					global_position = prev + return_dir * 0.6
					return
				else:
					VfxManager.spawn_burst(get_parent(), hit_pos, orb_color, 0.25, 1.3, 0.20)
					queue_free()
					return
			elif col != null and col is Node and not (col as Node).is_in_group("dummy"):
				VfxManager.spawn_burst(get_parent(), hit_pos, orb_color, 0.20, 1.0, 0.16)
				queue_free()
				return

	global_position = next
	if global_position.y <= 0.15:
		VfxManager.spawn_burst(get_parent(), global_position, orb_color, 0.20, 1.0, 0.16)
		queue_free()
