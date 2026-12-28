class_name BiomeTestRoom
extends Node3D
## Per-biome enemy testing room. Built procedurally (greybox CSG) so every peer gets an identical room.
## Step on an enemy pad to spawn that enemy (server-authoritative); one live enemy per pad.
## The room's west side is open onto the Movement Gym floor.

const BIOMES: Array[Dictionary] = [
	{"name": "THE TALLOW FOUNDRY", "color": Color(1.0, 0.6, 0.2), "kinds": [0, 1, 2, 3, 4]},
	{"name": "THE CANOPY", "color": Color(0.3, 0.9, 0.4), "kinds": [5, 6, 7, 8, 9, 10]},
	{"name": "THE SHATTERED BELFRY", "color": Color(0.4, 0.8, 1.0), "kinds": [11, 12, 13, 14, 15]},
]

@export var biome_index: int = 0
## Rooms are open on their -X side so they extend the Movement Gym floor (walk straight in from the gym).
@export var room_depth: float = 40.0
@export var room_width: float = 28.0
@export var wall_height: float = 16.0
@export var pad_spacing: float = 3.2
@export var pad_size: float = 2.6

var enemies: Node3D
var _pads: Array[Area3D] = []
var _pad_kinds: Array[int] = []
var _live: Dictionary = {}
var _seq: int = 0
var _grey: StandardMaterial3D
var _accent: StandardMaterial3D

func _ready() -> void:
	add_to_group("biome_test_room")
	var info: Dictionary = BIOMES[clampi(biome_index, 0, BIOMES.size() - 1)]
	var col: Color = info["color"] as Color
	_grey = StandardMaterial3D.new()
	_grey.albedo_color = Color(0.42, 0.43, 0.45)
	_accent = StandardMaterial3D.new()
	_accent.albedo_color = col
	_accent.emission_enabled = true
	_accent.emission = col * 0.5
	enemies = Node3D.new()
	enemies.name = "Enemies"
	add_child(enemies)
	_build_shell(col)
	_build_pads(info, col)
	var sun: OmniLight3D = OmniLight3D.new()
	sun.position = Vector3(0.0, wall_height - 1.0, 0.0)
	sun.omni_range = room_depth * 1.2
	sun.light_energy = 1.4
	add_child(sun)

func _unhandled_input(event: InputEvent) -> void:
	var k: InputEventKey = event as InputEventKey
	if k == null or not k.pressed or k.echo or k.keycode != KEY_BACKSPACE:
		return
	# Only react if the local player is inside this room
	for n: Node in get_tree().get_nodes_in_group("player"):
		var p: PlayerController = n as PlayerController
		if p != null and p.is_multiplayer_authority() and absf(p.global_position.x - global_position.x) < room_depth * 0.5 and absf(p.global_position.z - global_position.z) < room_width * 0.5:
			_request_stop()
			return

func _request_stop() -> void:
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		_stop_rpc.rpc_id(1)
	else:
		clear_room()

@rpc("any_peer", "call_remote", "reliable")
func _stop_rpc() -> void:
	if _is_server_or_solo():
		clear_room()

func _is_server_or_solo() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()

func _box(pos: Vector3, size: Vector3, mat: Material, collide: bool = true) -> CSGBox3D:
	var b: CSGBox3D = CSGBox3D.new()
	b.position = pos
	b.size = size
	b.material = mat
	b.use_collision = collide
	add_child(b)
	return b

func _label(pos: Vector3, text: String, col: Color, fs: int = 36) -> Label3D:
	var l: Label3D = Label3D.new()
	l.position = pos
	l.text = text
	l.modulate = col
	l.font_size = fs
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.outline_size = 8
	add_child(l)
	return l

func _build_shell(col: Color) -> void:
	var hx: float = room_depth * 0.5
	var hz: float = room_width * 0.5
	# floor continues the gym floor; walls on north, south and east only (west side is open to the gym)
	_box(Vector3(0.0, -0.5, 0.0), Vector3(room_depth, 1.0, room_width), _grey)
	_box(Vector3(0.0, wall_height * 0.5, -hz - 0.5), Vector3(room_depth + 1.0, wall_height, 1.0), _grey)
	_box(Vector3(0.0, wall_height * 0.5, hz + 0.5), Vector3(room_depth + 1.0, wall_height, 1.0), _grey)
	_box(Vector3(hx + 0.5, wall_height * 0.5, 0.0), Vector3(1.0, wall_height, room_width + 2.0), _grey)
	# accent trim along the open doorway so each biome room is recognisable at a glance
	_box(Vector3(-hx + 0.2, 0.05, 0.0), Vector3(0.4, 0.1, room_width), _accent, false)
	_box(Vector3(-hx + 0.2, wall_height - 1.0, -hz + 0.2), Vector3(0.4, 2.0, 0.4), _accent, false)
	# pillars / low cover to test line-of-sight, parries and the Boar's wall concussion
	for pz: float in [-6.0, 6.0]:
		_box(Vector3(6.0, 2.0, pz), Vector3(2.0, 4.0, 2.0), _grey)
	_box(Vector3(12.0, 0.6, 0.0), Vector3(1.0, 1.2, 5.0), _grey)
	var info: Dictionary = BIOMES[clampi(biome_index, 0, BIOMES.size() - 1)]
	_label(Vector3(-hx + 3.0, 7.5, 0.0), "TEST ROOM — " + String(info["name"]), col, 64)
	_label(Vector3(-hx + 3.0, 6.0, 0.0), "[BACKSPACE] stop test / clear room", Color(1.0, 0.8, 0.8), 36)

