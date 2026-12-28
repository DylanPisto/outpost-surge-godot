class_name FoundryRunManager
extends Node3D
## Server-authoritative manager for the procedural Slay-the-Spire Electric Tallow Foundry dungeon.
## Chains physical 3D Foundry lanes end-to-end along -Z from Floor 0 Entry Airlock down to Floor 6 Candle-Weaver Boss.

const DUNGEON_ORIGIN: Vector3 = Vector3(0.0, 0.0, -140.0)
const GYM_PORTAL_POS: Vector3 = Vector3(-20.0, 0.0, -28.0)
const GYM_RETURN_POS: Vector3 = Vector3(0.0, 0.3, 6.0)

const STARTING_SCRAP: int = 40
const SHOP_REROLL_COST: int = 25

const BOON_POOL: Array[Dictionary] = [
	{"kind": "damage", "title": "OVERCLOCKED BARRELS", "desc": "+20% WEAPON DMG", "color": Color(1.0, 0.48, 0.14)},
	{"kind": "speed_stamina", "title": "TESLA THRUSTERS", "desc": "+12% SPEED & +1 STAMINA", "color": Color(0.14, 0.92, 1.0)},
	{"kind": "plating", "title": "REINFORCED PLATING", "desc": "+40 MAX HP & HEAL", "color": Color(0.95, 0.80, 0.22)},
	{"kind": "coolant", "title": "COOLANT FLUSH", "desc": "HEAL 65% + 60 SHIELD", "color": Color(0.22, 0.96, 0.56)},
	{"kind": "overcharge", "title": "CAPACITOR OVERCHARGE", "desc": "+15% DMG & +8% SPEED", "color": Color(0.74, 0.38, 1.0)},
]

const SHOP_CATALOG: Array[Dictionary] = [
	{"kind": "damage", "title": "VOLT OVERCLOCK", "desc": "+20% WEAPON DMG", "cost": 50, "color": Color(1.0, 0.48, 0.14)},
	{"kind": "speed_stamina", "title": "KINETIC SERVOS", "desc": "+12% SPEED & +1 STAMINA", "cost": 55, "color": Color(0.14, 0.92, 1.0)},
	{"kind": "plating", "title": "TITANIUM PLATING", "desc": "+40 MAX HP & HEAL", "cost": 45, "color": Color(0.95, 0.80, 0.22)},
	{"kind": "coolant", "title": "COOLANT CANISTER", "desc": "HEAL 65% + 60 SHIELD", "cost": 30, "color": Color(0.22, 0.96, 0.56)},
	{"kind": "overcharge", "title": "SUPERCAPACITOR CORE", "desc": "+15% DMG & +8% SPEED", "cost": 65, "color": Color(0.95, 0.42, 0.98)},
]

var run_active: bool = false
var run_seed: int = 0
var run_scrap: int = 0
var graph: FoundryRouteGraph = null
var current_node_id: int = 0
var visited_ids: Array[int] = []
var room_cleared: bool = false
var boss_defeated: bool = false
var active_boons: Array[String] = []

var _builder: FoundryRoomBuilder = null
var _hud: FoundryMapHud = null
var _rooms_container: Node3D = null
var _enemies_container: Node3D = null
var _boons_container: Node3D = null

var _built_rooms: Array[Node3D] = []
var _current_room: Dictionary = {}
var _current_room_z: float = -140.0
var _enemy_seq: int = 0
var _spawning: bool = false
var _transition_lock: float = 0.0
var _boon_claimed_this_room: bool = false
var _last_alive_count: int = -1
var _shop_slots: Array[Dictionary] = []
var _shop_reroll_seq: int = 0
var _shop_buy_cd: float = 0.0
var _molten_tick_cd: Dictionary = {} # peer_id -> cooldown

func _ready() -> void:
	add_to_group("foundry_run_manager")
	_builder = FoundryRoomBuilder.new()

	_rooms_container = Node3D.new()
	_rooms_container.name = "FoundryRooms"
	add_child(_rooms_container)

	_enemies_container = Node3D.new()
	_enemies_container.name = "FoundryEnemies"
	add_child(_enemies_container)

	_boons_container = Node3D.new()
	_boons_container.name = "FoundryBoons"
	add_child(_boons_container)

	_hud = FoundryMapHud.new()
	_hud.name = "FoundryMapHud"
	add_child(_hud)

	_build_gym_entry_portal()

func _is_server_or_solo() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()

