class_name FoundryRouteGraph
extends RefCounted
## Seeded Slay-the-Spire-style procedural DAG route generator for Biome 1 (The Electric Tallow Foundry).
## Produces 7 floors (Floor 0 Entry Airlock -> Floors 1..5 Branching Lanes -> Floor 6 Molten Crucible Boss)
## with non-crossing forward edges so every cleared lane opens 1-2 physical next-lane route gates.

enum NodeType {
	START,
	COMBAT,
	PARKOUR,
	ELITE,
	REST,
	TREASURE,
	SHOP,
	BOSS,
}

const TOTAL_FLOORS: int = 7 # 0..6
const NUM_COLS: int = 3     # 0=Left, 1=Center, 2=Right

var run_seed: int = 1
var nodes: Dictionary = {} # node_id (int) -> Dictionary
var floors: Array = []     # Array[Array[int]] of node_ids per floor
var start_id: int = 0
var boss_id: int = 0

static func type_label(t: int) -> String:
	match t:
		NodeType.START: return "AIRLOCK"
		NodeType.COMBAT: return "COMBAT"
		NodeType.PARKOUR: return "CONDUIT"
		NodeType.ELITE: return "ELITE"
		NodeType.REST: return "COOLANT"
		NodeType.TREASURE: return "VAULT"
		NodeType.SHOP: return "SHOP BAY"
		NodeType.BOSS: return "BOSS"
	return "ROOM"

static func type_short(t: int) -> String:
	match t:
		NodeType.START: return "IN"
		NodeType.COMBAT: return "CMB"
		NodeType.PARKOUR: return "PKR"
		NodeType.ELITE: return "ELT"
		NodeType.REST: return "RST"
		NodeType.TREASURE: return "VLT"
		NodeType.SHOP: return "SHP"
		NodeType.BOSS: return "BOSS"
	return "?"

static func type_color(t: int) -> Color:
	match t:
		NodeType.START: return Color(0.55, 0.88, 1.0)
		NodeType.COMBAT: return Color(1.0, 0.58, 0.16)
		NodeType.PARKOUR: return Color(0.14, 0.92, 1.0)
		NodeType.ELITE: return Color(1.0, 0.24, 0.30)
		NodeType.REST: return Color(0.24, 0.95, 0.55)
		NodeType.TREASURE: return Color(1.0, 0.84, 0.22)
		NodeType.SHOP: return Color(0.95, 0.42, 0.98)
		NodeType.BOSS: return Color(1.0, 0.38, 0.08)
	return Color.WHITE

static func room_subtitle(t: int, variant: int) -> String:
	match t:
		NodeType.START:
			return "FOUNDRY DROP-IN AIRLOCK"
		NodeType.COMBAT:
			return "GANTRY SMELTING LANE" if (variant % 2 == 0) else "HIGH-VOLTAGE TESLA YARD"
		NodeType.PARKOUR:
			return "CONDUIT WALL-JUMP GAUNTLET"
		NodeType.ELITE:
			return "CRUCIBLE FURNACE (ELITE)"
		NodeType.REST:
			return "COOLANT BAY (FULL HEAL + FORGE)"
		NodeType.TREASURE:
			return "SMELTING VAULT (SCRAP + RELIC)"
		NodeType.SHOP:
			return "SAFE AREA — CYBER-FOUNDRY SHOP"
		NodeType.BOSS:
			return "MOLTEN CRUCIBLE — CANDLE-WEAVER"
	return "FOUNDRY LANE"

static func generate(seed_val: int) -> FoundryRouteGraph:
	var g: FoundryRouteGraph = FoundryRouteGraph.new()
	g.run_seed = seed_val if seed_val != 0 else 1337
	g._build()
	return g