func _build_pads(info: Dictionary, col: Color) -> void:
	var kinds: Array = info["kinds"] as Array
	var hx: float = room_depth * 0.5
	if kinds.is_empty():
		_label(Vector3(0.0, 3.0, 0.0), "Mountain 3 enemies are not built yet.\nThis room will hold the Gargoyles and the Stone Archdemon.", Color(0.8, 0.8, 0.8), 36)
	var total: int = kinds.size() + 2
	var start_z: float = -float(total - 1) * 0.5 * pad_spacing
	var px: float = -hx + 5.0
	var idx: int = 0
	for kv: Variant in kinds:
		var k: int = int(kv)
		_make_pad(Vector3(px, 0.0, start_z + float(idx) * pad_spacing), FoundryEnemy.KIND_NAMES[k], col, k)
		idx += 1
	_make_pad(Vector3(px, 0.0, start_z + float(idx) * pad_spacing), "SPAWN ALL", Color(1.0, 1.0, 0.5), -1)
	idx += 1
	_make_pad(Vector3(px, 0.0, start_z + float(idx) * pad_spacing), "CLEAR ROOM", Color(1.0, 0.4, 0.4), -2)

func _make_pad(pos: Vector3, text: String, col: Color, kind_id: int) -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col * 0.6
	_box(pos + Vector3(0.0, 0.05, 0.0), Vector3(pad_size, 0.1, pad_size), mat, false)
	_label(pos + Vector3(0.0, 2.0, 0.0), text, col, 22)
	var area: Area3D = Area3D.new()
	area.position = pos + Vector3(0.0, 0.8, 0.0)
	area.collision_layer = 0
	area.collision_mask = 2
	var cs: CollisionShape3D = CollisionShape3D.new()
	var shp: BoxShape3D = BoxShape3D.new()
	shp.size = Vector3(pad_size - 0.2, 1.8, pad_size - 0.2)
	cs.shape = shp
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(_on_pad.bind(kind_id))
	_pads.append(area)
	_pad_kinds.append(kind_id)

# ---- server-side spawning --------------------------------------------------------------------

func _on_pad(body: Node3D, kind_id: int) -> void:
	if not _is_server_or_solo() or not (body is PlayerController):
		return
	if kind_id == -2:
		clear_room()
	elif kind_id == -1:
		var kinds: Array = (BIOMES[biome_index]["kinds"] as Array)
		for kv: Variant in kinds:
			_spawn_kind(int(kv))
	else:
		_spawn_kind(kind_id)

func _spawn_kind(k: int) -> void:
	if _live.has(k) and enemies.get_node_or_null(String(_live[k])) != null:
		var existing: FoundryEnemy = enemies.get_node_or_null(String(_live[k])) as FoundryEnemy
		if existing != null and not existing.is_dead():
			return
	_seq += 1
	var nm: String = "R%d" % _seq
	_live[k] = nm
	var ang: float = randf() * TAU
	var pos: Vector3 = global_position + Vector3(8.0 + cos(ang) * 3.0, 0.05, sin(ang) * 3.0)
	if k == FoundryEnemy.Kind.HAWK:
		pos.y += 2.0
	if multiplayer.has_multiplayer_peer():
		_spawn_rpc.rpc(k, nm, pos)
	else:
		_spawn_rpc(k, nm, pos)

@rpc("authority", "call_local", "reliable")
func _spawn_rpc(k: int, nm: String, pos: Vector3) -> void:
	var e: FoundryEnemy
	if k >= FoundryEnemy.Kind.SENTRY:
		e = BelfryEnemy.new()
	elif k >= FoundryEnemy.Kind.STAG:
		e = CanopyEnemy.new()
	else:
		e = FoundryEnemy.new()
	e.name = nm
	e.configure(k, 1.0, 1.0)
	e.position = pos - global_position
	enemies.add_child(e)

## Called by boss summons (Weaver sappers / Fabricator prints / Archdemon adds).
func spawn_adds(k: int, count: int, near: Vector3) -> void:
	if not _is_server_or_solo():
		return
	var live_adds: int = 0
	for c: Node in enemies.get_children():
		var e: FoundryEnemy = c as FoundryEnemy
		if e != null and not e.is_dead() and not e.is_boss():
			live_adds += 1
	var allow: int = mini(count, maxi(0, 4 - live_adds))
	if allow <= 0:
		return
	for i: int in range(allow):
		_seq += 1
		var nm: String = "R%d" % _seq
		var pos: Vector3 = near
		if count > 1:
			var ang: float = TAU * float(i) / float(allow) + randf() * 0.35
			pos = near + Vector3(cos(ang), 0.0, sin(ang)) * 6.0
		var rel: Vector3 = pos - global_position
		var half_z: float = maxf(6.0, room_width * 0.5 - 2.0)
		var half_x: float = maxf(8.0, room_depth * 0.5 - 2.0)
		rel.x = clampf(rel.x, -half_x, half_x)
		rel.z = clampf(rel.z, -half_z, half_z)
		pos = global_position + Vector3(rel.x, 0.05, rel.z)
		if multiplayer.has_multiplayer_peer():
			_spawn_rpc.rpc(k, nm, pos)
		else:
			_spawn_rpc(k, nm, pos)

func clear_room() -> void:
	if not _is_server_or_solo():
		return
	if multiplayer.has_multiplayer_peer():
		_clear_room_rpc.rpc()
	else:
		_clear_room_rpc()

@rpc("authority", "call_local", "reliable")
func _clear_room_rpc() -> void:
	if enemies != null:
		for c: Node in enemies.get_children():
			if c != null and is_instance_valid(c):
				c.queue_free()
	_live.clear()