func _build_gym_entry_portal() -> void:
	var portal_root: Node3D = Node3D.new()
	portal_root.name = "GymFoundryPortal"
	portal_root.position = GYM_PORTAL_POS
	add_child(portal_root)

	var mat_steel: StandardMaterial3D = StandardMaterial3D.new()
	mat_steel.albedo_color = Color(0.18, 0.21, 0.26)
	mat_steel.metallic = 0.65
	mat_steel.roughness = 0.42

	var mat_cyan: StandardMaterial3D = StandardMaterial3D.new()
	mat_cyan.albedo_color = Color(0.12, 0.92, 1.0)
	mat_cyan.emission_enabled = true
	mat_cyan.emission = Color(0.10, 0.88, 1.0)
	mat_cyan.emission_energy_multiplier = 2.6

	var mat_amber: StandardMaterial3D = StandardMaterial3D.new()
	mat_amber.albedo_color = Color(1.0, 0.56, 0.12)
	mat_amber.emission_enabled = true
	mat_amber.emission = Color(1.0, 0.52, 0.10)
	mat_amber.emission_energy_multiplier = 2.2

	# Cyberpunk Foundry Portal Archway in the Movement Gym
	var pad_vis: CSGBox3D = CSGBox3D.new()
	pad_vis.size = Vector3(5.0, 0.10, 4.4)
	pad_vis.position = Vector3(0.0, 0.05, 0.0)
	pad_vis.material = mat_cyan
	portal_root.add_child(pad_vis)

	for sx: float in [-2.6, 2.6]:
		var pil: CSGBox3D = CSGBox3D.new()
		pil.use_collision = true
		pil.size = Vector3(0.7, 5.0, 0.9)
		pil.position = Vector3(sx, 2.5, -1.6)
		pil.material = mat_steel
		portal_root.add_child(pil)

	var lintel: CSGBox3D = CSGBox3D.new()
	lintel.use_collision = true
	lintel.size = Vector3(6.2, 0.75, 1.0)
	lintel.position = Vector3(0.0, 5.2, -1.6)
	lintel.material = mat_amber
	portal_root.add_child(lintel)

	var area: Area3D = Area3D.new()
	area.name = "FoundryStartPad"
	area.position = Vector3(0.0, 1.4, 0.0)
	area.collision_mask = 2
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(4.6, 2.8, 4.0)
	cs.shape = sh
	area.add_child(cs)
	area.body_entered.connect(_on_gym_portal_entered)
	portal_root.add_child(area)

	var lbl: Label3D = Label3D.new()
	lbl.text = "ENTER ELECTRIC FOUNDRY\nPROCEDURAL SLAY-THE-SPIRE RUN -> BOSS\n[STEP ON PAD TO DEPLOY]"
	lbl.position = Vector3(0.0, 6.4, -1.4)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 40
	lbl.modulate = Color(0.26, 0.94, 1.0)
	portal_root.add_child(lbl)

func _on_gym_portal_entered(body: Node3D) -> void:
	if not _is_server_or_solo() or run_active or _transition_lock > 0.0:
		return
	if body is PlayerController:
		var seed_val: int = int(Time.get_ticks_usec() % 899999) + 100000
		start_run(seed_val)

func _unhandled_input(event: InputEvent) -> void:
	var k: InputEventKey = event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_M and run_active and _hud != null:
		_hud.toggle_map()
	elif k.keycode == KEY_BACKSPACE and run_active:
		if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
			_request_stop_run_rpc.rpc_id(1)
		else:
			stop_run(true)

@rpc("any_peer", "call_remote", "reliable")
func _request_stop_run_rpc() -> void:
	if _is_server_or_solo() and run_active:
		stop_run(true)

func start_run(seed_val: int = 0) -> void:
	if not _is_server_or_solo():
		return
	var final_seed: int = seed_val if seed_val != 0 else (int(Time.get_ticks_usec() % 899999) + 100000)
	if run_active:
		stop_run(false)
	if multiplayer.has_multiplayer_peer():
		_client_start_run_rpc.rpc(final_seed)
	else:
		_client_start_run_rpc(final_seed)

@rpc("authority", "call_local", "reliable")
func _client_start_run_rpc(seed_val: int) -> void:
	_clear_dungeon_nodes()
	run_active = true
	run_seed = seed_val
	run_scrap = STARTING_SCRAP
	boss_defeated = false
	active_boons.clear()
	visited_ids.clear()
	_shop_slots.clear()
	_shop_reroll_seq = 0
	_molten_tick_cd.clear()
	graph = FoundryRouteGraph.generate(seed_val)
	current_node_id = graph.start_id
	visited_ids.append(current_node_id)
	_current_room_z = DUNGEON_ORIGIN.z
	_transition_lock = 0.6

	# Build Floor 0 Airlock Hub
	_build_and_mount_node(current_node_id, _current_room_z, false)

	# Reset run boons & deploy players into Floor 0 Entry Airlock facing the first branching gates (-Z)
	if _is_server_or_solo():
		var spawn_world: Vector3 = Vector3(0.0, 0.35, _current_room_z - 3.2)
		var slot: int = 0
		for p: PlayerController in _all_players():
			p.reset_run_boons()
			var off: Vector3 = Vector3(float(slot - 1) * 1.8 if slot > 0 else 0.0, 0.0, 0.0)
			p.teleport_to_dungeon_point(spawn_world + off, 0.0)
			slot += 1
		_mark_room_cleared(false)
	_sync_hud()

func stop_run(return_players_to_gym: bool = true) -> void:
	if not _is_server_or_solo():
		return
	if multiplayer.has_multiplayer_peer():
		_client_stop_run_rpc.rpc(return_players_to_gym)
	else:
		_client_stop_run_rpc(return_players_to_gym)

