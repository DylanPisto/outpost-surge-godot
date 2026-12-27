class_name ResinSnare
extends Node3D
## Green Resin Snare Pool (Mountain 2). Standing inside it snares players (no jump/dash, heavy slow).
## Server applies the snare; visuals run on every peer.

@export var radius: float = 3.0
@export var duration: float = 7.0
@export var land_delay: float = 0.5
@export var snare_seconds: float = 1.2
@export var tick_interval: float = 0.25
@export var tick_damage: float = 0.0

var owner_node: Node = null

var _age: float = 0.0
var _tick_accum: float = 0.0
var _disc_mat: StandardMaterial3D

func setup(p_pos: Vector3, p_radius: float, p_duration: float, p_delay: float, p_tick_damage: float = 0.0, p_owner: Node = null) -> void:
	tick_damage = p_tick_damage
	owner_node = p_owner
	position = p_pos
	radius = p_radius
	duration = p_duration
	land_delay = p_delay

func _ready() -> void:
	var disc: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.05
	cyl.radial_segments = 32
	disc.mesh = cyl
	disc.position = Vector3(0.0, 0.04, 0.0)
	_disc_mat = StandardMaterial3D.new()
	_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_disc_mat.albedo_color = Color(0.3, 1.0, 0.4, 0.15)
	disc.material_override = _disc_mat
	add_child(disc)

func _is_server_or_solo() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()

func _physics_process(delta: float) -> void:
	_age += delta
	if _age < land_delay:
		_disc_mat.albedo_color = Color(0.3, 1.0, 0.4, 0.12 + 0.1 * sin(_age * 18.0))
		return
	if _age > land_delay + duration:
		queue_free()
		return
	var fade: float = clampf((land_delay + duration - _age) / 1.0, 0.0, 1.0)
	_disc_mat.albedo_color = Color(0.2, 0.85, 0.3, 0.5 * fade)
	if not _is_server_or_solo():
		return
	_tick_accum += delta
	if _tick_accum < tick_interval:
		return
	_tick_accum = 0.0
	for p_node: Node in get_tree().get_nodes_in_group("player"):
		var p3: Node3D = p_node as Node3D
		if p3 == null or not p3.has_method("apply_snare"):
			continue
		var rel: Vector3 = p3.global_position - global_position
		if Vector2(rel.x, rel.z).length() <= radius and rel.y < 1.2:
			if tick_damage > 0.0:
				p3.call("receive_hit", tick_damage, owner_node, global_position, true)
			if multiplayer.has_multiplayer_peer():
				p3.rpc_id(p3.get_multiplayer_authority(), "apply_snare", snare_seconds)
			else:
				p3.call("apply_snare", snare_seconds)