func _build() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = run_seed
	nodes.clear()
	floors.clear()

	var next_id: int = 1
	# Floor 0: single Start Airlock in center column (col 1)
	var f0: Array[int] = []
	start_id = _add_node(next_id, 0, 1, NodeType.START, rng.randi())
	next_id += 1
	f0.append(start_id)
	floors.append(f0)

	# Floors 1..5: 2 or 3 branching columns per floor
	var col_map: Array = [] # floor -> Dictionary(col -> node_id)
	col_map.append({1: start_id})

	for fl: int in range(1, TOTAL_FLOORS - 1):
		var chosen_cols: Array[int] = []
		if fl == 1:
			# Always branch immediately into 2 or 3 lanes from the Airlock
			chosen_cols.assign([0, 2] if rng.randf() < 0.45 else [0, 1, 2])
		elif fl == TOTAL_FLOORS - 2:
			# Pre-boss floor always offers 2 or 3 tactical final choices (Rest vs Elite/Combat)
			chosen_cols.assign([0, 2] if rng.randf() < 0.4 else [0, 1, 2])
		else:
			var roll: float = rng.randf()
			if roll < 0.48:
				chosen_cols.assign([0, 1, 2])
			elif roll < 0.74:
				chosen_cols.assign([0, 2])
			elif roll < 0.87:
				chosen_cols.assign([0, 1])
			else:
				chosen_cols.assign([1, 2])

		var f_ids: Array[int] = []
		var cmap: Dictionary = {}
		for c: int in chosen_cols:
			var ntype: int = _pick_node_type(fl, c, rng)
			var nid: int = _add_node(next_id, fl, c, ntype, rng.randi())
			next_id += 1
			f_ids.append(nid)
			cmap[c] = nid
		floors.append(f_ids)
		col_map.append(cmap)

	# Guarantee pacing invariants (Slay the Spire feel):
	# - At least 1 PARKOUR conduit on Floor 1..3
	# - At least 1 SHOP Safe Area on Floor 2..4 (spend Scrap along the lanes!)
	# - At least 1 TREASURE vault on Floor 2..4
	# - At least 1 ELITE on Floor 2..4
	# - Floor 5 (pre-boss) ALWAYS has at least 1 REST Coolant Bay and 1 non-REST risk option
	_ensure_floor_type_in_range(1, 3, NodeType.PARKOUR, rng)
	_ensure_floor_type_in_range(2, 4, NodeType.SHOP, rng)
	_ensure_floor_type_in_range(2, 4, NodeType.TREASURE, rng)
	_ensure_floor_type_in_range(2, 4, NodeType.ELITE, rng)
	_enforce_pre_boss_floor(rng)

	# Floor 6: single Boss Dais in center column
	var f_boss: Array[int] = []
	boss_id = _add_node(next_id, TOTAL_FLOORS - 1, 1, NodeType.BOSS, rng.randi())
	f_boss.append(boss_id)
	floors.append(f_boss)
	col_map.append({1: boss_id})

	# Connect Floor 0 -> all nodes on Floor 1 (capped at max 3)
	var start_next: Array[int] = []
	for nid: int in floors[1]:
		start_next.append(nid)
	(nodes[start_id] as Dictionary)["next"] = start_next

	# Connect Floors 1..4 -> next floor with non-crossing Slay-the-Spire edges (1-2 exits per node)
	for fl: int in range(1, TOTAL_FLOORS - 2):
		var cur_ids: Array = floors[fl] as Array
		var nxt_ids: Array = floors[fl + 1] as Array
		var in_degree: Dictionary = {}
		for nid_v: Variant in nxt_ids:
			in_degree[int(nid_v)] = 0

		var max_target_idx: int = 0
		for i: int in range(cur_ids.size()):
			var cid: int = int(cur_ids[i])
			var c_col: int = int((nodes[cid] as Dictionary)["col"])
			var exits: Array[int] = []
			# Closest non-crossing primary target
			var best_j: int = max_target_idx
			var best_dist: int = 99
			for j: int in range(max_target_idx, nxt_ids.size()):
				var ncol: int = int((nodes[int(nxt_ids[j])] as Dictionary)["col"])
				var d: int = absi(ncol - c_col)
				if d < best_dist:
					best_dist = d
					best_j = j
			var primary_id: int = int(nxt_ids[best_j])
			exits.append(primary_id)
			in_degree[primary_id] = int(in_degree[primary_id]) + 1
			max_target_idx = best_j

			# Optional second branching exit (strictly adjacent index, non-crossing!)
			if best_j + 1 < nxt_ids.size() and rng.randf() < 0.62:
				var next_node_id: int = int(nxt_ids[best_j + 1])
				var next_col: int = int((nodes[next_node_id] as Dictionary)["col"])
				if absi(next_col - c_col) <= 2:
					exits.append(next_node_id)
					in_degree[next_node_id] = int(in_degree[next_node_id]) + 1
					# Allow the next column node to also converge into best_j + 1 (don't overshoot)
			(nodes[cid] as Dictionary)["next"] = exits

		# Guarantee every node on floor fl+1 has at least 1 incoming edge (connect from nearest parent without crossing)
		for j: int in range(nxt_ids.size()):
			var tid: int = int(nxt_ids[j])
			if int(in_degree[tid]) > 0:
				continue
			var t_col: int = int((nodes[tid] as Dictionary)["col"])
			var best_parent: int = int(cur_ids[0])
			var best_d: int = 99
			for pid_v: Variant in cur_ids:
				var pid: int = int(pid_v)
				var p_col: int = int((nodes[pid] as Dictionary)["col"])
				var d: int = absi(p_col - t_col)
				if d < best_d:
					best_d = d
					best_parent = pid
			var p_exits: Array = (nodes[best_parent] as Dictionary)["next"] as Array
			if not (tid in p_exits):
				p_exits.append(tid)
			in_degree[tid] = 1

		# Avoid consecutive REST -> REST or SHOP -> SHOP edges for crisp pacing
		for cid_v: Variant in cur_ids:
			var cn: Dictionary = nodes[int(cid_v)] as Dictionary
			var ctype: int = int(cn["type"])
			if ctype == NodeType.REST or ctype == NodeType.SHOP:
				for tid_v: Variant in (cn["next"] as Array):
					var tn: Dictionary = nodes[int(tid_v)] as Dictionary
					if int(tn["type"]) == ctype and int(tn["floor"]) < TOTAL_FLOORS - 2:
						tn["type"] = NodeType.COMBAT
						tn["subtitle"] = room_subtitle(NodeType.COMBAT, int(tn["variant"]))

	# Connect every Floor 5 node -> Boss (Floor 6)
	for cid_v: Variant in (floors[TOTAL_FLOORS - 2] as Array):
		var exits_boss: Array[int] = [boss_id]
		(nodes[int(cid_v)] as Dictionary)["next"] = exits_boss