@rpc("authority", "call_local", "reliable")
func _client_stop_run_rpc(return_players_to_gym: bool) -> void:
	run_active = false
	run_scrap = 0
	room_cleared = false
	boss_defeated = false
	_spawning = false
	_shop_slots.clear()
	active_boons.clear()
	_transition_lock = 0.8
	_clear_dungeon_nodes()
	if _is_server_or_solo():
		var idx: int = 0
		for p: PlayerController in _all_players():
			p.reset_run_boons()
			if return_players_to_gym:
				p.teleport_to_dungeon_point(GYM_RETURN_POS + Vector3(float(idx) * 2.0, 0.0, 0.0), 0.0)
			idx += 1
	_sync_hud()

func advance_to_node(target_id: int) -> void:
	if not _is_server_or_solo() or not run_active or not room_cleared:
		return
	var allowed: Array[int] = graph.get_exits(current_node_id)
	if not (target_id in allowed):
		return
	if multiplayer.has_multiplayer_peer():
		_client_advance_node_rpc.rpc(target_id)
	else:
		_client_advance_node_rpc(target_id)

@rpc("authority", "call_local", "reliable")
func _client_advance_node_rpc(target_id: int) -> void:
	if not run_active or graph == null:
		return
	_transition_lock = 0.65
	_boon_claimed_this_room = false
	_clear_boon_pedestals()
	_clear_active_enemies()

	var prev_len: float = float(_current_room.get("length", 24.0))
	var next_z: float = _current_room_z - prev_len - FoundryRoomBuilder.CONNECTOR_LEN

	# Open the chosen exit gate barrier in the previous room for clean visual continuity
	for g_v: Variant in (_current_room.get("exit_gates", []) as Array):
		var gdict: Dictionary = g_v as Dictionary
		if int(gdict["target_id"]) == target_id:
			var b: CSGBox3D = gdict["barrier"] as CSGBox3D
			if b != null:
				b.visible = false
				b.use_collision = false

	current_node_id = target_id
	if not (current_node_id in visited_ids):
		visited_ids.append(current_node_id)
	_current_room_z = next_z
	room_cleared = false

	# Build next physical lane directly ahead connected by its 10m Airlock Connector Tunnel
	_build_and_mount_node(current_node_id, _current_room_z, true)

	# Keep at most 2 physical rooms mounted (current + immediate previous) so physics stays ultra-fast
	while _built_rooms.size() > 2:
		var oldest: Node3D = _built_rooms.pop_front() as Node3D
		if oldest != null and is_instance_valid(oldest):
			oldest.queue_free()

	# Deploy players cleanly INSIDE the new room entrance (past the EntrySealDoor at local Z=+0.35)
	if _is_server_or_solo():
		var local_sp: Vector3 = _current_room.get("spawn_point", Vector3(0.0, 0.35, -3.2)) as Vector3
		var room_entry: Vector3 = Vector3(local_sp.x, maxf(0.35, local_sp.y), _current_room_z + local_sp.z)
		var slot: int = 0
		for p: PlayerController in _all_players():
			var off: Vector3 = Vector3(float(slot - 1) * 1.4 if slot > 0 else 0.0, 0.0, -float(slot) * 0.6)
			p.teleport_to_dungeon_point(room_entry + off, 0.0)
			slot += 1
		_begin_room_encounter(graph.get_node_data(current_node_id))
	_sync_hud()

func _build_and_mount_node(nid: int, anchor_z: float, include_connector: bool) -> void:
	var nd: Dictionary = graph.get_node_data(nid)
	var next_list: Array[Dictionary] = []
	for eid: int in graph.get_exits(nid):
		next_list.append(graph.get_node_data(eid))

	var room_desc: Dictionary = _builder.build_room(nd, next_list, include_connector)
	var root_node: Node3D = room_desc["root"] as Node3D
	root_node.position = Vector3(0.0, 0.0, anchor_z)
	_rooms_container.add_child(root_node)
	_built_rooms.append(root_node)
	_current_room = room_desc

	# Connect exit gate triggers
	for g_v: Variant in (room_desc["exit_gates"] as Array):
		var gdict: Dictionary = g_v as Dictionary
		var area: Area3D = gdict["area"] as Area3D
		var tid: int = int(gdict["target_id"])
		area.body_entered.connect(_on_exit_gate_entered.bind(tid))

	# Connect Coolant Repair Bay pad if present
	var rest_pad: Area3D = room_desc.get("rest_pad", null) as Area3D
	if rest_pad != null:
		rest_pad.body_entered.connect(_on_rest_pad_entered)

func _on_exit_gate_entered(body: Node3D, target_id: int) -> void:
	if not _is_server_or_solo() or not run_active or not room_cleared or _transition_lock > 0.0:
		return
	if body is PlayerController:
		advance_to_node(target_id)

func _on_rest_pad_entered(body: Node3D) -> void:
	if not _is_server_or_solo() or not run_active:
		return
	var p: PlayerController = body as PlayerController
	if p == null:
		return
	if p.hp < p.max_hp - 1.0 or p.overshield < 55.0:
		p.apply_run_boon("coolant", "COOLANT BAY FULL REPAIR")

@rpc("authority", "call_local", "reliable")
func _client_seal_entry_door_rpc(sealed: bool) -> void:
	var entry_door: CSGBox3D = _current_room.get("entry_door", null) as CSGBox3D
	if entry_door != null:
		entry_door.visible = sealed
		entry_door.use_collision = sealed

