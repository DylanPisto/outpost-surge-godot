class_name FoundryRoomBuilder
extends RefCounted
## Procedural 3D room generator for Biome 1: The Electric Tallow Foundry (Cyberpunk Factory + Molten Foundry).
## Every built room extends cleanly from local Z = 0 (entrance airlock) to local Z = -length (exit branch gates),
## so lanes chain physically end-to-end along -Z with zero loading cuts or geometry overlaps.

const CONNECTOR_LEN: float = 10.0
const WALL_HEIGHT: float = 10.5

var _mat_floor: StandardMaterial3D
var _mat_wall: StandardMaterial3D
var _mat_trim: StandardMaterial3D
var _mat_hazard: StandardMaterial3D
var _mat_cyan_led: StandardMaterial3D
var _mat_molten: StandardMaterial3D
var _mat_gantry: StandardMaterial3D
var _mat_coolant: StandardMaterial3D
var _mat_robot_yellow: StandardMaterial3D
var _mat_gate_locked: StandardMaterial3D
var _mat_shop_neon: StandardMaterial3D

func _init() -> void:
	_mat_floor = _make_mat(Color(0.13, 0.15, 0.19), 0.52, 0.55)
	_mat_wall = _make_mat(Color(0.17, 0.20, 0.25), 0.42, 0.62)
	_mat_trim = _make_mat(Color(0.24, 0.28, 0.34), 0.65, 0.45)
	_mat_hazard = _make_mat(Color(0.95, 0.72, 0.08), 0.25, 0.52)
	_mat_cyan_led = _make_emissive(Color(0.12, 0.92, 1.0), Color(0.10, 0.88, 1.0), 2.6)
	_mat_molten = _make_emissive(Color(1.0, 0.34, 0.04), Color(1.0, 0.38, 0.05), 3.0)
	_mat_gantry = _make_mat(Color(0.20, 0.24, 0.30), 0.70, 0.42)
	_mat_coolant = _make_emissive(Color(0.16, 0.96, 0.58), Color(0.14, 0.92, 0.54), 2.2)
	_mat_robot_yellow = _make_mat(Color(0.92, 0.66, 0.08), 0.45, 0.40)
	_mat_gate_locked = _make_emissive(Color(0.85, 0.14, 0.14), Color(0.95, 0.15, 0.12), 1.8)
	_mat_shop_neon = _make_emissive(Color(0.95, 0.36, 0.98), Color(0.96, 0.32, 1.0), 2.5)

