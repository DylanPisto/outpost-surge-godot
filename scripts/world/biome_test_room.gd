class_name BiomeTestRoom
extends Node3D
## Per-biome enemy testing room. Built procedurally (greybox CSG) so every peer gets an identical room.
## Step on an enemy pad to spawn that enemy (server-authoritative); one live enemy per pad.
## An entry pad in the Movement Gym teleports you in; a return pad in the room teleports you back.

const BIOMES: Array[Dictionary] = [
	{"name": "THE TALLOW FOUNDRY", "color": Color(1.0, 0.6, 0.2), "kinds": [0, 1, 2, 3, 4]},
	{"name": "THE CANOPY", "color": Color(0.3, 0.9, 0.4), "kinds": [5, 6, 7, 8, 9, 10]},
	{"name": "THE SHATTERED BELFRY", "color": Color(0.4, 0.8, 1.0), "kinds": []},
]

@export var biome_index: int = 0
@export var gym_entry_pos: Vector3 = Vector3(8.0, 0.0, 14.0)
@export var gym_return_pos: Vector3 = Vector3(8.0, 0.3, 17.5)
@export var room_size: float = 44.0
@export var wall_height: float = 16.0
@export var pad_spacing: float = 5.0
@export var spawn_distance: float = 9.0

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
	_build_teleports(info, col)
	var sun: OmniLight3D = OmniLight3D.new()
	sun.position = Vector3(0.0, wall_height - 1.0, 0.0)
	sun.omni_range = room_size * 1.2
	sun.light_energy = 1.4
	add_child(sun)

func _unhandled_input(event: InputEvent) -> void:
	var k: InputEventKey = event as InputEventKey
	if k == null or not k.pressed or k.echo or k.keycode != KEY_BACKSPACE:
		return
	# Only react if the local player is inside this room
	for n: Node in get_tree().get_nodes_in_group("player"):
		var p: PlayerController = n as PlayerController
		if p != null and p.is_multiplayer_authority() and absf(p.global_position.x - global_position.x) < room_size * 0.5 and absf(p.global_position.z - global_position.z) < room_size * 0.5:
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
	var h: float = room_size * 0.5
	_box(Vector3(0.0, -0.5, 0.0), Vector3(room_size, 1.0, room_size), _grey)
	_box(Vector3(0.0, wall_height * 0.5, -h - 0.5), Vector3(room_size + 2.0, wall_height, 1.0), _grey)
	_box(Vector3(0.0, wall_height * 0.5, h + 0.5), Vector3(room_size + 2.0, wall_height, 1.0), _grey)
	_box(Vector3(-h - 0.5, wall_height * 0.5, 0.0), Vector3(1.0, wall_height, room_size), _grey)
	_box(Vector3(h + 0.5, wall_height * 0.5, 0.0), Vector3(1.0, wall_height, room_size), _grey)
	# accent trim so each biome room is recognisable at a glance
	_box(Vector3(0.0, 0.05, -h + 0.2), Vector3(room_size, 0.1, 0.4), _accent, false)
	_box(Vector3(0.0, 0.05, h - 0.2), Vector3(room_size, 0.1, 0.4), _accent, false)
	# a few pillars / low cover to test line-of-sight, parries and the Boar's wall concussion
	for px: float in [-10.0, 10.0]:
		_box(Vector3(px, 2.0, 2.0), Vector3(2.0, 4.0, 2.0), _grey)
	_box(Vector3(0.0, 0.6, 8.0), Vector3(5.0, 1.2, 1.0), _grey)
	var info: Dictionary = BIOMES[clampi(biome_index, 0, BIOMES.size() - 1)]
	_label(Vector3(0.0, 7.0, h - 1.0), "TEST ROOM — " + String(info["name"]), col, 64)
	_label(Vector3(0.0, 5.5, h - 1.0), "[BACKSPACE] stop test / clear room", Color(1.0, 0.8, 0.8), 36)

func _build_pads(info: Dictionary, col: Color) -> void:
	var kinds: Array = info["kinds"] as Array
	var h: float = room_size * 0.5
	if kinds.is_empty():
		_label(Vector3(0.0, 3.0, -h + 4.0), "Mountain 3 enemies are not built yet.\nThis room will hold the Gargoyles and the Stone Archdemon.", Color(0.8, 0.8, 0.8), 36)
	var total: int = kinds.size() + 2
	var start_x: float = -float(total - 1) * 0.5 * pad_spacing
	var idx: int = 0
	for kv: Variant in kinds:
		var k: int = int(kv)
		_make_pad(Vector3(start_x + float(idx) * pad_spacing, 0.0, -h + 3.0), FoundryEnemy.KIND_NAMES[k], col, k)
		idx += 1
	_make_pad(Vector3(start_x + float(idx) * pad_spacing, 0.0, -h + 3.0), "SPAWN ALL", Color(1.0, 1.0, 0.5), -1)
	idx += 1
	_make_pad(Vector3(start_x + float(idx) * pad_spacing, 0.0, -h + 3.0), "CLEAR ROOM", Color(1.0, 0.4, 0.4), -2)