func _begin_room_encounter(nd: Dictionary) -> void:
	var ntype: int = int(nd["type"])
	var fl: int = int(nd["floor"])
	_last_alive_count = -1
	_shop_slots.clear()
	_shop_reroll_seq = 0
	if ntype == FoundryRouteGraph.NodeType.START:
		_mark_room_cleared(false)
		return
	if ntype == FoundryRouteGraph.NodeType.SHOP:
		_mark_room_cleared(false)
		_spawn_shop_kiosks_synced(0)
		return
	if ntype == FoundryRouteGraph.NodeType.TREASURE:
		_grant_scrap(75)
		_mark_room_cleared(true)
		return
	if ntype == FoundryRouteGraph.NodeType.REST:
		_mark_room_cleared(true)
		return

	# Seal entry airlock once combat begins (replicated to all clients)
	if multiplayer.has_multiplayer_peer():
		_client_seal_entry_door_rpc.rpc(true)
	else:
		_client_seal_entry_door_rpc(true)

	var squad: Array[int] = _build_foundry_squad(ntype, fl)
	var player_mult: float = 1.0 + 0.50 * float(maxi(0, _all_players().size() - 1))
	var hp_scale: float = (1.0 + 0.14 * float(fl - 1) + (0.35 if ntype == FoundryRouteGraph.NodeType.ELITE else 0.0)) * player_mult
	var dmg_scale: float = 1.0 + 0.08 * float(fl - 1)

	_spawning = true
	var ground_pts: Array = _current_room.get("enemy_spawns", []) as Array
	var perch_pts: Array = _current_room.get("perch_spawns", []) as Array
	var boss_pt: Vector3 = _current_room.get("boss_spawn", Vector3(0.0, 0.2, -26.0)) as Vector3
	var g_idx: int = 0
	var p_idx: int = 0

	for kind: int in squad:
		var local_p: Vector3 = Vector3(0.0, 0.2, -18.0)
		if kind == FoundryEnemy.Kind.WEAVER:
			local_p = boss_pt
		elif kind == FoundryEnemy.Kind.ARCHER and not perch_pts.is_empty():
			local_p = perch_pts[p_idx % perch_pts.size()] as Vector3
			p_idx += 1
		elif not ground_pts.is_empty():
			local_p = ground_pts[g_idx % ground_pts.size()] as Vector3
			g_idx += 1
		var world_p: Vector3 = Vector3(local_p.x, local_p.y + 0.05, _current_room_z + local_p.z)
		_spawn_foundry_enemy(kind, world_p, hp_scale, dmg_scale)
	_spawning = false
	_last_alive_count = alive_enemies().size()
	_sync_hud()

func _build_foundry_squad(ntype: int, fl: int) -> Array[int]:
	var A: int = FoundryEnemy.Kind.ARCHER
	var S: int = FoundryEnemy.Kind.SAPPER
	var M: int = FoundryEnemy.Kind.MEDIC
	var B: int = FoundryEnemy.Kind.BRUTE
	var W: int = FoundryEnemy.Kind.WEAVER
	var out: Array[int] = []
	match ntype:
		FoundryRouteGraph.NodeType.PARKOUR:
			out.assign([A, A, S] if fl <= 2 else [A, A, S, S])
		FoundryRouteGraph.NodeType.ELITE:
			out.assign([B, M, A, A, S, S])
		FoundryRouteGraph.NodeType.BOSS:
			out.assign([W, A, S])
		_:
			if fl <= 1:
				out.assign([A, A, S])
			elif fl == 2:
				out.assign([A, A, S, S])
			elif fl == 3:
				out.assign([B, M, A, S])
			else:
				out.assign([B, M, A, A, S])
	return out

func _spawn_foundry_enemy(kind: int, world_pos: Vector3, hp_scale: float, dmg_scale: float) -> void:
	_enemy_seq += 1
	var nm: String = "FE_%d" % _enemy_seq
	if multiplayer.has_multiplayer_peer():
		_client_spawn_enemy_rpc.rpc(kind, nm, world_pos, hp_scale, dmg_scale)
	else:
		_client_spawn_enemy_rpc(kind, nm, world_pos, hp_scale, dmg_scale)

@rpc("authority", "call_local", "reliable")
func _client_spawn_enemy_rpc(kind: int, nm: String, world_pos: Vector3, hp_scale: float, dmg_scale: float) -> void:
	var e: FoundryEnemy = FoundryEnemy.new()
	e.name = nm
	e.configure(kind, hp_scale, dmg_scale)
	e.position = world_pos
	_enemies_container.add_child(e)