func _make_mat(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m

func _make_emissive(col: Color, em: Color, energy: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = em
	m.emission_energy_multiplier = energy
	m.roughness = 0.25
	return m

## Builds a complete procedural Foundry lane node and returns a room descriptor Dictionary.
func build_room(node_data: Dictionary, next_nodes: Array[Dictionary], include_connector: bool) -> Dictionary:
	var ntype: int = int(node_data["type"])
	var variant: int = int(node_data["variant"])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = variant * 7919 + int(node_data["id"]) * 131

	var width: float = 24.0
	var length: float = 34.0
	match ntype:
		FoundryRouteGraph.NodeType.START:
			width = 22.0
			length = 22.0
		FoundryRouteGraph.NodeType.COMBAT:
			width = 24.0 if (variant % 2 == 0) else 28.0
			length = 34.0 if (variant % 2 == 0) else 32.0
		FoundryRouteGraph.NodeType.PARKOUR:
			width = 18.0
			length = 42.0
		FoundryRouteGraph.NodeType.ELITE:
			width = 30.0
			length = 34.0
		FoundryRouteGraph.NodeType.REST, FoundryRouteGraph.NodeType.TREASURE:
			width = 22.0
			length = 24.0
		FoundryRouteGraph.NodeType.SHOP:
			width = 26.0
			length = 28.0
		FoundryRouteGraph.NodeType.BOSS:
			width = 36.0
			length = 40.0

	var root: Node3D = Node3D.new()
	root.name = "FoundryRoom_%d_F%d" % [int(node_data["id"]), int(node_data["floor"])]

	var geo: CSGCombiner3D = CSGCombiner3D.new()
	geo.name = "Geometry"
	geo.use_collision = true
	root.add_child(geo)

	var decor: Node3D = Node3D.new()
	decor.name = "Decor"
	root.add_child(decor)

	var sockets: Node3D = Node3D.new()
	sockets.name = "PropSockets"
	root.add_child(sockets)

	var enemy_spawns: Array[Vector3] = []
	var perch_spawns: Array[Vector3] = []
	var boon_anchors: Array[Vector3] = []
	var shop_anchors: Array[Vector3] = []
	var reroll_anchor: Vector3 = Vector3.ZERO
	var molten_hazards: Array[Area3D] = []
	var rest_pad: Area3D = null
	var boss_spawn: Vector3 = Vector3(0.0, 0.2, -length * 0.65)

	# 1. Optional incoming Airlock Connector Tunnel (Z = +CONNECTOR_LEN -> 0) seamlessly linking from previous lane
	if include_connector:
		_add_box(geo, Vector3(0.0, -0.5, CONNECTOR_LEN * 0.5), Vector3(10.0, 1.0, CONNECTOR_LEN + 0.4), _mat_floor)
		_add_box(geo, Vector3(-5.2, 3.0, CONNECTOR_LEN * 0.5), Vector3(0.8, 6.0, CONNECTOR_LEN), _mat_wall)
		_add_box(geo, Vector3(5.2, 3.0, CONNECTOR_LEN * 0.5), Vector3(0.8, 6.0, CONNECTOR_LEN), _mat_wall)
		_add_box(geo, Vector3(0.0, 6.0, CONNECTOR_LEN * 0.5), Vector3(11.2, 0.8, CONNECTOR_LEN), _mat_trim)
		_add_box(decor, Vector3(-4.72, 2.2, CONNECTOR_LEN * 0.5), Vector3(0.12, 0.18, CONNECTOR_LEN - 1.0), _mat_cyan_led)
		_add_box(decor, Vector3(4.72, 2.2, CONNECTOR_LEN * 0.5), Vector3(0.12, 0.18, CONNECTOR_LEN - 1.0), _mat_cyan_led)
		_add_box(decor, Vector3(0.0, 0.02, CONNECTOR_LEN * 0.5), Vector3(1.4, 0.04, CONNECTOR_LEN - 1.0), _mat_hazard)

	# 2. Outer industrial shell (floor deck, side walls, front/back bulkheads, overhead gantry beams)
	_build_shell(geo, decor, width, length, include_connector, not next_nodes.is_empty(), ntype == FoundryRouteGraph.NodeType.BOSS)

	# Sealable airlock door at Z = +0.4 (closed behind players once combat engages)
	var entry_door: CSGBox3D = CSGBox3D.new()
	entry_door.name = "EntrySealDoor"
	entry_door.use_collision = false
	entry_door.visible = false
	entry_door.size = Vector3(9.4, 5.4, 0.6)
	entry_door.position = Vector3(0.0, 2.7, 0.35)
	entry_door.material = _mat_gate_locked
	root.add_child(entry_door)

	# 3. Archetype-specific Cyberpunk Foundry interior geometry & vertical gameplay
	match ntype:
		FoundryRouteGraph.NodeType.START:
			_build_start_airlock(geo, decor, sockets, width, length, node_data)
		FoundryRouteGraph.NodeType.COMBAT:
			if variant % 2 == 0:
				_build_gantry_lane(geo, decor, sockets, root, width, length, rng, enemy_spawns, perch_spawns, molten_hazards)
			else:
				_build_tesla_yard(geo, decor, sockets, root, width, length, rng, enemy_spawns, perch_spawns, molten_hazards, false)
		FoundryRouteGraph.NodeType.PARKOUR:
			_build_conduit_gauntlet(geo, decor, sockets, root, width, length, rng, enemy_spawns, perch_spawns, molten_hazards)
		FoundryRouteGraph.NodeType.ELITE:
			_build_tesla_yard(geo, decor, sockets, root, width, length, rng, enemy_spawns, perch_spawns, molten_hazards, true)
		FoundryRouteGraph.NodeType.REST:
			rest_pad = _build_coolant_bay(geo, decor, sockets, root, width, length, true)
		FoundryRouteGraph.NodeType.TREASURE:
			_build_coolant_bay(geo, decor, sockets, root, width, length, false)
		FoundryRouteGraph.NodeType.SHOP:
			var shop_res: Dictionary = _build_shop_safe_bay(geo, decor, sockets, root, width, length)
			rest_pad = shop_res.get("rest_pad", null) as Area3D
			shop_anchors.assign(shop_res.get("shop_anchors", []) as Array)
			reroll_anchor = shop_res.get("reroll_anchor", Vector3.ZERO) as Vector3
		FoundryRouteGraph.NodeType.BOSS:
			boss_spawn = _build_crucible_boss_dais(geo, decor, sockets, root, width, length, enemy_spawns, perch_spawns, molten_hazards)

	# Overhead signage announcing the lane
	var sign_lbl: Label3D = Label3D.new()
	sign_lbl.text = "FLOOR %d  ·  %s" % [int(node_data["floor"]) + 1, str(node_data["subtitle"])]
	sign_lbl.position = Vector3(0.0, 5.4, -3.5)
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_lbl.font_size = 44
	sign_lbl.modulate = FoundryRouteGraph.type_color(ntype)
	root.add_child(sign_lbl)

	# 4. Surge Boon reward anchor points in front of exit gates
	var boon_z: float = -length + 6.5
	boon_anchors.append(Vector3(-4.2, 0.0, boon_z))
	boon_anchors.append(Vector3(0.0, 0.0, boon_z))
	boon_anchors.append(Vector3(4.2, 0.0, boon_z))

	# 5. Branching Slay-the-Spire Exit Gates along the far -Z bulkhead
	var exit_gates: Array[Dictionary] = _build_exit_gates(root, decor, width, length, next_nodes)

	return {
		"root": root,
		"length": length,
		"width": width,
		"spawn_point": Vector3(0.0, 0.25, -3.2),
		"enemy_spawns": enemy_spawns,
		"perch_spawns": perch_spawns,
		"boss_spawn": boss_spawn,
		"boon_anchors": boon_anchors,
		"shop_anchors": shop_anchors,
		"reroll_anchor": reroll_anchor,
		"exit_gates": exit_gates,
		"entry_door": entry_door,
		"molten_hazards": molten_hazards,
		"rest_pad": rest_pad,
	}

func _build_shell(geo: CSGCombiner3D, decor: Node3D, w: float, l: float, open_entry: bool, open_exit: bool, is_boss: bool) -> void:
	# Main grated steel floor deck
	_add_box(geo, Vector3(0.0, -0.5, -l * 0.5), Vector3(w, 1.0, l), _mat_floor)
	# Side walls
	_add_box(geo, Vector3(-w * 0.5 - 0.5, WALL_HEIGHT * 0.5, -l * 0.5), Vector3(1.0, WALL_HEIGHT, l + 1.0), _mat_wall)
	_add_box(geo, Vector3(w * 0.5 + 0.5, WALL_HEIGHT * 0.5, -l * 0.5), Vector3(1.0, WALL_HEIGHT, l + 1.0), _mat_wall)

	# Entry bulkhead (Z = 0)
	if open_entry:
		var side_w: float = maxf(1.0, (w - 9.6) * 0.5)
		_add_box(geo, Vector3(-(4.8 + side_w * 0.5), WALL_HEIGHT * 0.5, 0.5), Vector3(side_w, WALL_HEIGHT, 1.0), _mat_wall)
		_add_box(geo, Vector3(4.8 + side_w * 0.5, WALL_HEIGHT * 0.5, 0.5), Vector3(side_w, WALL_HEIGHT, 1.0), _mat_wall)
		_add_box(geo, Vector3(0.0, 8.0, 0.5), Vector3(10.0, 5.0, 1.0), _mat_wall)
	else:
		_add_box(geo, Vector3(0.0, WALL_HEIGHT * 0.5, 0.5), Vector3(w + 2.0, WALL_HEIGHT, 1.0), _mat_wall)

	# Far exit bulkhead (Z = -l) — solid with portal frames mounted in front (or open arch for connected tunnel)
	if open_exit:
		var side_ex: float = maxf(1.0, (w - 9.6) * 0.5)
		_add_box(geo, Vector3(-(4.8 + side_ex * 0.5), WALL_HEIGHT * 0.5, -l - 0.5), Vector3(side_ex, WALL_HEIGHT, 1.0), _mat_wall)
		_add_box(geo, Vector3(4.8 + side_ex * 0.5, WALL_HEIGHT * 0.5, -l - 0.5), Vector3(side_ex, WALL_HEIGHT, 1.0), _mat_wall)
		_add_box(geo, Vector3(0.0, 8.0, -l - 0.5), Vector3(10.0, 5.0, 1.0), _mat_wall)
	else:
		_add_box(geo, Vector3(0.0, WALL_HEIGHT * 0.5, -l - 0.5), Vector3(w + 2.0, WALL_HEIGHT, 1.0), _mat_wall)

	# Overhead industrial truss ribs + cyberpunk cyan/amber lighting
	var rib_count: int = maxi(3, int(l / 9.0))
	for i: int in range(rib_count):
		var rz: float = -l * (float(i) + 0.5) / float(rib_count)
		_add_box(decor, Vector3(0.0, WALL_HEIGHT - 0.4, rz), Vector3(w, 0.6, 0.7), _mat_trim)
		_add_box(decor, Vector3(-w * 0.5 + 0.25, WALL_HEIGHT * 0.5, rz), Vector3(0.5, WALL_HEIGHT, 0.7), _mat_trim)
		_add_box(decor, Vector3(w * 0.5 - 0.25, WALL_HEIGHT * 0.5, rz), Vector3(0.5, WALL_HEIGHT, 0.7), _mat_trim)
		# Alternating cyan high-voltage & warm molten foundry overhead lights
		var lgt: OmniLight3D = OmniLight3D.new()
		lgt.position = Vector3(0.0, WALL_HEIGHT - 1.6, rz)
		lgt.omni_range = 24.0 if is_boss else 18.0
		lgt.light_energy = 2.4 if is_boss else 1.85
		lgt.light_color = Color(1.0, 0.56, 0.22) if (is_boss or i % 2 == 1) else Color(0.24, 0.88, 1.0)
		decor.add_child(lgt)

func _build_start_airlock(geo: CSGCombiner3D, decor: Node3D, sockets: Node3D, w: float, l: float, node_data: Dictionary) -> void:
	# Cyber-foundry launch deck with glowing lane guides pointing toward the first branching gates
	_add_box(decor, Vector3(0.0, 0.03, -l * 0.5), Vector3(2.4, 0.05, l - 4.0), _mat_hazard)
	_add_wall_jump_panel(geo, decor, Vector3(-w * 0.5 + 0.35, 3.0, -l * 0.5), Vector3(0.6, 5.2, 8.0))
	_add_wall_jump_panel(geo, decor, Vector3(w * 0.5 - 0.35, 3.0, -l * 0.5), Vector3(0.6, 5.2, 8.0))
	_add_tesla_pylon(geo, decor, sockets, Vector3(-6.5, 0.0, -8.0))
	_add_tesla_pylon(geo, decor, sockets, Vector3(6.5, 0.0, -8.0))
	var tip: Label3D = Label3D.new()
	tip.text = "CHOOSE YOUR LANE GATE AHEAD\n[M] TOGGLE SLAY-THE-SPIRE ROUTE MAP  ·  [BACKSPACE] RETURN TO GYM"
	tip.position = Vector3(0.0, 3.2, -9.0)
	tip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tip.font_size = 32
	tip.modulate = Color(0.75, 0.94, 1.0)
	decor.add_child(tip)
	var _unused: int = int(node_data["id"])

func _build_gantry_lane(
	geo: CSGCombiner3D,
	decor: Node3D,
	sockets: Node3D,
	root: Node3D,
	w: float,
	l: float,
	rng: RandomNumberGenerator,
	enemy_spawns: Array[Vector3],
	perch_spawns: Array[Vector3],
	molten_hazards: Array[Area3D]
) -> void:
	# Twin elevated steel gantry catwalks (left & right) + cyan LED wall-jump panels to climb them
	var cat_y: float = 3.2
	_add_box(geo, Vector3(-w * 0.5 + 2.4, cat_y - 0.25, -l * 0.5), Vector3(4.2, 0.5, l - 10.0), _mat_gantry)
	_add_box(geo, Vector3(w * 0.5 - 2.4, cat_y - 0.25, -l * 0.5), Vector3(4.2, 0.5, l - 10.0), _mat_gantry)
	_add_box(decor, Vector3(-w * 0.5 + 4.4, cat_y + 0.45, -l * 0.5), Vector3(0.14, 0.9, l - 10.0), _mat_hazard)
	_add_box(decor, Vector3(w * 0.5 - 4.4, cat_y + 0.45, -l * 0.5), Vector3(0.14, 0.9, l - 10.0), _mat_hazard)

	# Glowing cyan LED wall-jump panels flanking both sides
	_add_wall_jump_panel(geo, decor, Vector3(-w * 0.5 + 0.35, 3.4, -10.5), Vector3(0.6, 5.8, 7.5))
	_add_wall_jump_panel(geo, decor, Vector3(w * 0.5 - 0.35, 3.4, -10.5), Vector3(0.6, 5.8, 7.5))
	_add_wall_jump_panel(geo, decor, Vector3(-w * 0.5 + 0.35, 3.4, -23.0), Vector3(0.6, 5.8, 7.5))
	_add_wall_jump_panel(geo, decor, Vector3(w * 0.5 - 0.35, 3.4, -23.0), Vector3(0.6, 5.8, 7.5))

	# Recessed molten-amber smelting channels bordering the central combat deck
	_add_molten_channel(decor, root, Vector3(-w * 0.5 + 5.6, 0.04, -l * 0.5), Vector3(1.5, 0.08, l - 12.0), molten_hazards)
	_add_molten_channel(decor, root, Vector3(w * 0.5 - 5.6, 0.04, -l * 0.5), Vector3(1.5, 0.08, l - 12.0), molten_hazards)

	# Seed-varied steel cover blocks + slide ramp + directional bounce pad
	var flip: float = -1.0 if rng.randf() < 0.5 else 1.0
	_add_box(geo, Vector3(-2.6 * flip, 1.1, -12.0), Vector3(3.2, 2.2, 1.8), _mat_trim)
	_add_box(geo, Vector3(2.8 * flip, 1.1, -19.5), Vector3(3.2, 2.2, 1.8), _mat_trim)
	_add_box(geo, Vector3(0.0, 0.75, -25.0), Vector3(5.0, 1.5, 1.6), _mat_trim)
	_add_bounce_pad(root, decor, Vector3(3.5 * flip, 0.0, -9.5), Vector3(0.0, 14.0, 0.0))
	_add_tesla_pylon(geo, decor, sockets, Vector3(-w * 0.5 + 2.2, cat_y, -14.0))
	_add_tesla_pylon(geo, decor, sockets, Vector3(w * 0.5 - 2.2, cat_y, -21.0))

	# Spawn points (Archers on elevated gantries, melee/sappers on floor deck)
	perch_spawns.append(Vector3(-w * 0.5 + 2.4, cat_y + 0.1, -15.5))
	perch_spawns.append(Vector3(w * 0.5 - 2.4, cat_y + 0.1, -18.5))
	perch_spawns.append(Vector3(-w * 0.5 + 2.4, cat_y + 0.1, -24.0))
	enemy_spawns.append(Vector3(0.0, 0.1, -17.0))
	enemy_spawns.append(Vector3(-3.8, 0.1, -21.5))
	enemy_spawns.append(Vector3(3.8, 0.1, -21.5))
	enemy_spawns.append(Vector3(0.0, 0.1, -27.0))

func _build_tesla_yard(
	geo: CSGCombiner3D,
	decor: Node3D,
	sockets: Node3D,
	root: Node3D,
	w: float,
	l: float,
	rng: RandomNumberGenerator,
	enemy_spawns: Array[Vector3],
	perch_spawns: Array[Vector3],
	molten_hazards: Array[Area3D],
	is_elite: bool
) -> void:
	# 4 Towering High-Voltage Tesla Coil Pylons around a central smelting crucible floor
	var px: float = w * 0.28
	var z1: float = -l * 0.34
	var z2: float = -l * 0.68
	_add_tesla_pylon(geo, decor, sockets, Vector3(-px, 0.0, z1))
	_add_tesla_pylon(geo, decor, sockets, Vector3(px, 0.0, z1))
	_add_tesla_pylon(geo, decor, sockets, Vector3(-px, 0.0, z2))
	_add_tesla_pylon(geo, decor, sockets, Vector3(px, 0.0, z2))

	# Central raised combat platform with dual slide/mantle ramps + molten moat strips
	_add_box(geo, Vector3(0.0, 0.9, -l * 0.5), Vector3(7.0, 1.8, 7.0), _mat_gantry)
	_add_box(decor, Vector3(0.0, 1.82, -l * 0.5), Vector3(6.8, 0.06, 6.8), _mat_hazard)
	_add_molten_channel(decor, root, Vector3(-5.8, 0.04, -l * 0.5), Vector3(2.2, 0.08, 10.0), molten_hazards)
	_add_molten_channel(decor, root, Vector3(5.8, 0.04, -l * 0.5), Vector3(2.2, 0.08, 10.0), molten_hazards)

	# Side elevated ledges + cyan wall-jump panels + bounce pads
	_add_box(geo, Vector3(-w * 0.5 + 2.5, 2.8, -l * 0.5), Vector3(4.0, 0.5, 14.0), _mat_gantry)
	_add_box(geo, Vector3(w * 0.5 - 2.5, 2.8, -l * 0.5), Vector3(4.0, 0.5, 14.0), _mat_gantry)
	_add_wall_jump_panel(geo, decor, Vector3(-w * 0.5 + 0.35, 3.6, -l * 0.5), Vector3(0.6, 6.2, 12.0))
	_add_wall_jump_panel(geo, decor, Vector3(w * 0.5 - 0.35, 3.6, -l * 0.5), Vector3(0.6, 6.2, 12.0))
	_add_bounce_pad(root, decor, Vector3(-8.5, 0.0, -9.0), Vector3(0.0, 15.0, 0.0))
	_add_bounce_pad(root, decor, Vector3(8.5, 0.0, -9.0), Vector3(0.0, 15.0, 0.0))

	if is_elite:
		# Extra crimson elite hazard banner light
		var el: OmniLight3D = OmniLight3D.new()
		el.position = Vector3(0.0, 6.5, -l * 0.5)
		el.light_color = Color(1.0, 0.22, 0.16)
		el.light_energy = 2.8
		el.omni_range = 24.0
		decor.add_child(el)

	var jitter: float = rng.randf_range(-1.2, 1.2)
	perch_spawns.append(Vector3(-w * 0.5 + 2.5, 3.15, -l * 0.5 - 3.0))
	perch_spawns.append(Vector3(w * 0.5 - 2.5, 3.15, -l * 0.5 + 3.0))
	enemy_spawns.append(Vector3(0.0, 1.9, -l * 0.5))
	enemy_spawns.append(Vector3(-5.0, 0.1, -l * 0.68 + jitter))
	enemy_spawns.append(Vector3(5.0, 0.1, -l * 0.68 - jitter))
	enemy_spawns.append(Vector3(-3.0, 0.1, -l * 0.35))
	enemy_spawns.append(Vector3(3.0, 0.1, -l * 0.35))

func _build_conduit_gauntlet(
	geo: CSGCombiner3D,
	decor: Node3D,
	sockets: Node3D,
	root: Node3D,
	w: float,
	l: float,
	rng: RandomNumberGenerator,
	enemy_spawns: Array[Vector3],
	perch_spawns: Array[Vector3],
	molten_hazards: Array[Area3D]
) -> void:
	# High-speed Outpost Surge wall-jump + bounce-pad conduit over recessed molten smelting trenches!
	_add_molten_channel(decor, root, Vector3(0.0, 0.04, -15.5), Vector3(w - 3.5, 0.08, 9.0), molten_hazards)
	_add_molten_channel(decor, root, Vector3(0.0, 0.04, -28.0), Vector3(w - 3.5, 0.08, 8.0), molten_hazards)

	# Narrow central steel sprint catwalk + staggered wall-jump cyan LED panels along both walls
	var shift: float = -2.2 if rng.randf() < 0.5 else 2.2
	_add_box(geo, Vector3(shift, 0.9, -15.5), Vector3(3.4, 0.45, 9.5), _mat_gantry)
	_add_box(geo, Vector3(-shift, 1.8, -28.0), Vector3(3.8, 0.45, 8.5), _mat_gantry)
	_add_box(geo, Vector3(0.0, 1.35, -21.8), Vector3(6.5, 2.7, 3.2), _mat_trim)

	# Wall-jump cyan LED corridors along both flanks (4.2m clearance from center!)
	_add_wall_jump_panel(geo, decor, Vector3(-4.8, 3.6, -15.5), Vector3(0.7, 6.4, 9.5))
	_add_wall_jump_panel(geo, decor, Vector3(4.8, 3.6, -15.5), Vector3(0.7, 6.4, 9.5))
	_add_wall_jump_panel(geo, decor, Vector3(-4.8, 4.0, -28.0), Vector3(0.7, 6.8, 9.0))
	_add_wall_jump_panel(geo, decor, Vector3(4.8, 4.0, -28.0), Vector3(0.7, 6.8, 9.0))

	# Arc bounce pads to launch cleanly across the molten trenches!
	_add_bounce_pad(root, decor, Vector3(0.0, 0.0, -8.5), Vector3(0.0, 11.5, -13.0))
	_add_bounce_pad(root, decor, Vector3(0.0, 2.7, -21.8), Vector3(0.0, 11.5, -13.0))
	_add_tesla_pylon(geo, decor, sockets, Vector3(-6.5, 0.0, -35.5))
	_add_tesla_pylon(geo, decor, sockets, Vector3(6.5, 0.0, -35.5))

	# Elevated sniper perches at the mid-deck (offset clear of the center BouncePad) and far end
	perch_spawns.append(Vector3(-2.3, 2.85, -21.8))
	perch_spawns.append(Vector3(-4.0, 0.1, -35.5))
	perch_spawns.append(Vector3(4.0, 0.1, -35.5))
	enemy_spawns.append(Vector3(0.0, 0.1, -34.0))

func _build_coolant_bay(
	geo: CSGCombiner3D,
	decor: Node3D,
	sockets: Node3D,
	root: Node3D,
	w: float,
	l: float,
	is_rest: bool
) -> Area3D:
	# Atmospheric safe maintenance / treasure vault chamber with glowing emerald-cyan coolant vats
	var accent: StandardMaterial3D = _mat_coolant if is_rest else _mat_hazard
	_add_box(geo, Vector3(-w * 0.34, 2.0, -l * 0.5), Vector3(2.2, 4.0, 2.2), _mat_trim)
	_add_box(geo, Vector3(w * 0.34, 2.0, -l * 0.5), Vector3(2.2, 4.0, 2.2), _mat_trim)
	_add_box(decor, Vector3(-w * 0.34, 2.0, -l * 0.5), Vector3(2.35, 2.6, 1.0), accent)
	_add_box(decor, Vector3(w * 0.34, 2.0, -l * 0.5), Vector3(2.35, 2.6, 1.0), accent)
	_add_tesla_pylon(geo, decor, sockets, Vector3(-6.8, 0.0, -6.5))
	_add_tesla_pylon(geo, decor, sockets, Vector3(6.8, 0.0, -6.5))

	if not is_rest:
		return null

	# Glowing Coolant Repair Pad in center (full HP + overshield on step!)
	var pad_vis: CSGBox3D = CSGBox3D.new()
	pad_vis.size = Vector3(4.4, 0.12, 4.4)
	pad_vis.position = Vector3(0.0, 0.06, -l * 0.44)
	pad_vis.material = _mat_coolant
	decor.add_child(pad_vis)

	var area: Area3D = Area3D.new()
	area.name = "CoolantRepairPad"
	area.position = Vector3(0.0, 1.2, -l * 0.44)
	area.collision_mask = 2
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(4.4, 2.4, 4.4)
	cs.shape = sh
	area.add_child(cs)
	root.add_child(area)

	var lbl: Label3D = Label3D.new()
	lbl.text = "COOLANT REPAIR BAY\nSTEP TO FULL HEAL + 60 OVERSHIELD"
	lbl.position = Vector3(0.0, 2.6, -l * 0.44)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 34
	lbl.modulate = Color(0.28, 0.98, 0.62)
	decor.add_child(lbl)
	return area

func _build_shop_safe_bay(
	geo: CSGCombiner3D,
	decor: Node3D,
	sockets: Node3D,
	root: Node3D,
	w: float,
	l: float
) -> Dictionary:
	# Safe Haven Cyberpunk Foundry Shop Bay:
	# Zero hostiles, protective cyan/magenta neon canopy, vendor booth + automaton counter,
	# mini breather coolant pad on the left, 4 holographic item kiosks in front, reroll terminal on the right!
	var safe_lgt: OmniLight3D = OmniLight3D.new()
	safe_lgt.position = Vector3(0.0, 6.2, -l * 0.45)
	safe_lgt.light_color = Color(0.92, 0.48, 1.0)
	safe_lgt.light_energy = 2.6
	safe_lgt.omni_range = 24.0
	decor.add_child(safe_lgt)

	# Protective safe-zone floor deck trim & security bollards flanking the entry
	_add_box(decor, Vector3(0.0, 0.03, -l * 0.48), Vector3(w - 5.0, 0.05, l - 10.0), _mat_gantry)
	_add_box(decor, Vector3(-w * 0.5 + 2.4, 0.06, -l * 0.48), Vector3(0.22, 0.08, l - 10.0), _mat_shop_neon)
	_add_box(decor, Vector3(w * 0.5 - 2.4, 0.06, -l * 0.48), Vector3(0.22, 0.08, l - 10.0), _mat_shop_neon)
	for sx: float in [-4.4, 4.4]:
		_add_box(geo, Vector3(sx, 0.8, -5.2), Vector3(0.7, 1.6, 0.7), _mat_trim)
		_add_box(decor, Vector3(sx, 1.68, -5.2), Vector3(0.78, 0.16, 0.78), _mat_cyan_led)

	# Vendor Booth / Cyber-Foundry Shop Counter against the left-center alcove
	var booth_pos: Vector3 = Vector3(0.0, 0.0, -l * 0.34)
	var vendor_socket: Marker3D = Marker3D.new()
	vendor_socket.name = "Socket_ShopVendor"
	vendor_socket.position = booth_pos
	sockets.add_child(vendor_socket)

	_add_box(geo, booth_pos + Vector3(0.0, 0.7, 0.0), Vector3(8.8, 1.4, 2.2), _mat_trim)
	_add_box(decor, booth_pos + Vector3(0.0, 1.44, 0.0), Vector3(9.0, 0.12, 2.35), _mat_shop_neon)
	# Overhead neon shop canopy + stylized cyber-merchant torso silhouette behind counter
	_add_box(geo, booth_pos + Vector3(-4.1, 2.4, -0.7), Vector3(0.45, 3.4, 0.45), _mat_trim)
	_add_box(geo, booth_pos + Vector3(4.1, 2.4, -0.7), Vector3(0.45, 3.4, 0.45), _mat_trim)
	_add_box(decor, booth_pos + Vector3(0.0, 4.15, -0.2), Vector3(9.6, 0.42, 2.8), _mat_trim)
	_add_box(decor, booth_pos + Vector3(0.0, 4.15, 1.25), Vector3(9.2, 0.24, 0.12), _mat_shop_neon)
	_add_box(decor, booth_pos + Vector3(0.0, 2.05, -0.35), Vector3(0.9, 1.1, 0.6), _mat_robot_yellow)
	_add_box(decor, booth_pos + Vector3(0.0, 2.88, -0.35), Vector3(0.55, 0.52, 0.52), _mat_cyan_led)

	var shop_banner: Label3D = Label3D.new()
	shop_banner.text = "SAFE ZONE — FOUNDRY SURGE SHOP\nSPEND SCRAP ON UPGRADES  ·  NO HOSTILES"
	shop_banner.position = booth_pos + Vector3(0.0, 5.15, 0.8)
	shop_banner.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shop_banner.font_size = 38
	shop_banner.modulate = Color(0.98, 0.54, 1.0)
	decor.add_child(shop_banner)

	# Mini Breather Coolant Fountain tucked on the left flank (safe free top-up!)
	var heal_pos: Vector3 = Vector3(-9.2, 0.0, -l * 0.52)
	_add_box(decor, heal_pos + Vector3(0.0, 0.06, 0.0), Vector3(3.2, 0.12, 3.2), _mat_coolant)
	var rest_area: Area3D = Area3D.new()
	rest_area.name = "SafeZoneBreatherPad"
	rest_area.position = heal_pos + Vector3(0.0, 1.2, 0.0)
	rest_area.collision_mask = 2
	var rcs: CollisionShape3D = CollisionShape3D.new()
	var rsh: BoxShape3D = BoxShape3D.new()
	rsh.size = Vector3(3.2, 2.4, 3.2)
	rcs.shape = rsh
	rest_area.add_child(rcs)
	root.add_child(rest_area)

	var hlbl: Label3D = Label3D.new()
	hlbl.text = "SAFE ZONE COOLANT\nFREE BREATHER HEAL"
	hlbl.position = heal_pos + Vector3(0.0, 2.3, 0.0)
	hlbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hlbl.font_size = 28
	hlbl.modulate = Color(0.28, 0.98, 0.62)
	decor.add_child(hlbl)

	# 4 Holographic Shop Display Kiosk positions in front of the counter + Reroll Terminal on right flank
	var shop_anchors: Array[Vector3] = [
		Vector3(-5.4, 0.0, -l * 0.56),
		Vector3(-1.8, 0.0, -l * 0.60),
		Vector3(1.8, 0.0, -l * 0.60),
		Vector3(5.4, 0.0, -l * 0.56),
	]
	var reroll_anchor: Vector3 = Vector3(9.2, 0.0, -l * 0.52)
	return {
		"rest_pad": rest_area,
		"shop_anchors": shop_anchors,
		"reroll_anchor": reroll_anchor,
	}

func _build_crucible_boss_dais(
	geo: CSGCombiner3D,
	decor: Node3D,
	sockets: Node3D,
	root: Node3D,
	w: float,
	l: float,
	enemy_spawns: Array[Vector3],
	perch_spawns: Array[Vector3],
	molten_hazards: Array[Area3D]
) -> Vector3:
	# Monumental Electric Cyberpunk Foundry Boss Arena modeled after Biome 1 Concept v2:
	# Central smooth climbable ramp -> Elevated Crucible Boss Dais -> Pouring Molten Vat + Wide Twin Yellow Robotic Smelting Arms + Overhead Crane + 4 Tesla Coils!
	var dais_z: float = -l + 10.0
	_add_box(geo, Vector3(0.0, 0.75, dais_z), Vector3(18.0, 1.5, 13.0), _mat_gantry)
	# Smooth 16.7-deg industrial ramp up to the 1.5m dais (climbable by players and 6.4m Candle-Weaver without step snagging)
	var dais_ramp: CSGBox3D = CSGBox3D.new()
	dais_ramp.size = Vector3(9.2, 0.40, 5.4)
	dais_ramp.position = Vector3(0.0, 0.56, dais_z + 8.95)
	dais_ramp.rotation.x = 0.2915
	dais_ramp.material = _mat_trim
	geo.add_child(dais_ramp)

	# Hero Centerpiece: Towering Pouring Molten Crucible Vat + Wide Twin Yellow Robotic Smelting Arms
	var vat_pos: Vector3 = Vector3(0.0, 0.0, -l + 2.6)
	var vat_socket: Marker3D = Marker3D.new()
	vat_socket.name = "Socket_CrucibleVat"
	vat_socket.position = vat_pos
	sockets.add_child(vat_socket)

	_add_box(geo, vat_pos + Vector3(0.0, 4.2, 0.0), Vector3(5.4, 4.8, 3.2), _mat_trim)
	_add_box(decor, vat_pos + Vector3(0.0, 2.2, 1.7), Vector3(1.6, 4.2, 0.45), _mat_molten) # Pouring molten stream!
	_add_box(decor, vat_pos + Vector3(0.0, 6.7, 0.0), Vector3(5.0, 0.35, 3.0), _mat_molten)

	# Twin Yellow Robotic Smelting Arms framing the dais wide & high (full clearance for 6.4m Candle-Weaver)
	for sx: float in [-8.4, 8.4]:
		var arm_socket: Marker3D = Marker3D.new()
		arm_socket.name = "Socket_RoboticArm_%s" % ("L" if sx < 0.0 else "R")
		arm_socket.position = Vector3(sx, 1.5, dais_z - 3.0)
		sockets.add_child(arm_socket)
		_add_box(geo, Vector3(sx, 4.2, dais_z - 3.0), Vector3(1.4, 5.4, 1.4), _mat_robot_yellow)
		_add_box(decor, Vector3(sx * 0.84, 7.2, dais_z - 2.2), Vector3(2.8, 0.9, 0.9), _mat_robot_yellow)

	# Overhead gantry crane bridge
	_add_box(decor, Vector3(0.0, 9.2, dais_z + 3.0), Vector3(w - 2.0, 0.9, 1.8), _mat_robot_yellow)

	# Flanking elevated catwalks + cyan LED wall-jump panels + 4 Tesla Coil Pylons + molten side channels
	_add_box(geo, Vector3(-w * 0.5 + 2.8, 3.0, -l * 0.5), Vector3(4.6, 0.5, l - 12.0), _mat_gantry)
	_add_box(geo, Vector3(w * 0.5 - 2.8, 3.0, -l * 0.5), Vector3(4.6, 0.5, l - 12.0), _mat_gantry)
	_add_wall_jump_panel(geo, decor, Vector3(-w * 0.5 + 0.35, 3.8, -14.0), Vector3(0.6, 6.4, 10.0))
	_add_wall_jump_panel(geo, decor, Vector3(w * 0.5 - 0.35, 3.8, -14.0), Vector3(0.6, 6.4, 10.0))
	_add_wall_jump_panel(geo, decor, Vector3(-w * 0.5 + 0.35, 3.8, -26.0), Vector3(0.6, 6.4, 10.0))
	_add_wall_jump_panel(geo, decor, Vector3(w * 0.5 - 0.35, 3.8, -26.0), Vector3(0.6, 6.4, 10.0))

	_add_tesla_pylon(geo, decor, sockets, Vector3(-10.5, 0.0, -12.0))
	_add_tesla_pylon(geo, decor, sockets, Vector3(10.5, 0.0, -12.0))
	_add_tesla_pylon(geo, decor, sockets, Vector3(-10.5, 0.0, -26.0))
	_add_tesla_pylon(geo, decor, sockets, Vector3(10.5, 0.0, -26.0))

	_add_molten_channel(decor, root, Vector3(-12.2, 0.04, -l * 0.48), Vector3(1.8, 0.08, l - 14.0), molten_hazards)
	_add_molten_channel(decor, root, Vector3(12.2, 0.04, -l * 0.48), Vector3(1.8, 0.08, l - 14.0), molten_hazards)

	# Cover blocks + bounce pads for bullet-hell Candle-Weaver fights
	_add_box(geo, Vector3(-5.0, 1.15, -14.0), Vector3(2.8, 2.3, 1.6), _mat_trim)
	_add_box(geo, Vector3(5.0, 1.15, -14.0), Vector3(2.8, 2.3, 1.6), _mat_trim)
	_add_bounce_pad(root, decor, Vector3(-8.5, 0.0, -8.5), Vector3(0.0, 15.0, 0.0))
	_add_bounce_pad(root, decor, Vector3(8.5, 0.0, -8.5), Vector3(0.0, 15.0, 0.0))

	perch_spawns.append(Vector3(-w * 0.5 + 2.8, 3.35, -18.0))
	perch_spawns.append(Vector3(w * 0.5 - 2.8, 3.35, -18.0))
	enemy_spawns.append(Vector3(-6.0, 0.1, -18.5))
	enemy_spawns.append(Vector3(6.0, 0.1, -18.5))
	return Vector3(0.0, 1.65, dais_z + 1.0)

func _build_exit_gates(root: Node3D, decor: Node3D, w: float, l: float, next_nodes: Array[Dictionary]) -> Array[Dictionary]:
	var gates: Array[Dictionary] = []
	if next_nodes.is_empty():
		return gates

	var count: int = next_nodes.size()
	var span: float = minf(w - 7.0, float(count - 1) * 7.2)
	for i: int in range(count):
		var nd: Dictionary = next_nodes[i]
		var gx: float = 0.0 if count == 1 else lerpf(-span * 0.5, span * 0.5, float(i) / float(count - 1))
		var gpos: Vector3 = Vector3(gx, 0.0, -l + 0.85)
		var col: Color = FoundryRouteGraph.type_color(int(nd["type"]))
		var mat_open: StandardMaterial3D = _make_emissive(col, col, 2.4)
		mat_open.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_open.albedo_color.a = 0.72

		# Industrial steel gate arch frame
		_add_box(decor, gpos + Vector3(-2.1, 2.4, 0.0), Vector3(0.55, 4.8, 0.7), _mat_trim)
		_add_box(decor, gpos + Vector3(2.1, 2.4, 0.0), Vector3(0.55, 4.8, 0.7), _mat_trim)
		_add_box(decor, gpos + Vector3(0.0, 4.9, 0.0), Vector3(4.8, 0.65, 0.8), _mat_hazard)

		# Energy barrier curtain (starts red locked until room cleared, then turns glowing route color!)
		var barrier: CSGBox3D = CSGBox3D.new()
		barrier.name = "GateBarrier_%d" % int(nd["id"])
		barrier.use_collision = true
		barrier.size = Vector3(3.7, 4.6, 0.32)
		barrier.position = gpos + Vector3(0.0, 2.3, 0.0)
		barrier.material = _mat_gate_locked
		root.add_child(barrier)

		var area: Area3D = Area3D.new()
		area.name = "GateTrigger_%d" % int(nd["id"])
		area.position = gpos + Vector3(0.0, 1.8, 0.8)
		area.collision_mask = 2
		var cs: CollisionShape3D = CollisionShape3D.new()
		var sh: BoxShape3D = BoxShape3D.new()
		sh.size = Vector3(3.8, 3.6, 2.4)
		cs.shape = sh
		area.add_child(cs)
		root.add_child(area)

		var lbl: Label3D = Label3D.new()
		lbl.name = "GateLabel_%d" % int(nd["id"])
		lbl.text = "[LOCKED]\nNEXT LANE: %s\n%s" % [FoundryRouteGraph.type_label(int(nd["type"])), str(nd["subtitle"])]
		lbl.position = gpos + Vector3(0.0, 5.9, 0.4)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 34
		lbl.modulate = col
		root.add_child(lbl)

		gates.append({
			"target_id": int(nd["id"]),
			"node_data": nd,
			"area": area,
			"barrier": barrier,
			"label": lbl,
			"open_mat": mat_open,
			"local_pos": gpos,
		})
	return gates

func _add_wall_jump_panel(geo: CSGCombiner3D, decor: Node3D, pos: Vector3, sz: Vector3) -> void:
	_add_box(geo, pos, sz, _mat_trim)
	# Electric cyan LED guide strips top & bottom + safety yellow edge
	var face_x: float = 1.0 if pos.x < 0.0 else -1.0
	var strip_x: float = pos.x + face_x * (sz.x * 0.5 + 0.04)
	_add_box(decor, Vector3(strip_x, pos.y + sz.y * 0.36, pos.z), Vector3(0.08, 0.22, sz.z - 0.4), _mat_cyan_led)
	_add_box(decor, Vector3(strip_x, pos.y - sz.y * 0.36, pos.z), Vector3(0.08, 0.22, sz.z - 0.4), _mat_cyan_led)
	_add_box(decor, Vector3(strip_x, pos.y, pos.z), Vector3(0.07, 0.28, sz.z - 0.6), _mat_hazard)

func _add_tesla_pylon(geo: CSGCombiner3D, decor: Node3D, sockets: Node3D, base_pos: Vector3) -> void:
	var mk: Marker3D = Marker3D.new()
	mk.name = "Socket_TeslaPylon_%d" % sockets.get_child_count()
	mk.position = base_pos
	sockets.add_child(mk)
	_add_box(geo, base_pos + Vector3(0.0, 2.2, 0.0), Vector3(1.3, 4.4, 1.3), _mat_trim)
	_add_box(decor, base_pos + Vector3(0.0, 3.2, 0.0), Vector3(1.6, 0.26, 1.6), _mat_cyan_led)
	_add_box(decor, base_pos + Vector3(0.0, 4.0, 0.0), Vector3(1.6, 0.26, 1.6), _mat_cyan_led)
	_add_box(decor, base_pos + Vector3(0.0, 4.9, 0.0), Vector3(0.95, 0.95, 0.95), _mat_cyan_led)

func _add_molten_channel(decor: Node3D, root: Node3D, pos: Vector3, sz: Vector3, list: Array[Area3D]) -> void:
	_add_box(decor, pos, sz, _mat_molten)
	var area: Area3D = Area3D.new()
	area.name = "MoltenChannel_%d" % list.size()
	area.position = pos + Vector3(0.0, 0.55, 0.0)
	area.collision_mask = 2
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(maxf(0.5, sz.x - 0.2), 1.1, maxf(0.5, sz.z - 0.2))
	cs.shape = sh
	area.add_child(cs)
	root.add_child(area)
	list.append(area)

func _add_bounce_pad(root: Node3D, decor: Node3D, pos: Vector3, launch_vel: Vector3) -> void:
	_add_box(decor, pos + Vector3(0.0, 0.04, 0.0), Vector3(3.0, 0.08, 3.0), _mat_cyan_led)
	var bp: BouncePad = BouncePad.new()
	bp.position = pos + Vector3(0.0, 0.6, 0.0)
	bp.launch_velocity = launch_vel
	bp.pad_color = Color(0.14, 0.92, 1.0)
	var cs: CollisionShape3D = CollisionShape3D.new()
	var sh: BoxShape3D = BoxShape3D.new()
	sh.size = Vector3(3.0, 1.2, 3.0)
	cs.shape = sh
	bp.add_child(cs)
	root.add_child(bp)

func _add_box(parent: Node, pos: Vector3, sz: Vector3, mat: Material) -> CSGBox3D:
	var b: CSGBox3D = CSGBox3D.new()
	b.position = pos
	b.size = sz
	b.material = mat
	parent.add_child(b)
	return b