func _make_pad(pos: Vector3, text: String, col: Color, kind_id: int) -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col * 0.6
	_box(pos + Vector3(0.0, 0.05, 0.0), Vector3(3.0, 0.1, 3.0), mat, false)
	_label(pos + Vector3(0.0, 2.2, 0.0), text, col, 30)
	var area: Area3D = Area3D.new()
	area.position = pos + Vector3(0.0, 0.8, 0.0)
	area.collision_layer = 0
	area.collision_mask = 2
	var cs: CollisionShape3D = CollisionShape3D.new()
	var shp: BoxShape3D = BoxShape3D.new()
	shp.size = Vector3(2.8, 1.8, 2.8)
	cs.shape = shp
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(_on_pad.bind(kind_id))
	_pads.append(area)
	_pad_kinds.append(kind_id)

func _build_teleports(info: Dictionary, col: Color) -> void:
	var h: float = room_size * 0.5
	# return pad inside the room
	_make_tele_pad(self, Vector3(0.0, 0.0, h - 3.0), "RETURN TO GYM", Color(0.7, 0.7, 1.0), gym_return_pos)
	# entry pad in the Movement Gym, parented to the world next to the gym content
	var entry: Node3D = Node3D.new()
	entry.name = "TestRoomEntry_%d" % biome_index
	entry.position = gym_entry_pos
	_make_tele_pad(entry, Vector3.ZERO, "TEST ROOM\n" + String(info["name"]), col, global_position + Vector3(0.0, 0.5, h - 8.0))
	get_parent().add_child.call_deferred(entry)

func _make_tele_pad(parent: Node3D, local_pos: Vector3, text: String, col: Color, dest: Vector3) -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col * 0.6
	var vis: CSGBox3D = CSGBox3D.new()
	vis.size = Vector3(3.0, 0.1, 3.0)
	vis.position = local_pos + Vector3(0.0, 0.05, 0.0)
	vis.material = mat
	parent.add_child(vis)
	var l: Label3D = Label3D.new()
	l.position = local_pos + Vector3(0.0, 2.4, 0.0)
	l.text = text
	l.modulate = col
	l.font_size = 30
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.outline_size = 8
	parent.add_child(l)
	var area: Area3D = Area3D.new()
	area.position = local_pos + Vector3(0.0, 0.8, 0.0)
	area.collision_layer = 0
	area.collision_mask = 2
	var cs: CollisionShape3D = CollisionShape3D.new()
	var shp: BoxShape3D = BoxShape3D.new()
	shp.size = Vector3(2.8, 1.8, 2.8)
	cs.shape = shp
	area.add_child(cs)
	parent.add_child(area)
	area.body_entered.connect(_on_teleport.bind(dest))

func _on_teleport(body: Node3D, dest: Vector3) -> void:
	var p: PlayerController = body as PlayerController
	if p == null or not p.is_multiplayer_authority():
		return
	p.global_position = dest
	p.velocity = Vector3.ZERO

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
	var pos: Vector3 = global_position + Vector3(cos(ang) * 3.0, 0.05, -2.0 + sin(ang) * 3.0)
	if k >= FoundryEnemy.Kind.HAWK and k != FoundryEnemy.Kind.FABRICATOR:
		pos.y += 2.0
	if multiplayer.has_multiplayer_peer():
		_spawn_rpc.rpc(k, nm, pos)
	else:
		_spawn_rpc(k, nm, pos)

@rpc("authority", "call_local", "reliable")
func _spawn_rpc(k: int, nm: String, pos: Vector3) -> void:
	var e: FoundryEnemy = CanopyEnemy.new() if k >= FoundryEnemy.Kind.STAG else FoundryEnemy.new()
	e.name = nm
	e.configure(k, 1.0, 1.0)
	e.position = pos - global_position
	enemies.add_child(e)

## Called by boss summons (Weaver sappers / Fabricator prints).
func spawn_adds(k: int, count: int, near: Vector3) -> void:
	if not _is_server_or_solo():
		return
	for i: int in range(count):
		_seq += 1
		var nm: String = "R%d" % _seq
		var ang: float = randf() * TAU
		var pos: Vector3 = near + Vector3(cos(ang), 0.0, sin(ang)) * 4.0
		pos.y = global_position.y + 0.05
		if multiplayer.has_multiplayer_peer():
			_spawn_rpc.rpc(k, nm, pos)
		else:
			_spawn_rpc(k, nm, pos)

func clear_room() -> void:
	if not _is_server_or_solo():
		return
	for c: Node in enemies.get_children():
		var e: FoundryEnemy = c as FoundryEnemy
		if e != null and not e.is_dead():
			e.take_damage(1.0e9, Vector3.ZERO, false, 0.0, Vector3.ZERO, 0)
		elif c is ResinSnare or c is WaxSlick or c is EnemyOrb:
			c.queue_free()
	_live.clear()