func spawn_adds(kind: int, count: int, near: Vector3) -> void:
	if not _is_server_or_solo() or not run_active:
		return
	var live_adds: int = 0
	for e: FoundryEnemy in alive_enemies():
		if not e.is_boss():
			live_adds += 1
	var allow: int = mini(count, maxi(0, 4 - live_adds))
	if allow <= 0:
		return
	var rw: float = float(_current_room.get("width", 36.0))
	var rl: float = float(_current_room.get("length", 40.0))
	var half_x: float = maxf(4.0, rw * 0.5 - 2.8)
	var min_z: float = _current_room_z - rl + 5.0
	var max_z: float = _current_room_z - 5.5
	var is_boss_room: bool = graph != null and int(graph.get_node_data(current_node_id).get("type", -1)) == FoundryRouteGraph.NodeType.BOSS
	var dais_front_z: float = _current_room_z - rl + 17.5
	for i: int in range(allow):
		var target_pos: Vector3 = near
		if count > 1:
			var ang: float = TAU * float(i) / float(allow) + randf() * 0.35
			target_pos = near + Vector3(cos(ang), 0.0, sin(ang)) * 6.0
		# Clamp dynamically inside current procedural Foundry room interior
		var clamped_x: float = clampf(target_pos.x, -half_x, half_x)
		var clamped_z: float = clampf(target_pos.z, min_z, max_z)
		var spawn_y: float = 0.12
		# Keep Boss room adds clear of the solid 1.5m Crucible Dais footprint
		if is_boss_room and clamped_z < dais_front_z and absf(clamped_x) < 9.8:
			clamped_z = minf(max_z, dais_front_z + 1.5)
		target_pos = Vector3(clamped_x, spawn_y, clamped_z)
		_spawn_foundry_enemy(kind, target_pos, 0.65, 1.15)

func alive_enemies() -> Array[FoundryEnemy]:
	var out: Array[FoundryEnemy] = []
	for c: Node in _enemies_container.get_children():
		var e: FoundryEnemy = c as FoundryEnemy
		if e != null and not e.is_dead():
			out.append(e)
	return out

func _physics_process(delta: float) -> void:
	if _transition_lock > 0.0:
		_transition_lock = maxf(0.0, _transition_lock - delta)
	if _shop_buy_cd > 0.0:
		_shop_buy_cd = maxf(0.0, _shop_buy_cd - delta)
	if not run_active or not _is_server_or_solo():
		return

	# Molten smelting channel hazard tick
	_tick_molten_hazards(delta)

	# Live enemy count HUD refresh + kill Scrap + room clear check
	var alive_n: int = alive_enemies().size()
	if not room_cleared and not _spawning:
		if _last_alive_count >= 0 and alive_n < _last_alive_count:
			_grant_scrap((_last_alive_count - alive_n) * 15)
		if alive_n != _last_alive_count:
			_last_alive_count = alive_n
			_sync_hud()
		if alive_n == 0:
			var nd: Dictionary = graph.get_node_data(current_node_id)
			var ntype: int = int(nd.get("type", 0))
			if ntype == FoundryRouteGraph.NodeType.BOSS:
				boss_defeated = true
				_mark_room_cleared(false)
				_spawn_boss_victory_portals()
			else:
				var clear_bonus: int = 80 if ntype == FoundryRouteGraph.NodeType.ELITE else (50 if ntype == FoundryRouteGraph.NodeType.PARKOUR else 40)
				_grant_scrap(clear_bonus)
				_mark_room_cleared(true)

func _grant_scrap(amount: int) -> void:
	if not _is_server_or_solo() or amount == 0:
		return
	var next_scrap: int = maxi(0, run_scrap + amount)
	if multiplayer.has_multiplayer_peer():
		_client_set_scrap_rpc.rpc(next_scrap)
	else:
		_client_set_scrap_rpc(next_scrap)

@rpc("authority", "call_local", "reliable")
func _client_set_scrap_rpc(val: int) -> void:
	run_scrap = maxi(0, val)
	_sync_hud()

func _tick_molten_hazards(delta: float) -> void:
	for k: Variant in _molten_tick_cd.keys():
		_molten_tick_cd[k] = maxf(0.0, float(_molten_tick_cd[k]) - delta)
	var hazards: Array = _current_room.get("molten_hazards", []) as Array
	for h_v: Variant in hazards:
		var area: Area3D = h_v as Area3D
		if area == null or not is_instance_valid(area):
			continue
		for b: Node3D in area.get_overlapping_bodies():
			var p: PlayerController = b as PlayerController
			if p == null:
				continue
			var pid: int = p.get_instance_id()
			if float(_molten_tick_cd.get(pid, 0.0)) <= 0.0:
				_molten_tick_cd[pid] = 0.65
				p.receive_hit(8.0, null, p.global_position, false, true)

func _mark_room_cleared(spawn_boons: bool) -> void:
	if multiplayer.has_multiplayer_peer():
		_client_mark_cleared_rpc.rpc(spawn_boons)
	else:
		_client_mark_cleared_rpc(spawn_boons)

@rpc("authority", "call_local", "reliable")
func _client_mark_cleared_rpc(spawn_boons: bool) -> void:
	room_cleared = true
	# Unlock all branching exit gates with color-coded glow + clear signage
	for g_v: Variant in (_current_room.get("exit_gates", []) as Array):
		var gdict: Dictionary = g_v as Dictionary
		var nd: Dictionary = gdict["node_data"] as Dictionary
		var barrier: CSGBox3D = gdict["barrier"] as CSGBox3D
		var lbl: Label3D = gdict["label"] as Label3D
		if barrier != null:
			barrier.use_collision = false
			barrier.material = gdict["open_mat"] as Material
		if lbl != null:
			lbl.text = "[OPEN — WALK THROUGH]\nNEXT: %s\n%s" % [FoundryRouteGraph.type_label(int(nd["type"])), str(nd["subtitle"])]
	if spawn_boons and not _boon_claimed_this_room:
		_spawn_boon_pedestals()
	_sync_hud()