func _add_node(nid: int, fl: int, col: int, ntype: int, variant: int) -> int:
	nodes[nid] = {
		"id": nid,
		"floor": fl,
		"col": col,
		"type": ntype,
		"variant": absi(variant),
		"subtitle": room_subtitle(ntype, absi(variant)),
		"next": [] as Array[int],
	}
	return nid

func _pick_node_type(fl: int, _col: int, rng: RandomNumberGenerator) -> int:
	if fl == 1:
		return NodeType.PARKOUR if rng.randf() < 0.35 else NodeType.COMBAT
	if fl == TOTAL_FLOORS - 2:
		var pre_r: float = rng.randf()
		if pre_r < 0.42: return NodeType.REST
		if pre_r < 0.72: return NodeType.SHOP
		return NodeType.ELITE
	var r: float = rng.randf()
	if fl == 2:
		if r < 0.36: return NodeType.COMBAT
		if r < 0.58: return NodeType.PARKOUR
		if r < 0.76: return NodeType.SHOP
		if r < 0.90: return NodeType.ELITE
		return NodeType.TREASURE
	if r < 0.30: return NodeType.COMBAT
	if r < 0.48: return NodeType.PARKOUR
	if r < 0.66: return NodeType.ELITE
	if r < 0.80: return NodeType.SHOP
	if r < 0.92: return NodeType.REST
	return NodeType.TREASURE

func _ensure_floor_type_in_range(min_fl: int, max_fl: int, wanted: int, rng: RandomNumberGenerator) -> void:
	for fl: int in range(min_fl, max_fl + 1):
		for nid_v: Variant in (floors[fl] as Array):
			if int((nodes[int(nid_v)] as Dictionary)["type"]) == wanted:
				return
	# Pick a candidate node that isn't already a unique special type if possible
	var candidates: Array[int] = []
	for fl: int in range(min_fl, max_fl + 1):
		for nid_v: Variant in (floors[fl] as Array):
			var t: int = int((nodes[int(nid_v)] as Dictionary)["type"])
			if t == NodeType.COMBAT or t == NodeType.REST:
				candidates.append(int(nid_v))
	var target_id: int = 0
	if not candidates.is_empty():
		target_id = candidates[rng.randi_range(0, candidates.size() - 1)]
	else:
		var pick_fl: int = rng.randi_range(min_fl, max_fl)
		var f_arr: Array = floors[pick_fl] as Array
		target_id = int(f_arr[rng.randi_range(0, f_arr.size() - 1)])
	var nd: Dictionary = nodes[target_id] as Dictionary
	nd["type"] = wanted
	nd["subtitle"] = room_subtitle(wanted, int(nd["variant"]))

func _enforce_pre_boss_floor(rng: RandomNumberGenerator) -> void:
	var pre: Array = floors[TOTAL_FLOORS - 2] as Array
	if pre.is_empty():
		return
	var rest_idx: int = rng.randi_range(0, pre.size() - 1)
	var rest_nd: Dictionary = nodes[int(pre[rest_idx])] as Dictionary
	rest_nd["type"] = NodeType.REST
	rest_nd["subtitle"] = room_subtitle(NodeType.REST, int(rest_nd["variant"]))
	if pre.size() >= 2:
		var other_idx: int = (rest_idx + 1) % pre.size()
		var other_nd: Dictionary = nodes[int(pre[other_idx])] as Dictionary
		other_nd["type"] = NodeType.ELITE
		other_nd["subtitle"] = room_subtitle(NodeType.ELITE, int(other_nd["variant"]))

func get_node_data(nid: int) -> Dictionary:
	return (nodes.get(nid, {}) as Dictionary)

func get_exits(nid: int) -> Array[int]:
	var out: Array[int] = []
	var nd: Dictionary = get_node_data(nid)
	if nd.is_empty():
		return out
	for eid_v: Variant in (nd.get("next", []) as Array):
		out.append(int(eid_v))
	return out