func _spawn_shop_kiosks_synced(reroll_idx: int) -> void:
	if multiplayer.has_multiplayer_peer():
		_client_spawn_shop_kiosks_rpc.rpc(reroll_idx)
	else:
		_client_spawn_shop_kiosks_rpc(reroll_idx)

@rpc("authority", "call_local", "reliable")
func _client_spawn_shop_kiosks_rpc(reroll_idx: int) -> void:
	_clear_boon_pedestals()
	_shop_slots.clear()
	_shop_reroll_seq = reroll_idx
	var anchors: Array = _current_room.get("shop_anchors", []) as Array
	if anchors.is_empty():
		return

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = run_seed + current_node_id * 173 + reroll_idx * 997
	var pool: Array[Dictionary] = SHOP_CATALOG.duplicate()
	var picks: Array[Dictionary] = []
	for _i: int in range(mini(anchors.size(), pool.size())):
		var idx: int = rng.randi_range(0, pool.size() - 1)
		picks.append(pool[idx])
		pool.remove_at(idx)

	for i: int in range(picks.size()):
		var item: Dictionary = picks[i]
		var loc: Vector3 = anchors[i] as Vector3
		var wpos: Vector3 = Vector3(loc.x, loc.y, _current_room_z + loc.z)
		var col: Color = item["color"] as Color
		var cost: int = int(item["cost"])

		var ped: Node3D = Node3D.new()
		ped.name = "ShopKiosk_%d" % i
		ped.position = wpos
		_boons_container.add_child(ped)

		var mat_glow: StandardMaterial3D = StandardMaterial3D.new()
		mat_glow.albedo_color = col
		mat_glow.emission_enabled = true
		mat_glow.emission = col
		mat_glow.emission_energy_multiplier = 2.4

		var base_box: CSGBox3D = CSGBox3D.new()
		base_box.size = Vector3(2.2, 0.16, 2.2)
		base_box.position = Vector3(0.0, 0.08, 0.0)
		base_box.material = mat_glow
		ped.add_child(base_box)

		var holo: CSGBox3D = CSGBox3D.new()
		holo.size = Vector3(0.8, 0.8, 0.8)
		holo.position = Vector3(0.0, 1.35, 0.0)
		holo.rotation_degrees = Vector3(22.0, 45.0, 22.0)
		holo.material = mat_glow
		ped.add_child(holo)

		var lbl: Label3D = Label3D.new()
		lbl.text = "%s\n%s\n[%d SCRAP — STEP TO BUY]" % [str(item["title"]), str(item["desc"]), cost]
		lbl.position = Vector3(0.0, 2.6, 0.0)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 28
		lbl.modulate = col
		ped.add_child(lbl)

		var area: Area3D = Area3D.new()
		area.position = Vector3(0.0, 1.1, 0.0)
		area.collision_mask = 2
		var cs: CollisionShape3D = CollisionShape3D.new()
		var sh: BoxShape3D = BoxShape3D.new()
		sh.size = Vector3(2.2, 2.2, 2.2)
		cs.shape = sh
		area.add_child(cs)
		area.body_entered.connect(_on_shop_slot_entered.bind(i))
		ped.add_child(area)

		_shop_slots.append({
			"kind": str(item["kind"]),
			"title": str(item["title"]),
			"desc": str(item["desc"]),
			"cost": cost,
			"sold": false,
			"holo": holo,
			"label": lbl,
		})

	# Re-Roll Stock Terminal on right flank of the Safe Bay
	var reroll_loc: Vector3 = _current_room.get("reroll_anchor", Vector3.ZERO) as Vector3
	if reroll_loc != Vector3.ZERO:
		var rpos: Vector3 = Vector3(reroll_loc.x, reroll_loc.y, _current_room_z + reroll_loc.z)
		var rnode: Node3D = Node3D.new()
		rnode.name = "ShopRerollTerminal"
		rnode.position = rpos
		_boons_container.add_child(rnode)

		var rmat: StandardMaterial3D = StandardMaterial3D.new()
		rmat.albedo_color = Color(0.95, 0.42, 0.98)
		rmat.emission_enabled = true
		rmat.emission = Color(0.95, 0.42, 0.98)
		rmat.emission_energy_multiplier = 2.4

		var rbase: CSGBox3D = CSGBox3D.new()
		rbase.size = Vector3(2.4, 0.16, 2.4)
		rbase.position = Vector3(0.0, 0.08, 0.0)
		rbase.material = rmat
		rnode.add_child(rbase)

		var rlbl: Label3D = Label3D.new()
		rlbl.text = "RE-ROLL SHOP STOCK\n[%d SCRAP — STEP TO REFRESH]" % SHOP_REROLL_COST
		rlbl.position = Vector3(0.0, 2.3, 0.0)
		rlbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rlbl.font_size = 28
		rlbl.modulate = Color(0.98, 0.56, 1.0)
		rnode.add_child(rlbl)

		var rarea: Area3D = Area3D.new()
		rarea.position = Vector3(0.0, 1.1, 0.0)
		rarea.collision_mask = 2
		var rcs: CollisionShape3D = CollisionShape3D.new()
		var rsh: BoxShape3D = BoxShape3D.new()
		rsh.size = Vector3(2.4, 2.2, 2.4)
		rcs.shape = rsh
		rarea.add_child(rcs)
		rarea.body_entered.connect(_on_shop_reroll_entered)
		rnode.add_child(rarea)

func _on_shop_slot_entered(body: Node3D, slot_idx: int) -> void:
	if not _is_server_or_solo() or _shop_buy_cd > 0.0:
		return
	if not (body is PlayerController):
		return
	buy_shop_slot(slot_idx)

func buy_shop_slot(slot_idx: int) -> bool:
	if not _is_server_or_solo() or slot_idx < 0 or slot_idx >= _shop_slots.size():
		return false
	var slot: Dictionary = _shop_slots[slot_idx]
	if bool(slot.get("sold", false)):
		return false
	var cost: int = int(slot.get("cost", 50))
	if run_scrap < cost:
		for p: PlayerController in _all_players():
			if p.is_multiplayer_authority():
				p._trigger_callout("NEED %d SCRAP (HAVE %d)" % [cost, run_scrap])
		return false
	_shop_buy_cd = 0.45
	_grant_scrap(-cost)
	var summary: String = "%s (%s)" % [str(slot["title"]), str(slot["desc"])]
	for p: PlayerController in _all_players():
		p.apply_run_boon(str(slot["kind"]), summary)
	if multiplayer.has_multiplayer_peer():
		_client_shop_slot_sold_rpc.rpc(slot_idx, summary)
	else:
		_client_shop_slot_sold_rpc(slot_idx, summary)
	return true

@rpc("authority", "call_local", "reliable")
func _client_shop_slot_sold_rpc(slot_idx: int, summary: String) -> void:
	if slot_idx >= 0 and slot_idx < _shop_slots.size():
		var slot: Dictionary = _shop_slots[slot_idx]
		slot["sold"] = true
		var holo: Node3D = slot.get("holo", null) as Node3D
		if holo != null and is_instance_valid(holo):
			holo.visible = false
		var lbl: Label3D = slot.get("label", null) as Label3D
		if lbl != null and is_instance_valid(lbl):
			lbl.text = "%s\n[SOLD OUT]" % str(slot["title"])
			lbl.modulate = Color(0.50, 0.54, 0.60)
	active_boons.append(summary)
	_sync_hud()

func _on_shop_reroll_entered(body: Node3D) -> void:
	if not _is_server_or_solo() or _shop_buy_cd > 0.0:
		return
	if not (body is PlayerController):
		return
	reroll_shop()

func reroll_shop() -> bool:
	if not _is_server_or_solo() or _shop_slots.is_empty():
		return false
	if run_scrap < SHOP_REROLL_COST:
		for p: PlayerController in _all_players():
			if p.is_multiplayer_authority():
				p._trigger_callout("NEED %d SCRAP TO RE-ROLL" % SHOP_REROLL_COST)
		return false
	_shop_buy_cd = 0.55
	_grant_scrap(-SHOP_REROLL_COST)
	_spawn_shop_kiosks_synced(_shop_reroll_seq + 1)
	return true

func _spawn_boon_pedestals() -> void:
	_clear_boon_pedestals()
	var anchors: Array = _current_room.get("boon_anchors", []) as Array
	if anchors.is_empty():
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = run_seed + current_node_id * 97
	var pool: Array[Dictionary] = BOON_POOL.duplicate()
	var picks: Array[Dictionary] = []
	for _i: int in range(mini(3, pool.size())):
		var idx: int = rng.randi_range(0, pool.size() - 1)
		picks.append(pool[idx])
		pool.remove_at(idx)

	for i: int in range(mini(picks.size(), anchors.size())):
		var b: Dictionary = picks[i]
		var loc: Vector3 = anchors[i] as Vector3
		var wpos: Vector3 = Vector3(loc.x, loc.y, _current_room_z + loc.z)
		var col: Color = b["color"] as Color

		var ped: Node3D = Node3D.new()
		ped.name = "BoonPedestal_%d" % i
		ped.position = wpos
		_boons_container.add_child(ped)

		var mat_glow: StandardMaterial3D = StandardMaterial3D.new()
		mat_glow.albedo_color = col
		mat_glow.emission_enabled = true
		mat_glow.emission = col
		mat_glow.emission_energy_multiplier = 2.6

		var base_box: CSGBox3D = CSGBox3D.new()
		base_box.size = Vector3(2.2, 0.14, 2.2)
		base_box.position = Vector3(0.0, 0.07, 0.0)
		base_box.material = mat_glow
		ped.add_child(base_box)

		var orb: CSGBox3D = CSGBox3D.new()
		orb.size = Vector3(0.75, 0.75, 0.75)
		orb.position = Vector3(0.0, 1.35, 0.0)
		orb.rotation_degrees = Vector3(25.0, 45.0, 25.0)
		orb.material = mat_glow
		ped.add_child(orb)

		var lbl: Label3D = Label3D.new()
		lbl.text = "%s\n%s\n[STEP TO CLAIM]" % [str(b["title"]), str(b["desc"])]
		lbl.position = Vector3(0.0, 2.55, 0.0)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 30
		lbl.modulate = col
		ped.add_child(lbl)

		var area: Area3D = Area3D.new()
		area.position = Vector3(0.0, 1.1, 0.0)
		area.collision_mask = 2
		var cs: CollisionShape3D = CollisionShape3D.new()
		var sh: BoxShape3D = BoxShape3D.new()
		sh.size = Vector3(2.2, 2.2, 2.2)
		cs.shape = sh
		area.add_child(cs)
		area.body_entered.connect(_on_boon_entered.bind(str(b["kind"]), str(b["title"]) + " (" + str(b["desc"]) + ")"))
		ped.add_child(area)

func _on_boon_entered(body: Node3D, kind: String, summary: String) -> void:
	if not _is_server_or_solo() or _boon_claimed_this_room:
		return
	if not (body is PlayerController):
		return
	claim_boon(kind, summary)

func claim_boon(kind: String, summary: String) -> void:
	if not _is_server_or_solo() or _boon_claimed_this_room:
		return
	_boon_claimed_this_room = true
	for p: PlayerController in _all_players():
		p.apply_run_boon(kind, summary)
	if multiplayer.has_multiplayer_peer():
		_client_boon_claimed_rpc.rpc(summary)
	else:
		_client_boon_claimed_rpc(summary)

@rpc("authority", "call_local", "reliable")
func _client_boon_claimed_rpc(summary: String) -> void:
	_boon_claimed_this_room = true
	active_boons.append(summary)
	_clear_boon_pedestals()
	_sync_hud()

func _spawn_boss_victory_portals() -> void:
	if multiplayer.has_multiplayer_peer():
		_client_spawn_victory_rpc.rpc()
	else:
		_client_spawn_victory_rpc()

@rpc("authority", "call_local", "reliable")
func _client_spawn_victory_rpc() -> void:
	_clear_boon_pedestals()
	var z_dais: float = _current_room_z - float(_current_room.get("length", 40.0)) + 13.0
	_make_victory_pad(Vector3(-4.5, 1.55, z_dais), Color(0.14, 0.96, 0.72), "FOUNDRY CLEARED!\nNEW PROCEDURAL RUN", true)
	_make_victory_pad(Vector3(4.5, 1.55, z_dais), Color(1.0, 0.72, 0.18), "RETURN TO MOVEMENT GYM", false)
	_sync_hud()

func _make_victory_pad(wpos: Vector3, col: Color, text: String, restart_new: bool) -> void:
	var n: Node3D = Node3D.new()
	n.position = wpos
	_boons_container.add_child(n)

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.6

	var box: CSGBox3D = CSGBox3D.new()
	box.size = Vector3(3.6, 0.14, 3.6)
	box.material = mat
	n.add_child(box)

	var lbl: Label3D = Label3D.new()
	lbl.text = text
	lbl.position = Vector3(0.0, 2.2, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 34
	lbl.modulate = col
	n.add_child(lbl)

	var area: Area3D = Area3D.new()
	area.position = Vector3(0.0, 1.1, 0.0)
	area.collision_mask = 2
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(3.6, 2.4, 3.6)
	cs.shape = sh
	area.add_child(cs)
	area.body_entered.connect(_on_victory_pad_entered.bind(restart_new))
	n.add_child(area)

func _on_victory_pad_entered(body: Node3D, restart_new: bool) -> void:
	if not _is_server_or_solo() or _transition_lock > 0.0:
		return
	if not (body is PlayerController):
		return
	if restart_new:
		start_run(int(Time.get_ticks_usec() % 899999) + 100000)
	else:
		stop_run(true)

func _clear_dungeon_nodes() -> void:
	_clear_active_enemies()
	_clear_boon_pedestals()
	for r: Node3D in _built_rooms:
		if r != null and is_instance_valid(r):
			r.queue_free()
	_built_rooms.clear()
	for c: Node in _rooms_container.get_children():
		c.queue_free()
	_current_room.clear()

func _clear_active_enemies() -> void:
	for c: Node in _enemies_container.get_children():
		c.queue_free()

func _clear_boon_pedestals() -> void:
	for c: Node in _boons_container.get_children():
		c.queue_free()

func _all_players() -> Array[PlayerController]:
	var out: Array[PlayerController] = []
	for n: Node in get_tree().get_nodes_in_group("player"):
		var p: PlayerController = n as PlayerController
		if p != null:
			out.append(p)
	return out

func _sync_hud() -> void:
	if _hud == null:
		return
	var status: String = ""
	if not run_active:
		_hud.set_run_state(false, null, 0, [], false, [], "", 0)
		return
	var nd: Dictionary = graph.get_node_data(current_node_id)
	var ntype: int = int(nd.get("type", 0))
	if boss_defeated:
		status = "VICTORY! CANDLE-WEAVER DEFEATED — CHOOSE PORTAL"
	elif ntype == FoundryRouteGraph.NodeType.SHOP:
		status = "SAFE ZONE — SPEND SCRAP AT SHOP OR ADVANCE (%d ROUTES)" % graph.get_exits(current_node_id).size()
	elif room_cleared:
		var exits: Array[int] = graph.get_exits(current_node_id)
		status = "LANE CLEARED — CLAIM BOON & ENTER GATE (%d ROUTES)" % exits.size()
	else:
		status = "HOSTILES REMAINING: %d" % alive_enemies().size()
	_hud.set_run_state(true, graph, current_node_id, visited_ids, room_cleared, active_boons, status, run_scrap)
