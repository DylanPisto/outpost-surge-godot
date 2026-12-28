class_name EnemyDamageParts
extends Node3D
## Unique per-enemy destructible armor plates & exposed glowing cores / melty weakspots
## across all 16 Outpost Surge enemies (Foundry 0-4, Canopy 5-10, Belfry 11-15).
##
## - Intact armor plates sit visibly on each enemy's body and crack/glow as they take hits.
## - Plates break either from direct localized hits OR at progressive HP thresholds so every
##   enemy visibly sheds physical armor during combat.
## - Breaking a plate launches a tumbling 3D debris chunk + shatter shards and pops open a
##   unique glowing core or dripping melty weakspot underneath.
## - Shooting an exposed core/melty area triggers a BIG MEGA-CRIT (2.2x - 2.65x damage).

const CRIT_BASE_MULT: float = 1.5

var enemy_kind: int = 0
var body_radius: float = 0.5
var body_height: float = 2.0
var enemy_max_hp: float = 200.0
var _parts: Array[Dictionary] = []
var _core_light: OmniLight3D = null
var _pulse_t: float = 0.0
var _ambient_fx_accum: float = 0.0
var _ambient_toggle: int = 0
var _dead: bool = false
var _cloaked: bool = false

class _DebrisChunk extends Node3D:
	var vel: Vector3 = Vector3.ZERO
	var ang_vel: Vector3 = Vector3.ZERO
	var floor_y: float = 0.05
	var age: float = 0.0
	var max_life: float = 2.1
	var bounces: int = 0
	var base_scale: Vector3 = Vector3.ONE

	func _process(delta: float) -> void:
		age += delta
		if age >= max_life:
			queue_free()
			return
		vel.y -= 21.0 * delta
		global_position += vel * delta
		rotate_x(ang_vel.x * delta)
		rotate_y(ang_vel.y * delta)
		rotate_z(ang_vel.z * delta)
		if global_position.y <= floor_y:
			global_position.y = floor_y
			if absf(vel.y) > 1.2 and bounces < 3:
				vel.y = absf(vel.y) * 0.36
				vel.x *= 0.62
				vel.z *= 0.62
				ang_vel *= 0.58
				bounces += 1
			else:
				vel.y = 0.0
				vel.x = lerpf(vel.x, 0.0, clampf(delta * 8.0, 0.0, 1.0))
				vel.z = lerpf(vel.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))
				ang_vel = ang_vel.lerp(Vector3.ZERO, clampf(delta * 7.0, 0.0, 1.0))
		if age > max_life * 0.68:
			var t: float = clampf((age - max_life * 0.68) / (max_life * 0.32), 0.0, 1.0)
			scale = base_scale * maxf(0.01, 1.0 - t)

func setup(p_kind: int, p_rad: float, p_height: float, p_max_hp: float) -> void:
	enemy_kind = p_kind
	body_radius = maxf(0.32, p_rad)
	body_height = maxf(0.85, p_height)
	enemy_max_hp = maxf(40.0, p_max_hp)
	_dead = false
	_parts.clear()
	for child: Node in get_children():
		child.queue_free()

	var specs: Array[Dictionary] = get_profile_for_kind(enemy_kind)
	var first_core_col: Color = Color(1.0, 0.55, 0.15)
	for i: int in range(specs.size()):
		var spec: Dictionary = specs[i]
		if i == 0:
			first_core_col = spec["core_color"] as Color
		var part: Dictionary = _build_part_entry(i, spec)
		_parts.append(part)

	_core_light = OmniLight3D.new()
	_core_light.name = "ExposedCoreLight"
	_core_light.position = Vector3(0.0, body_height * 0.56, -body_radius * 0.65)
	_core_light.omni_range = 3.2 + body_radius * 2.2
	_core_light.light_color = first_core_col
	_core_light.light_energy = 0.0
	add_child(_core_light)

func get_part_count() -> int:
	return _parts.size()

func get_broken_count() -> int:
	var n: int = 0
	for p: Dictionary in _parts:
		if bool(p["broken"]):
			n += 1
	return n

func is_part_broken(idx: int) -> bool:
	if idx < 0 or idx >= _parts.size():
		return false
	return bool(_parts[idx]["broken"])

func is_part_broken_by_id(part_id: String) -> bool:
	for p: Dictionary in _parts:
		if str(p["id"]) == part_id:
			return bool(p["broken"])
	return false

func get_part_world_pos(idx: int) -> Vector3:
	if idx < 0 or idx >= _parts.size():
		return global_position + Vector3(0.0, body_height * 0.5, 0.0)
	var anchor: Node3D = _parts[idx]["anchor"] as Node3D
	if anchor != null and is_instance_valid(anchor):
		return anchor.global_position
	return global_position + Vector3(0.0, body_height * 0.5, 0.0)

func get_part_spec_summary(idx: int) -> Dictionary:
	if idx < 0 or idx >= _parts.size():
		return {}
	var p: Dictionary = _parts[idx]
	return {
		"id": str(p["id"]),
		"label": str(p["label"]),
		"core_label": str(p["core_label"]),
		"armor_style": str(p["armor_style"]),
		"core_style": str(p["core_style"]),
		"crit_mult": float(p["crit_mult"]),
		"broken": bool(p["broken"]),
	}

func set_cloaked(on: bool) -> void:
	_cloaked = on
	for p: Dictionary in _parts:
		var a_node: Node3D = p["armor_node"] as Node3D
		if a_node != null:
			for c: Node in a_node.get_children():
				if c is MeshInstance3D:
					(c as MeshInstance3D).transparency = 0.85 if on else 0.0
		var c_node: Node3D = p["core_node"] as Node3D
		if c_node != null:
			for c2: Node in c_node.get_children():
				if c2 is MeshInstance3D:
					(c2 as MeshInstance3D).transparency = 0.78 if on else 0.0

func set_dead() -> void:
	_dead = true
	if _core_light != null:
		_core_light.light_energy = 0.0

func is_point_exposed_core(world_hit_pos: Vector3) -> bool:
	return find_exposed_core_index(world_hit_pos) >= 0

func find_exposed_core_index(world_hit_pos: Vector3) -> int:
	if world_hit_pos == Vector3.ZERO or _parts.is_empty():
		return -1
	var best_idx: int = -1
	var best_d: float = 1.0e9
	for i: int in range(_parts.size()):
		var p: Dictionary = _parts[i]
		if not bool(p["broken"]):
			continue
		var wp: Vector3 = get_part_world_pos(i)
		var rad: float = float(p["hit_radius"])
		var d: float = wp.distance_to(world_hit_pos)
		if d <= rad and d < best_d:
			best_d = d
			best_idx = i
	return best_idx

func evaluate_hit(hit_pos: Vector3, raw_amount: float, cur_health: float, max_health: float) -> Dictionary:
	## Called on authority host inside FoundryEnemy.take_damage().
	## Returns:
	##   exposed_core_hit: bool
	##   core_idx: int
	##   core_mult: float (total crit multiplier when exposed core is hit, e.g. 2.45)
	##   core_label: String
	##   core_color: Color
	##   newly_broken: Array[int] (indices of plates broken by this hit)
	var result: Dictionary = {
		"exposed_core_hit": false,
		"core_idx": -1,
		"core_mult": 1.0,
		"core_label": "",
		"core_color": Color(1.0, 0.55, 0.15),
		"newly_broken": [] as Array[int],
		"part_damaged_idx": -1,
		"part_hp_ratio": 1.0,
	}
	if raw_amount <= 0.01 or _parts.is_empty():
		return result

	# 1. Check if shot struck an ALREADY-EXPOSED glowing core / melty area!
	var core_idx: int = find_exposed_core_index(hit_pos)
	if core_idx >= 0:
		var cp: Dictionary = _parts[core_idx]
		result["exposed_core_hit"] = true
		result["core_idx"] = core_idx
		result["core_mult"] = float(cp["crit_mult"])
		result["core_label"] = str(cp["core_label"])
		result["core_color"] = cp["core_color"] as Color

	# 2. Direct damage to nearest INTACT armor plate if hit_pos is close to one
	var broken_list: Array[int] = []
	if hit_pos != Vector3.ZERO and core_idx < 0:
		var best_intact: int = -1
		var best_dist: float = 1.0e9
		for i: int in range(_parts.size()):
			var p: Dictionary = _parts[i]
			if bool(p["broken"]):
				continue
			var wp: Vector3 = get_part_world_pos(i)
			var d: float = wp.distance_to(hit_pos)
			var r: float = float(p["hit_radius"]) * 1.15
			if d <= r and d < best_dist:
				best_dist = d
				best_intact = i
		if best_intact >= 0:
			var tp: Dictionary = _parts[best_intact]
			var new_hp: float = maxf(0.0, float(tp["hp"]) - raw_amount)
			tp["hp"] = new_hp
			var ratio: float = new_hp / maxf(1.0, float(tp["max_hp"]))
			result["part_damaged_idx"] = best_intact
			result["part_hp_ratio"] = ratio
			if new_hp <= 0.01:
				broken_list.append(best_intact)

	# 3. Progressive HP-threshold fallback so sustained combat / AoE / DoTs also shed armor!
	var projected_hp: float = maxf(0.0, cur_health - raw_amount)
	var hp_frac: float = projected_hp / maxf(1.0, max_health)
	for i: int in range(_parts.size()):
		var p: Dictionary = _parts[i]
		if bool(p["broken"]) or broken_list.has(i):
			continue
		var thresh: float = float(p["hp_threshold"])
		if hp_frac <= thresh:
			broken_list.append(i)
			# Break at most 1 threshold plate per single hit unless massive overkill
			if raw_amount < max_health * 0.45:
				break

	result["newly_broken"] = broken_list
	return result

func apply_part_crack_visual(part_idx: int, hp_ratio: float) -> void:
	if part_idx < 0 or part_idx >= _parts.size():
		return
	var p: Dictionary = _parts[part_idx]
	if bool(p["broken"]):
		return
	p["crack_shake"] = 0.14
	var mat: StandardMaterial3D = p["armor_mat"] as StandardMaterial3D
	if mat != null and hp_ratio < 0.72:
		var heat: float = clampf((0.72 - hp_ratio) / 0.72, 0.0, 1.0)
		mat.emission_enabled = true
		mat.emission = (p["core_color"] as Color).lerp(Color(1.0, 0.85, 0.45), 0.35)
		mat.emission_energy_multiplier = 0.35 + heat * 1.45

func break_part(part_idx: int, hit_dir: Vector3, world_parent: Node, floor_y: float) -> Dictionary:
	if part_idx < 0 or part_idx >= _parts.size():
		return {}
	var p: Dictionary = _parts[part_idx]
	if bool(p["broken"]):
		return {}
	p["broken"] = true
	p["hp"] = 0.0
	p["expose_pop"] = 1.0

	var armor_node: Node3D = p["armor_node"] as Node3D
	var core_node: Node3D = p["core_node"] as Node3D
	var anchor: Node3D = p["anchor"] as Node3D
	var world_pos: Vector3 = anchor.global_position if anchor != null else global_position

	# Launch flying tumbling physical debris copy of this exact armor piece!
	if armor_node != null:
		if world_parent != null and is_instance_valid(world_parent):
			_spawn_falling_debris(p, armor_node.global_transform, hit_dir, world_parent, floor_y)
		armor_node.visible = false

	# Reveal the unique glowing exposed core / melty weakspot underneath!
	if core_node != null:
		core_node.visible = true
		core_node.scale = Vector3.ONE * 1.42

	# Update localized exposed core glow light
	if _core_light != null:
		_core_light.light_color = p["core_color"] as Color
		_core_light.light_energy = clampf(1.35 + float(get_broken_count()) * 0.45, 0.0, 3.2)

	# Burst VFX + full biome elemental shatter (smoke, melting wax, glowing green ooze, stone/metal chunks)
	if world_parent != null and is_instance_valid(world_parent):
		var burst_col: Color = p["core_color"] as Color
		var sz: Vector3 = p["size"] as Vector3
		var b_rad: float = clampf(sz.length() * 1.8, 0.75, 2.6)
		VfxManager.spawn_burst(world_parent, world_pos, burst_col, 0.22, b_rad, 0.28)
		VfxManager.spawn_burst(world_parent, world_pos, p["armor_color"] as Color, 0.16, b_rad * 0.75, 0.20)
		var sig: Dictionary = get_element_signature(enemy_kind)
		var out_d: Vector3 = hit_dir.normalized() if hit_dir.length_squared() > 0.01 else Vector3(1.0, 0.0, 0.0)
		var smoke_col: Color = sig["smoke_color"] as Color
		var smoke_glow: Color = sig["smoke_glow"] as Color
		VfxManager.spawn_smoke_plume(world_parent, world_pos, smoke_col, 4, clampf(0.85 + body_radius * 0.45, 0.85, 1.9), 2.0, 1.05, smoke_glow)
		if bool(sig["has_wax"]):
			VfxManager.spawn_melting_wax_splatter(world_parent, world_pos, out_d, floor_y, 5, 1.15)
		if bool(sig["has_ooze"]):
			VfxManager.spawn_green_ooze_splatter(world_parent, world_pos, out_d, floor_y, 5, 1.15)
		var c_kind: String = str(sig["chunk_kind"])
		VfxManager.spawn_material_chunks(world_parent, world_pos, out_d, floor_y, c_kind, p["armor_color"] as Color, burst_col, 4, 1.18)
		var sec_kind: String = str(sig["secondary_chunk_kind"])
		if not sec_kind.is_empty():
			VfxManager.spawn_material_chunks(world_parent, world_pos, out_d, floor_y, sec_kind, sig["chunk_accent"] as Color, burst_col, 2, 1.05)

	return {
		"label": str(p["label"]),
		"core_label": str(p["core_label"]),
		"core_color": p["core_color"] as Color,
		"world_pos": world_pos,
	}

func emit_hit_elements(hit_pos: Vector3, out_dir: Vector3, world_parent: Node, floor_y: float, is_core_crit: bool = false, power: float = 1.0) -> void:
	## Called when the enemy takes damage to shed real elemental FX:
	## billowing smoke, melting wax splatters, glowing green ooze splatters, and chunks of stone / metal / bark!
	if world_parent == null or not is_instance_valid(world_parent):
		return
	var sig: Dictionary = get_element_signature(enemy_kind)
	var pos: Vector3 = hit_pos if hit_pos != Vector3.ZERO else (global_position + Vector3(0.0, body_height * 0.55, 0.0))
	var dir_n: Vector3 = out_dir.normalized() if out_dir.length_squared() > 0.01 else Vector3(1.0, 0.0, 0.0)
	var pwr: float = clampf(power * (1.28 if is_core_crit else 1.0), 0.72, 1.55)

	# 1. Smoke plume (dark furnace soot, green bioluminescent vapor, or stone-dust cloud)
	var smoke_cnt: int = 3 if is_core_crit else 2
	VfxManager.spawn_smoke_plume(
		world_parent,
		pos,
		sig["smoke_color"] as Color,
		smoke_cnt,
		clampf(0.68 + body_radius * 0.30, 0.70, 1.50) * (1.2 if is_core_crit else 1.0),
		1.75 if is_core_crit else 1.45,
		0.90 if is_core_crit else 0.72,
		sig["smoke_glow"] as Color
	)

	# 2. Melting wax splatter (Foundry enemies)
	if bool(sig["has_wax"]):
		VfxManager.spawn_melting_wax_splatter(world_parent, pos, dir_n, floor_y, 4 if is_core_crit else 2, pwr)

	# 3. Glowing green ooze splatter (Canopy beasts, Arbor Fabricator, & Medic cauterizer)
	if bool(sig["has_ooze"]):
		VfxManager.spawn_green_ooze_splatter(world_parent, pos, dir_n, floor_y, 4 if is_core_crit else 2, pwr)

	# 4. Physical tumbling chunks of metal, stone, or petrified bark
	var c_kind: String = str(sig["chunk_kind"])
	var c_cnt: int = 3 if is_core_crit else 2
	VfxManager.spawn_material_chunks(
		world_parent, pos, dir_n, floor_y, c_kind,
		sig["chunk_color"] as Color, sig["chunk_accent"] as Color, c_cnt, pwr
	)
	if is_core_crit:
		var sec_kind: String = str(sig["secondary_chunk_kind"])
		if not sec_kind.is_empty():
			VfxManager.spawn_material_chunks(
				world_parent, pos, dir_n, floor_y, sec_kind,
				sig["chunk_accent"] as Color, sig["chunk_color"] as Color, 2, pwr
			)

static func get_element_signature(p_kind: int) -> Dictionary:
	## Unique elemental damage signature per enemy across all 16 kinds:
	## - Foundry (0..4): furnace smoke + melting wax + hot metal chunks (Medic adds green bio-ooze!)
	## - Canopy (5..10): glowing green ooze + green vapor smoke + bark/moss-stone/CNC metal chunks
	## - Belfry (11..15): carved stone chunks + stone-dust/gold smoke + gold-metal rune shards
	match p_kind:
		0, 1, 3, 4: # Candle Archer, Sapper, Brute, Candle-Weaver
			return {
				"smoke_color": Color(0.18, 0.16, 0.15),
				"smoke_glow": Color(1.0, 0.44, 0.08, 0.42),
				"has_wax": true,
				"has_ooze": false,
				"chunk_kind": "metal",
				"secondary_chunk_kind": "",
				"chunk_color": Color(0.38, 0.32, 0.24) if p_kind != 3 else Color(0.24, 0.25, 0.28),
				"chunk_accent": Color(1.0, 0.54, 0.12),
			}
		2: # Candle Medic — copper alembic metal + melting wax + glowing green medicinal ooze
			return {
				"smoke_color": Color(0.22, 0.26, 0.20),
				"smoke_glow": Color(0.45, 0.96, 0.36, 0.45),
				"has_wax": true,
				"has_ooze": true,
				"chunk_kind": "metal",
				"secondary_chunk_kind": "",
				"chunk_color": Color(0.70, 0.40, 0.24),
				"chunk_accent": Color(0.48, 1.0, 0.44),
			}
		6: # Forest Bear — moss-stone chunks + glowing green ooze + spore smoke
			return {
				"smoke_color": Color(0.18, 0.32, 0.20),
				"smoke_glow": Color(0.26, 1.0, 0.38, 0.50),
				"has_wax": false,
				"has_ooze": true,
				"chunk_kind": "stone",
				"secondary_chunk_kind": "bark",
				"chunk_color": Color(0.28, 0.34, 0.24),
				"chunk_accent": Color(0.32, 1.0, 0.42),
			}
		10: # Arbor Fabricator (Boss) — CNC alloy metal chunks + glowing green ooze + overheated reactor smoke
			return {
				"smoke_color": Color(0.16, 0.26, 0.18),
				"smoke_glow": Color(0.24, 1.0, 0.44, 0.55),
				"has_wax": false,
				"has_ooze": true,
				"chunk_kind": "metal",
				"secondary_chunk_kind": "stone",
				"chunk_color": Color(0.22, 0.32, 0.24),
				"chunk_accent": Color(0.36, 1.0, 0.42),
			}
		5, 7, 8, 9: # Stag, Boar, Lynx, Hawk — glowing green ooze + green mist smoke + bark/chitin chunks
			return {
				"smoke_color": Color(0.18, 0.30, 0.22),
				"smoke_glow": Color(0.22, 1.0, 0.46, 0.46),
				"has_wax": false,
				"has_ooze": true,
				"chunk_kind": "bark",
				"secondary_chunk_kind": "",
				"chunk_color": Color(0.30, 0.24, 0.17) if p_kind != 8 else Color(0.16, 0.22, 0.24),
				"chunk_accent": Color(0.28, 1.0, 0.48),
			}
		11, 12, 13, 14, 15: # Belfry Gargoyles & Stone Archdemon — carved stone boulders + stone-dust/gold smoke + gold metal trim
			return {
				"smoke_color": Color(0.46, 0.42, 0.34),
				"smoke_glow": Color(1.0, 0.78, 0.22, 0.38),
				"has_wax": false,
				"has_ooze": false,
				"chunk_kind": "stone",
				"secondary_chunk_kind": "metal",
				"chunk_color": Color(0.54, 0.48, 0.36),
				"chunk_accent": Color(0.96, 0.78, 0.24),
			}
		_:
			return {
				"smoke_color": Color(0.24, 0.22, 0.20),
				"smoke_glow": Color(1.0, 0.50, 0.14, 0.35),
				"has_wax": true,
				"has_ooze": false,
				"chunk_kind": "metal",
				"secondary_chunk_kind": "",
				"chunk_color": Color(0.38, 0.38, 0.40),
				"chunk_accent": Color(1.0, 0.52, 0.14),
			}

func tick(delta: float, hp_fraction: float, world_parent: Node = null, floor_y: float = 0.0) -> void:
	_pulse_t += delta
	if _dead:
		for p: Dictionary in _parts:
			if bool(p["broken"]):
				var cmat: StandardMaterial3D = p["core_mat"] as StandardMaterial3D
				if cmat != null:
					cmat.emission_energy_multiplier = lerpf(cmat.emission_energy_multiplier, 0.15, clampf(delta * 3.0, 0.0, 1.0))
		return

	var urgency: float = 1.0 + (1.0 - clampf(hp_fraction, 0.0, 1.0)) * 1.4
	var any_broken: bool = false
	var first_broken_pos: Vector3 = Vector3.ZERO
	for i: int in range(_parts.size()):
		var p: Dictionary = _parts[i]
		var anchor: Node3D = p["anchor"] as Node3D
		if not bool(p["broken"]):
			# Intact plate crack micro-shake on impact
			var sh: float = float(p["crack_shake"])
			if sh > 0.0:
				sh = maxf(0.0, sh - delta)
				p["crack_shake"] = sh
				var a_node: Node3D = p["armor_node"] as Node3D
				if a_node != null:
					a_node.position = Vector3(sin(_pulse_t * 68.0) * 0.035, cos(_pulse_t * 54.0) * 0.025, 0.0) * (sh / 0.14)
			continue

		any_broken = true
		if first_broken_pos == Vector3.ZERO and anchor != null:
			first_broken_pos = anchor.global_position
		var core_node: Node3D = p["core_node"] as Node3D
		if core_node != null:
			var pop: float = float(p["expose_pop"])
			if pop > 0.0:
				pop = maxf(0.0, pop - delta * 4.5)
				p["expose_pop"] = pop
			var wave: float = sin(_pulse_t * (5.2 * urgency) + float(i) * 1.7)
			var base_s: float = 1.0 + pop * 0.42 + wave * 0.075
			core_node.scale = Vector3.ONE * base_s

			var cmat: StandardMaterial3D = p["core_mat"] as StandardMaterial3D
			if cmat != null:
				cmat.emission_energy_multiplier = 2.4 + wave * 0.85 + (1.0 - clampf(hp_fraction, 0.0, 1.0)) * 0.9

			# Animate spinning rings on reactor / crucible / bell cores
			var spinner: Node3D = p.get("spinner_node", null) as Node3D
			if spinner != null and is_instance_valid(spinner):
				spinner.rotate_z(delta * (2.6 * urgency))
				spinner.rotate_x(delta * (1.1 * urgency))

			# Animate dripping melty globules on melty wax / resin / furnace / magma zones
			var drips: Array = p.get("drip_nodes", []) as Array
			for di: int in range(drips.size()):
				var drip: MeshInstance3D = drips[di] as MeshInstance3D
				if drip == null or not is_instance_valid(drip):
					continue
				var phase: float = fmod(_pulse_t * (0.95 + float(di) * 0.23) + float(i) * 0.41 + float(di) * 0.37, 1.0)
				var start_x: float = (float(di) - float(drips.size() - 1) * 0.5) * float(p["drip_spread"])
				drip.position = Vector3(start_x, -phase * float(p["drip_drop"]), 0.03 * sin(phase * PI))
				var ds: float = sin(phase * PI)
				drip.scale = Vector3(0.75 + ds * 0.35, 1.0 + phase * 0.85, 0.75 + ds * 0.35) * maxf(0.08, ds)

		if anchor != null and _core_light != null and i == 0:
			_core_light.position = anchor.position

	if _core_light != null and any_broken:
		_core_light.light_energy = (1.45 + sin(_pulse_t * 6.0 * urgency) * 0.35) * (0.25 if _cloaked else 1.0)

	# Continuous world-space elemental trail when enemy is damaged (<82% HP) or has exposed cores!
	if world_parent != null and is_instance_valid(world_parent) and not _cloaked and (any_broken or hp_fraction < 0.82):
		var interval: float = 0.26 if (any_broken and hp_fraction < 0.45) else (0.38 if any_broken else 0.58)
		_ambient_fx_accum += delta
		if _ambient_fx_accum >= interval:
			_ambient_fx_accum = 0.0
			_ambient_toggle += 1
			var emit_pos: Vector3 = first_broken_pos if first_broken_pos != Vector3.ZERO else (global_position + Vector3(0.0, body_height * 0.58, 0.0))
			var sig: Dictionary = get_element_signature(enemy_kind)
			var out_d: Vector3 = Vector3(randf_range(-1.0, 1.0), 0.1, randf_range(-1.0, 1.0)).normalized()
			if _ambient_toggle % 2 == 0:
				# Rising smoke / green vapor / stone dust from wounded body
				VfxManager.spawn_smoke_plume(
					world_parent, emit_pos, sig["smoke_color"] as Color, 1,
					clampf(0.55 + body_radius * 0.25, 0.55, 1.25), 1.55, 0.78, sig["smoke_glow"] as Color
				)
			else:
				# Dripping melting wax, dripping glowing green ooze, or crumbling stone crumbs onto floor
				if bool(sig["has_wax"]):
					VfxManager.spawn_melting_wax_splatter(world_parent, emit_pos, out_d, floor_y, 1, 0.42)
				elif bool(sig["has_ooze"]):
					VfxManager.spawn_green_ooze_splatter(world_parent, emit_pos, out_d, floor_y, 1, 0.42)
				else:
					VfxManager.spawn_material_chunks(world_parent, emit_pos, out_d, floor_y, str(sig["chunk_kind"]), sig["chunk_color"] as Color, sig["chunk_accent"] as Color, 1, 0.45)

# --------------------------------------------------------------------------------------------
# Physical Debris Spawner
# --------------------------------------------------------------------------------------------

func _spawn_falling_debris(part: Dictionary, start_xf: Transform3D, hit_dir: Vector3, world_parent: Node, floor_y: float) -> void:
	var out_dir: Vector3 = hit_dir
	if out_dir.length_squared() < 0.01:
		out_dir = (start_xf.origin - global_position)
		out_dir.y = 0.0
	if out_dir.length_squared() < 0.01:
		out_dir = Vector3(1.0, 0.0, 0.0)
	out_dir = out_dir.normalized()

	var sz: Vector3 = part["size"] as Vector3
	var main_chunk: _DebrisChunk = _DebrisChunk.new()
	main_chunk.name = "ArmorDebris_%s" % str(part["id"])
	main_chunk.floor_y = floor_y + maxf(0.06, sz.y * 0.22)
	main_chunk.max_life = 2.35
	var spread_side: Vector3 = Vector3(-out_dir.z, 0.0, out_dir.x) * randf_range(-1.8, 1.8)
	main_chunk.vel = out_dir * randf_range(4.2, 7.0) + spread_side + Vector3(0.0, randf_range(3.8, 6.2), 0.0)
	main_chunk.ang_vel = Vector3(randf_range(-9.5, 9.5), randf_range(-8.5, 8.5), randf_range(-9.5, 9.5))

	var deb_mat: StandardMaterial3D = (part["armor_mat"] as StandardMaterial3D).duplicate() as StandardMaterial3D
	deb_mat.emission_enabled = true
	deb_mat.emission = (part["core_color"] as Color) * 0.65
	deb_mat.emission_energy_multiplier = 0.9
	var trim_mat: StandardMaterial3D = (part["trim_mat"] as StandardMaterial3D).duplicate() as StandardMaterial3D
	_populate_armor_geometry(main_chunk, str(part["armor_style"]), sz, deb_mat, trim_mat)
	world_parent.add_child(main_chunk)
	main_chunk.global_transform = start_xf
	main_chunk.base_scale = main_chunk.scale

	# Spawn 3 smaller shattered shrapnel / stone / bark / brass splinters!
	for si: int in range(3):
		var shard: _DebrisChunk = _DebrisChunk.new()
		shard.floor_y = floor_y + 0.04
		shard.max_life = randf_range(1.15, 1.75)
		var shard_mi: MeshInstance3D = MeshInstance3D.new()
		var sbox: BoxMesh = BoxMesh.new()
		var sc: float = randf_range(0.20, 0.36)
		sbox.size = Vector3(sz.x * sc, sz.y * sc, maxf(0.05, sz.z * sc * 0.7))
		shard_mi.mesh = sbox
		shard_mi.material_override = trim_mat if si == 0 else deb_mat
		shard.add_child(shard_mi)
		var s_dir: Vector3 = (out_dir + Vector3(randf_range(-0.85, 0.85), randf_range(0.35, 1.1), randf_range(-0.85, 0.85))).normalized()
		shard.vel = s_dir * randf_range(5.5, 9.5) + Vector3(0.0, randf_range(2.2, 4.5), 0.0)
		shard.ang_vel = Vector3(randf_range(-16.0, 16.0), randf_range(-16.0, 16.0), randf_range(-16.0, 16.0))
		world_parent.add_child(shard)
		shard.global_position = start_xf.origin + Vector3(randf_range(-0.15, 0.15), randf_range(-0.15, 0.15), randf_range(-0.15, 0.15))
		shard.base_scale = Vector3.ONE

# --------------------------------------------------------------------------------------------
# Part Construction (Armor + Exposed Core / Melty Weakspot)
# --------------------------------------------------------------------------------------------

func _build_part_entry(idx: int, spec: Dictionary) -> Dictionary:
	var off_n: Vector3 = spec["offset"] as Vector3
	var sz_n: Vector3 = spec["size"] as Vector3
	var rot_d: Vector3 = spec["rot_deg"] as Vector3
	var local_pos: Vector3 = Vector3(off_n.x * body_radius, off_n.y * body_height, off_n.z * body_radius)
	var sz: Vector3 = Vector3(
		maxf(0.14, sz_n.x * body_radius),
		maxf(0.14, sz_n.y * body_height),
		maxf(0.09, sz_n.z * body_radius)
	)

	var anchor: Node3D = Node3D.new()
	anchor.name = "Part_%d_%s" % [idx, str(spec["id"])]
	anchor.position = local_pos
	anchor.rotation_degrees = rot_d
	add_child(anchor)

	var armor_mat: StandardMaterial3D = StandardMaterial3D.new()
	armor_mat.albedo_color = spec["armor_color"] as Color
	armor_mat.metallic = float(spec["armor_metallic"])
	armor_mat.roughness = float(spec["armor_roughness"])

	var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_mat.albedo_color = spec["trim_color"] as Color
	trim_mat.metallic = minf(1.0, float(spec["armor_metallic"]) + 0.18)
	trim_mat.roughness = maxf(0.18, float(spec["armor_roughness"]) - 0.12)

	var armor_node: Node3D = Node3D.new()
	armor_node.name = "Armor"
	anchor.add_child(armor_node)
	_populate_armor_geometry(armor_node, str(spec["armor_style"]), sz, armor_mat, trim_mat)

	var core_col: Color = spec["core_color"] as Color
	var core_acc: Color = spec["core_accent"] as Color
	var core_mat: StandardMaterial3D = StandardMaterial3D.new()
	core_mat.albedo_color = core_col.lightened(0.25)
	core_mat.roughness = 0.24
	core_mat.emission_enabled = true
	core_mat.emission = core_col
	core_mat.emission_energy_multiplier = 2.6

	var accent_mat: StandardMaterial3D = StandardMaterial3D.new()
	accent_mat.albedo_color = core_acc.lightened(0.35)
	accent_mat.roughness = 0.18
	accent_mat.emission_enabled = true
	accent_mat.emission = core_acc
	accent_mat.emission_energy_multiplier = 3.2

	var core_node: Node3D = Node3D.new()
	core_node.name = "ExposedCore"
	core_node.visible = false
	anchor.add_child(core_node)

	var core_extras: Dictionary = _populate_core_geometry(core_node, str(spec["core_style"]), sz, core_mat, accent_mat, trim_mat)
	var part_max_hp: float = maxf(18.0, enemy_max_hp * float(spec["hp_frac"]))
	var hit_rad: float = maxf(0.42, body_radius * float(spec["hit_radius_scale"]))

	return {
		"idx": idx,
		"id": str(spec["id"]),
		"label": str(spec["label"]),
		"core_label": str(spec["core_label"]),
		"armor_style": str(spec["armor_style"]),
		"core_style": str(spec["core_style"]),
		"armor_color": spec["armor_color"] as Color,
		"core_color": core_col,
		"size": sz,
		"hp": part_max_hp,
		"max_hp": part_max_hp,
		"hp_threshold": float(spec["hp_threshold"]),
		"hit_radius": hit_rad,
		"crit_mult": float(spec["crit_mult"]),
		"broken": false,
		"crack_shake": 0.0,
		"expose_pop": 0.0,
		"anchor": anchor,
		"armor_node": armor_node,
		"core_node": core_node,
		"armor_mat": armor_mat,
		"trim_mat": trim_mat,
		"core_mat": core_mat,
		"spinner_node": core_extras.get("spinner", null),
		"drip_nodes": core_extras.get("drips", []),
		"drip_spread": maxf(0.08, sz.x * 0.28),
		"drip_drop": maxf(0.24, sz.y * 0.95),
	}

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 10) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_sphere(parent: Node3D, rad: float, pos: Vector3, mat: Material, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.position = pos
	mi.scale = scale_v
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _populate_armor_geometry(parent: Node3D, style: String, sz: Vector3, main_mat: Material, trim_mat: Material) -> void:
	match style:
		"brass_hood":
			_add_box(parent, Vector3(sz.x, sz.y * 0.65, sz.z), Vector3.ZERO, main_mat)
			_add_box(parent, Vector3(sz.x * 1.12, sz.y * 0.22, sz.z * 1.25), Vector3(0.0, sz.y * 0.34, -sz.z * 0.12), trim_mat, Vector3(14.0, 0.0, 0.0))
			_add_box(parent, Vector3(sz.x * 0.22, sz.y * 0.85, sz.z * 1.15), Vector3(-sz.x * 0.45, -sz.y * 0.05, 0.0), trim_mat, Vector3(0.0, 0.0, 10.0))
			_add_box(parent, Vector3(sz.x * 0.22, sz.y * 0.85, sz.z * 1.15), Vector3(sz.x * 0.45, -sz.y * 0.05, 0.0), trim_mat, Vector3(0.0, 0.0, -10.0))
		"wax_pauldron":
			_add_sphere(parent, maxf(sz.x, sz.y) * 0.48, Vector3.ZERO, main_mat, Vector3(1.1, 0.72, 0.82))
			_add_box(parent, Vector3(sz.x * 1.05, sz.y * 0.20, sz.z * 0.95), Vector3(0.0, -sz.y * 0.24, 0.0), trim_mat)
		"barrel_bands":
			_add_cyl(parent, sz.x * 0.52, sz.x * 0.56, sz.y * 0.96, Vector3.ZERO, main_mat, Vector3.ZERO, 12)
			_add_cyl(parent, sz.x * 0.58, sz.x * 0.58, sz.y * 0.16, Vector3(0.0, sz.y * 0.28, 0.0), trim_mat, Vector3.ZERO, 12)
			_add_cyl(parent, sz.x * 0.58, sz.x * 0.58, sz.y * 0.16, Vector3(0.0, -sz.y * 0.28, 0.0), trim_mat, Vector3.ZERO, 12)
			_add_box(parent, Vector3(sz.x * 0.24, sz.y * 0.36, sz.z * 1.25), Vector3(0.0, 0.0, -sz.x * 0.42), trim_mat)
		"fuse_cap":
			_add_cyl(parent, sz.x * 0.36, sz.x * 0.54, sz.y * 0.78, Vector3.ZERO, main_mat, Vector3.ZERO, 10)
			_add_cyl(parent, sz.x * 0.18, sz.x * 0.22, sz.y * 0.45, Vector3(0.0, sz.y * 0.45, 0.0), trim_mat, Vector3.ZERO, 8)
		"copper_alembic":
			_add_cyl(parent, sz.x * 0.44, sz.x * 0.48, sz.y * 0.95, Vector3.ZERO, main_mat, Vector3.ZERO, 12)
			_add_sphere(parent, sz.x * 0.44, Vector3(0.0, sz.y * 0.42, 0.0), trim_mat, Vector3(1.0, 0.55, 1.0))
			_add_box(parent, Vector3(sz.x * 1.04, sz.y * 0.14, sz.z * 1.08), Vector3(0.0, 0.0, 0.0), trim_mat)
		"boiler_door":
			_add_box(parent, sz, Vector3.ZERO, main_mat)
			_add_box(parent, Vector3(sz.x * 1.08, sz.y * 0.14, sz.z * 1.25), Vector3(0.0, sz.y * 0.38, -sz.z * 0.1), trim_mat)
			_add_box(parent, Vector3(sz.x * 1.08, sz.y * 0.14, sz.z * 1.25), Vector3(0.0, -sz.y * 0.38, -sz.z * 0.1), trim_mat)
			_add_box(parent, Vector3(sz.x * 0.18, sz.y * 0.72, sz.z * 1.4), Vector3(sz.x * 0.28, 0.0, -sz.z * 0.18), trim_mat)
			for bx: float in [-0.36, 0.36]:
				for by: float in [-0.34, 0.34]:
					_add_cyl(parent, sz.x * 0.07, sz.x * 0.07, sz.z * 1.45, Vector3(bx * sz.x, by * sz.y, -sz.z * 0.15), trim_mat, Vector3(90.0, 0.0, 0.0), 6)
		"iron_pauldron":
			_add_box(parent, Vector3(sz.x, sz.y * 0.78, sz.z), Vector3.ZERO, main_mat, Vector3(0.0, 0.0, -12.0))
			_add_box(parent, Vector3(sz.x * 1.08, sz.y * 0.22, sz.z * 1.15), Vector3(0.0, sz.y * 0.32, 0.0), trim_mat)
			_add_cyl(parent, 0.01, sz.x * 0.14, sz.y * 0.55, Vector3(0.0, sz.y * 0.52, 0.0), trim_mat, Vector3(0.0, 0.0, -15.0), 6)
		"bronze_carapace":
			_add_box(parent, Vector3(sz.x, sz.y * 0.65, sz.z), Vector3.ZERO, main_mat)
			_add_box(parent, Vector3(sz.x * 0.78, sz.y * 0.42, sz.z * 1.12), Vector3(0.0, sz.y * 0.28, 0.0), trim_mat, Vector3(-16.0, 0.0, 0.0))
			_add_box(parent, Vector3(sz.x * 0.22, sz.y * 0.95, sz.z * 1.25), Vector3(0.0, 0.0, -sz.z * 0.08), trim_mat)
		"bark_plate":
			_add_box(parent, Vector3(sz.x, sz.y * 0.92, sz.z * 0.85), Vector3.ZERO, main_mat, Vector3(0.0, 0.0, 5.0))
			_add_box(parent, Vector3(sz.x * 0.34, sz.y * 1.08, sz.z * 1.18), Vector3(-sz.x * 0.28, 0.0, -sz.z * 0.08), trim_mat, Vector3(0.0, 0.0, -7.0))
			_add_box(parent, Vector3(sz.x * 0.34, sz.y * 1.04, sz.z * 1.18), Vector3(sz.x * 0.26, -sz.y * 0.04, -sz.z * 0.08), trim_mat, Vector3(0.0, 0.0, 8.0))
		"moss_hump":
			_add_sphere(parent, maxf(sz.x, sz.y) * 0.48, Vector3.ZERO, main_mat, Vector3(1.15, 0.72, 1.05))
			_add_box(parent, Vector3(sz.x * 0.92, sz.y * 0.28, sz.z * 0.92), Vector3(0.0, sz.y * 0.26, 0.0), trim_mat, Vector3(8.0, 12.0, -6.0))
		"tusk_shield":
			_add_box(parent, Vector3(sz.x * 1.05, sz.y * 0.85, sz.z), Vector3.ZERO, main_mat, Vector3(-16.0, 0.0, 0.0))
			_add_cyl(parent, 0.015, sz.x * 0.13, sz.x * 0.78, Vector3(-sz.x * 0.44, -sz.y * 0.12, -sz.z * 0.55), trim_mat, Vector3(-72.0, 0.0, 18.0), 6)
			_add_cyl(parent, 0.015, sz.x * 0.13, sz.x * 0.78, Vector3(sz.x * 0.44, -sz.y * 0.12, -sz.z * 0.55), trim_mat, Vector3(-72.0, 0.0, -18.0), 6)
		"chitin_plate":
			_add_box(parent, Vector3(sz.x * 0.95, sz.y * 0.52, sz.z * 1.15), Vector3.ZERO, main_mat, Vector3(12.0, 0.0, 0.0))
			_add_box(parent, Vector3(sz.x * 0.35, sz.y * 0.72, sz.z * 1.3), Vector3(0.0, sz.y * 0.14, 0.0), trim_mat, Vector3(-18.0, 0.0, 0.0))
		"wing_guard":
			_add_box(parent, Vector3(sz.x * 1.15, sz.y * 0.42, sz.z * 0.9), Vector3.ZERO, main_mat, Vector3(0.0, 0.0, 10.0))
			_add_box(parent, Vector3(sz.x * 0.85, sz.y * 0.24, sz.z * 1.1), Vector3(0.0, -sz.y * 0.24, -sz.z * 0.1), trim_mat, Vector3(0.0, 0.0, -8.0))
		"cnc_cowl":
			_add_box(parent, sz, Vector3.ZERO, main_mat)
			_add_box(parent, Vector3(sz.x * 1.12, sz.y * 0.18, sz.z * 1.18), Vector3(0.0, sz.y * 0.36, -sz.z * 0.08), trim_mat)
			_add_box(parent, Vector3(sz.x * 1.12, sz.y * 0.18, sz.z * 1.18), Vector3(0.0, -sz.y * 0.36, -sz.z * 0.08), trim_mat)
			_add_cyl(parent, sz.x * 0.12, sz.x * 0.12, sz.y * 0.95, Vector3(-sz.x * 0.46, 0.0, -sz.z * 0.22), trim_mat, Vector3.ZERO, 8)
			_add_cyl(parent, sz.x * 0.12, sz.x * 0.12, sz.y * 0.95, Vector3(sz.x * 0.46, 0.0, -sz.z * 0.22), trim_mat, Vector3.ZERO, 8)
		"stone_slab":
			_add_box(parent, sz, Vector3.ZERO, main_mat)
			_add_box(parent, Vector3(sz.x * 0.72, sz.y * 0.78, sz.z * 1.24), Vector3.ZERO, trim_mat)
			_add_box(parent, Vector3(sz.x * 0.16, sz.y * 0.92, sz.z * 1.32), Vector3.ZERO, main_mat)
		"stone_monolith":
			_add_box(parent, Vector3(sz.x, sz.y * 0.95, sz.z), Vector3.ZERO, main_mat, Vector3(0.0, 0.0, -10.0))
			_add_box(parent, Vector3(sz.x * 0.56, sz.y * 0.52, sz.z * 1.18), Vector3(0.0, sz.y * 0.38, 0.0), trim_mat, Vector3(0.0, 0.0, 14.0))
		"crown_mask":
			_add_box(parent, Vector3(sz.x * 0.95, sz.y * 0.78, sz.z), Vector3.ZERO, main_mat)
			_add_cyl(parent, 0.015, sz.x * 0.15, sz.y * 0.75, Vector3(-sz.x * 0.38, sz.y * 0.55, 0.0), trim_mat, Vector3(0.0, 0.0, 22.0), 6)
			_add_cyl(parent, 0.015, sz.x * 0.15, sz.y * 0.75, Vector3(sz.x * 0.38, sz.y * 0.55, 0.0), trim_mat, Vector3(0.0, 0.0, -22.0), 6)
		_:
			_add_box(parent, sz, Vector3.ZERO, main_mat)

func _populate_core_geometry(parent: Node3D, style: String, sz: Vector3, core_mat: Material, accent_mat: Material, frame_mat: Material) -> Dictionary:
	var out: Dictionary = {"spinner": null, "drips": []}
	var base_r: float = clampf(minf(sz.x, sz.y) * 0.42, 0.11, 0.68)
	var drips: Array[MeshInstance3D] = []

	match style:
		"melty_wax":
			# Exposed glowing molten wax cavity + blister nodules + dripping molten beads
			_add_sphere(parent, base_r * 0.95, Vector3.ZERO, core_mat, Vector3(1.15, 0.95, 0.72))
			_add_sphere(parent, base_r * 0.55, Vector3(-base_r * 0.55, base_r * 0.25, -base_r * 0.25), accent_mat)
			_add_sphere(parent, base_r * 0.48, Vector3(base_r * 0.52, -base_r * 0.18, -base_r * 0.22), accent_mat)
			for di: int in range(3):
				drips.append(_add_sphere(parent, base_r * 0.24, Vector3.ZERO, accent_mat))
		"volatile_keg":
			# Superheated pressurized glowing barrel core + hazard heat bands
			_add_cyl(parent, base_r * 0.85, base_r * 0.92, sz.y * 0.82, Vector3.ZERO, core_mat, Vector3.ZERO, 12)
			_add_sphere(parent, base_r * 0.62, Vector3(0.0, 0.0, -base_r * 0.35), accent_mat)
			var sp_k: Node3D = Node3D.new()
			parent.add_child(sp_k)
			_add_box(sp_k, Vector3(base_r * 2.15, base_r * 0.18, base_r * 0.18), Vector3.ZERO, accent_mat)
			out["spinner"] = sp_k
			for di: int in range(2):
				drips.append(_add_sphere(parent, base_r * 0.20, Vector3.ZERO, accent_mat))
		"furnace_core":
			# Open roaring furnace firebox + crossed glowing iron grate bars + dripping slag
			_add_box(parent, Vector3(sz.x * 0.88, sz.y * 0.82, sz.z * 0.78), Vector3.ZERO, core_mat)
			_add_sphere(parent, base_r * 0.78, Vector3(0.0, 0.0, -sz.z * 0.24), accent_mat)
			_add_box(parent, Vector3(sz.x * 0.96, sz.y * 0.10, sz.z * 0.95), Vector3(0.0, sz.y * 0.18, -sz.z * 0.16), frame_mat)
			_add_box(parent, Vector3(sz.x * 0.96, sz.y * 0.10, sz.z * 0.95), Vector3(0.0, -sz.y * 0.18, -sz.z * 0.16), frame_mat)
			for di: int in range(3):
				drips.append(_add_sphere(parent, base_r * 0.22, Vector3.ZERO, accent_mat))
		"crucible_heart":
			# Massive boss furnace core + spinning containment cross-rings + molten wax tendrils
			_add_sphere(parent, base_r * 1.05, Vector3.ZERO, core_mat)
			_add_sphere(parent, base_r * 0.62, Vector3(0.0, 0.0, -base_r * 0.38), accent_mat)
			var sp_c: Node3D = Node3D.new()
			parent.add_child(sp_c)
			_add_box(sp_c, Vector3(base_r * 2.4, base_r * 0.18, base_r * 0.24), Vector3.ZERO, accent_mat)
			_add_box(sp_c, Vector3(base_r * 0.18, base_r * 2.4, base_r * 0.24), Vector3.ZERO, accent_mat)
			out["spinner"] = sp_c
			for di: int in range(3):
				drips.append(_add_sphere(parent, base_r * 0.24, Vector3.ZERO, core_mat))
		"filament_core":
			# Bioluminescent extruded filament heart + glowing woven strands
			_add_sphere(parent, base_r * 0.92, Vector3.ZERO, core_mat, Vector3(0.95, 1.15, 0.82))
			_add_box(parent, Vector3(sz.x * 0.95, base_r * 0.16, base_r * 0.22), Vector3.ZERO, accent_mat, Vector3(0.0, 0.0, 32.0))
			_add_box(parent, Vector3(sz.x * 0.95, base_r * 0.16, base_r * 0.22), Vector3.ZERO, accent_mat, Vector3(0.0, 0.0, -32.0))
			for di: int in range(2):
				drips.append(_add_sphere(parent, base_r * 0.20, Vector3.ZERO, accent_mat))
		"melty_sap":
			# Oozing emerald/amber melted resin blisters + thick falling sap globs
			_add_sphere(parent, base_r * 0.98, Vector3.ZERO, core_mat, Vector3(1.2, 0.85, 0.78))
			_add_sphere(parent, base_r * 0.56, Vector3(base_r * 0.42, base_r * 0.28, -base_r * 0.2), accent_mat)
			_add_sphere(parent, base_r * 0.52, Vector3(-base_r * 0.44, -base_r * 0.20, -base_r * 0.2), accent_mat)
			for di: int in range(4):
				drips.append(_add_sphere(parent, base_r * 0.23, Vector3.ZERO, accent_mat))
		"cnc_reactor":
			# Overheated Canopy boss CNC filament reactor + dual spinning containment blades
			_add_cyl(parent, base_r * 0.82, base_r * 0.82, sz.y * 0.86, Vector3.ZERO, core_mat, Vector3.ZERO, 12)
			var sp_r: Node3D = Node3D.new()
			parent.add_child(sp_r)
			_add_box(sp_r, Vector3(base_r * 2.55, base_r * 0.22, base_r * 0.22), Vector3.ZERO, accent_mat)
			_add_box(sp_r, Vector3(base_r * 0.22, base_r * 2.55, base_r * 0.22), Vector3.ZERO, accent_mat)
			out["spinner"] = sp_r
			for di: int in range(3):
				drips.append(_add_sphere(parent, base_r * 0.22, Vector3.ZERO, accent_mat))
		"gold_fissure":
			# Cracked sandstone magma core + jagged molten-gold veins
			_add_sphere(parent, base_r * 0.86, Vector3.ZERO, core_mat, Vector3(1.05, 1.05, 0.72))
			_add_box(parent, Vector3(sz.x * 1.05, base_r * 0.20, base_r * 0.28), Vector3(0.0, base_r * 0.14, -base_r * 0.18), accent_mat, Vector3(0.0, 0.0, 24.0))
			_add_box(parent, Vector3(sz.x * 0.92, base_r * 0.18, base_r * 0.28), Vector3(0.0, -base_r * 0.18, -base_r * 0.18), accent_mat, Vector3(0.0, 0.0, -30.0))
			for di: int in range(2):
				drips.append(_add_sphere(parent, base_r * 0.19, Vector3.ZERO, accent_mat))
		"bell_reactor":
			# Sacred Belfry cracked golden bell-core + spinning halo rune cross
			_add_sphere(parent, base_r * 1.02, Vector3.ZERO, core_mat)
			_add_sphere(parent, base_r * 0.58, Vector3(0.0, 0.0, -base_r * 0.35), accent_mat)
			var sp_b: Node3D = Node3D.new()
			parent.add_child(sp_b)
			_add_box(sp_b, Vector3(base_r * 2.45, base_r * 0.18, base_r * 0.18), Vector3.ZERO, accent_mat, Vector3(0.0, 0.0, 45.0))
			_add_box(sp_b, Vector3(base_r * 2.45, base_r * 0.18, base_r * 0.18), Vector3.ZERO, accent_mat, Vector3(0.0, 0.0, -45.0))
			out["spinner"] = sp_b
			for di: int in range(2):
				drips.append(_add_sphere(parent, base_r * 0.20, Vector3.ZERO, accent_mat))
		_:
			_add_sphere(parent, base_r, Vector3.ZERO, core_mat)

	out["drips"] = drips
	return out

# --------------------------------------------------------------------------------------------
# All 16 Unique Per-Enemy Armor & Exposed Core / Melty Weakspot Profiles
# --------------------------------------------------------------------------------------------

static func _part_spec(
	id: String, label: String, core_label: String,
	offset: Vector3, rot_deg: Vector3, size: Vector3,
	armor_style: String, core_style: String,
	armor_col: Color, trim_col: Color, core_col: Color, core_acc: Color,
	metallic: float, roughness: float,
	hp_frac: float, hp_thresh: float, hit_rad_scale: float, crit_mult: float
) -> Dictionary:
	return {
		"id": id,
		"label": label,
		"core_label": core_label,
		"offset": offset,
		"rot_deg": rot_deg,
		"size": size,
		"armor_style": armor_style,
		"core_style": core_style,
		"armor_color": armor_col,
		"trim_color": trim_col,
		"core_color": core_col,
		"core_accent": core_acc,
		"armor_metallic": metallic,
		"armor_roughness": roughness,
		"hp_frac": hp_frac,
		"hp_threshold": hp_thresh,
		"hit_radius_scale": hit_rad_scale,
		"crit_mult": crit_mult,
	}

static func get_profile_for_kind(p_kind: int) -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	match p_kind:
		# ====================================================================================
		# MOUNTAIN 1 · THE ELECTRIC TALLOW FOUNDRY (0..4) — Brass / Boiler Iron -> Melty Wax & Molten Cores
		# ====================================================================================
		0: # CANDLE ARCHER
			specs.assign([
				_part_spec("brass_visor_hood", "BRASS VISOR", "MELT CRIT!",
					Vector3(0.0, 0.72, -0.82), Vector3(-6.0, 0.0, 0.0), Vector3(1.15, 0.24, 0.42),
					"brass_hood", "melty_wax",
					Color(0.62, 0.46, 0.22), Color(0.84, 0.66, 0.30), Color(1.0, 0.52, 0.10), Color(1.0, 0.90, 0.35),
					0.78, 0.34, 0.26, 0.68, 1.30, 2.35),
				_part_spec("wax_pauldron_r", "WAX PAULDRON", "MOLTEN SEAM!",
					Vector3(0.88, 0.66, -0.18), Vector3(0.0, -24.0, -18.0), Vector3(0.76, 0.20, 0.56),
					"wax_pauldron", "melty_wax",
					Color(0.55, 0.42, 0.24), Color(0.30, 0.24, 0.18), Color(1.0, 0.44, 0.08), Color(1.0, 0.84, 0.28),
					0.62, 0.42, 0.24, 0.36, 1.25, 2.25),
			])
		1: # CANDLE SAPPER
			specs.assign([
				_part_spec("blast_barrel_bands", "BLAST BANDS", "VOLATILE CORE!",
					Vector3(0.0, 0.54, -0.86), Vector3.ZERO, Vector3(1.24, 0.34, 0.52),
					"barrel_bands", "volatile_keg",
					Color(0.28, 0.26, 0.24), Color(0.86, 0.36, 0.12), Color(1.0, 0.36, 0.06), Color(1.0, 0.96, 0.58),
					0.72, 0.45, 0.24, 0.72, 1.38, 2.60),
				_part_spec("fuse_cowl_cap", "FUSE COWL", "IGNITER CRIT!",
					Vector3(0.0, 0.80, 0.48), Vector3(18.0, 0.0, 0.0), Vector3(0.92, 0.22, 0.66),
					"fuse_cap", "melty_wax",
					Color(0.58, 0.34, 0.18), Color(0.92, 0.64, 0.22), Color(1.0, 0.60, 0.12), Color(1.0, 0.94, 0.48),
					0.76, 0.38, 0.22, 0.40, 1.25, 2.40),
			])
		2: # CANDLE MEDIC
			specs.assign([
				_part_spec("alembic_chest_casing", "ALEMBIC CASING", "CAUTERIZER CORE!",
					Vector3(0.0, 0.58, -0.84), Vector3.ZERO, Vector3(1.12, 0.30, 0.48),
					"copper_alembic", "melty_wax",
					Color(0.72, 0.40, 0.24), Color(0.88, 0.70, 0.34), Color(0.96, 0.82, 0.18), Color(0.48, 1.0, 0.52),
					0.82, 0.30, 0.25, 0.70, 1.32, 2.35),
				_part_spec("tallow_tank_shell", "TALLOW TANK", "BIO-FURNACE CRIT!",
					Vector3(0.0, 0.62, 0.88), Vector3(0.0, 180.0, 0.0), Vector3(1.06, 0.34, 0.54),
					"copper_alembic", "volatile_keg",
					Color(0.64, 0.36, 0.22), Color(0.38, 0.78, 0.46), Color(0.45, 1.0, 0.48), Color(1.0, 0.92, 0.36),
					0.78, 0.34, 0.24, 0.38, 1.30, 2.45),
			])
		3: # CANDLE BRUTE (Heavy 3-Zone Boiler Tank)
			specs.assign([
				_part_spec("furnace_chest_door", "FURNACE DOOR", "FURNACE CORE!",
					Vector3(0.0, 0.56, -0.92), Vector3.ZERO, Vector3(1.18, 0.32, 0.38),
					"boiler_door", "furnace_core",
					Color(0.24, 0.25, 0.27), Color(0.66, 0.44, 0.20), Color(1.0, 0.34, 0.05), Color(1.0, 0.88, 0.34),
					0.84, 0.42, 0.20, 0.78, 1.15, 2.50),
				_part_spec("boiler_pauldron_l", "LEFT BOILER PLATE", "MELTED SLAG!",
					Vector3(-0.96, 0.72, -0.14), Vector3(0.0, 22.0, 20.0), Vector3(0.76, 0.22, 0.62),
					"iron_pauldron", "melty_wax",
					Color(0.26, 0.26, 0.29), Color(0.72, 0.48, 0.22), Color(1.0, 0.48, 0.10), Color(1.0, 0.86, 0.32),
					0.82, 0.40, 0.18, 0.52, 1.05, 2.25),
				_part_spec("boiler_pauldron_r", "RIGHT BOILER PLATE", "STEAM-VENT CORE!",
					Vector3(0.96, 0.72, -0.14), Vector3(0.0, -22.0, -20.0), Vector3(0.76, 0.22, 0.62),
					"iron_pauldron", "volatile_keg",
					Color(0.26, 0.26, 0.29), Color(0.72, 0.48, 0.22), Color(1.0, 0.42, 0.08), Color(1.0, 0.94, 0.48),
					0.82, 0.40, 0.18, 0.26, 1.05, 2.30),
			])
		4: # BOSS · CANDLE-WEAVER (4-Zone Arachnid Boss)
			specs.assign([
				_part_spec("thorax_carapace", "THORAX CARAPACE", "CRUCIBLE HEART!",
					Vector3(0.0, 0.64, -0.92), Vector3(-14.0, 0.0, 0.0), Vector3(1.18, 0.34, 0.46),
					"bronze_carapace", "crucible_heart",
					Color(0.46, 0.34, 0.20), Color(0.84, 0.58, 0.22), Color(1.0, 0.32, 0.06), Color(1.0, 0.92, 0.42),
					0.80, 0.36, 0.16, 0.82, 1.08, 2.45),
				_part_spec("weaver_boiler_l", "LEFT BOILER GUARD", "MELTY TALLOW SAC!",
					Vector3(-0.98, 0.52, -0.12), Vector3(0.0, 72.0, 14.0), Vector3(0.88, 0.28, 0.44),
					"boiler_door", "melty_wax",
					Color(0.38, 0.30, 0.20), Color(0.76, 0.52, 0.22), Color(1.0, 0.54, 0.12), Color(1.0, 0.88, 0.34),
					0.78, 0.40, 0.15, 0.62, 1.00, 2.30),
				_part_spec("weaver_boiler_r", "RIGHT BOILER GUARD", "MELTY TALLOW SAC!",
					Vector3(0.98, 0.52, -0.12), Vector3(0.0, -72.0, -14.0), Vector3(0.88, 0.28, 0.44),
					"boiler_door", "melty_wax",
					Color(0.38, 0.30, 0.20), Color(0.76, 0.52, 0.22), Color(1.0, 0.54, 0.12), Color(1.0, 0.88, 0.34),
					0.78, 0.40, 0.15, 0.42, 1.00, 2.30),
				_part_spec("spinneret_plating", "SPINNERET SHELL", "SPINNERET CORE!",
					Vector3(0.0, 0.58, 0.96), Vector3(10.0, 180.0, 0.0), Vector3(1.12, 0.34, 0.50),
					"bronze_carapace", "furnace_core",
					Color(0.32, 0.26, 0.22), Color(0.92, 0.54, 0.16), Color(1.0, 0.26, 0.04), Color(1.0, 0.96, 0.56),
					0.82, 0.38, 0.16, 0.22, 1.12, 2.60),
			])

		# ====================================================================================
		# MOUNTAIN 2 · THE FILAMENT CANOPY (5..10) — Extruded Bark & Resin -> Bioluminescent Cores & Melty Sap
		# ====================================================================================
		5: # GREAT HORNED STAG
			specs.assign([
				_part_spec("bark_breastplate", "BARK BREASTPLATE", "FILAMENT HEART!",
					Vector3(0.0, 0.58, -0.92), Vector3(-10.0, 0.0, 0.0), Vector3(0.96, 0.30, 0.42),
					"bark_plate", "filament_core",
					Color(0.32, 0.24, 0.16), Color(0.22, 0.46, 0.24), Color(0.18, 1.0, 0.44), Color(0.76, 1.0, 0.48),
					0.12, 0.82, 0.22, 0.76, 1.12, 2.40),
				_part_spec("stag_rib_l", "LEFT BARK RIBS", "RESIN MARROW!",
					Vector3(-0.88, 0.54, 0.05), Vector3(0.0, 82.0, 0.0), Vector3(0.86, 0.24, 0.36),
					"bark_plate", "melty_sap",
					Color(0.30, 0.22, 0.15), Color(0.28, 0.52, 0.22), Color(0.42, 0.96, 0.24), Color(0.92, 1.0, 0.38),
					0.10, 0.85, 0.20, 0.50, 1.04, 2.25),
				_part_spec("stag_rib_r", "RIGHT BARK RIBS", "SAP VEIN CRIT!",
					Vector3(0.88, 0.54, 0.05), Vector3(0.0, -82.0, 0.0), Vector3(0.86, 0.24, 0.36),
					"bark_plate", "melty_sap",
					Color(0.30, 0.22, 0.15), Color(0.28, 0.52, 0.22), Color(0.42, 0.96, 0.24), Color(0.92, 1.0, 0.38),
					0.10, 0.85, 0.20, 0.26, 1.04, 2.25),
			])
		6: # FOREST BEAR
			specs.assign([
				_part_spec("moss_shoulder_hump", "MOSS-STONE HUMP", "SAP CORE CRIT!",
					Vector3(0.0, 0.76, -0.32), Vector3(24.0, 0.0, 0.0), Vector3(1.16, 0.28, 0.78),
					"moss_hump", "melty_sap",
					Color(0.26, 0.34, 0.22), Color(0.34, 0.52, 0.26), Color(0.26, 1.0, 0.42), Color(0.84, 1.0, 0.36),
					0.08, 0.88, 0.20, 0.78, 1.12, 2.45),
				_part_spec("bear_chest_bark", "BARK CHEST-SHIELD", "FILAMENT RIBS!",
					Vector3(0.0, 0.50, -0.94), Vector3.ZERO, Vector3(1.10, 0.32, 0.40),
					"bark_plate", "filament_core",
					Color(0.30, 0.22, 0.16), Color(0.24, 0.46, 0.22), Color(0.16, 0.98, 0.54), Color(0.72, 1.0, 0.84),
					0.12, 0.84, 0.20, 0.50, 1.12, 2.40),
				_part_spec("bear_bracer_l", "BARK BRACER", "RESIN SINEW!",
					Vector3(-0.92, 0.46, -0.45), Vector3(0.0, 48.0, 12.0), Vector3(0.74, 0.24, 0.48),
					"bark_plate", "melty_sap",
					Color(0.32, 0.25, 0.18), Color(0.36, 0.56, 0.24), Color(0.48, 1.0, 0.28), Color(0.96, 1.0, 0.44),
					0.10, 0.86, 0.18, 0.25, 1.02, 2.25),
			])
		7: # RAZORBACK BOAR (Breaking tusk_faceplate removes frontal armor reduction!)
			specs.assign([
				_part_spec("tusk_faceplate", "TUSK FACE-SHIELD", "SHIELD SHATTER!",
					Vector3(0.0, 0.54, -0.96), Vector3(-12.0, 0.0, 0.0), Vector3(1.18, 0.42, 0.46),
					"tusk_shield", "melty_sap",
					Color(0.34, 0.28, 0.22), Color(0.76, 0.70, 0.52), Color(0.88, 0.96, 0.18), Color(0.32, 1.0, 0.44),
					0.28, 0.68, 0.22, 0.76, 1.18, 2.55),
				_part_spec("boar_dorsal_ridge", "DORSAL RIDGE", "FILAMENT SPINE!",
					Vector3(0.0, 0.88, 0.08), Vector3(14.0, 0.0, 0.0), Vector3(0.84, 0.26, 0.92),
					"bark_plate", "filament_core",
					Color(0.28, 0.22, 0.18), Color(0.30, 0.56, 0.26), Color(0.28, 1.0, 0.46), Color(0.88, 1.0, 0.40),
					0.14, 0.80, 0.20, 0.48, 1.10, 2.35),
				_part_spec("boar_flank_plate", "FLANK HIDE-PLATE", "SAP UNDERBELLY!",
					Vector3(0.90, 0.48, 0.02), Vector3(0.0, -86.0, 0.0), Vector3(0.82, 0.34, 0.36),
					"bark_plate", "melty_sap",
					Color(0.32, 0.24, 0.18), Color(0.46, 0.62, 0.24), Color(0.68, 1.0, 0.22), Color(1.0, 0.92, 0.34),
					0.15, 0.78, 0.20, 0.24, 1.08, 2.30),
			])
		8: # SHADOW LYNX
			specs.assign([
				_part_spec("chitin_spine_guard", "CHITIN SPINE", "PLASMA SPINE!",
					Vector3(0.0, 0.82, 0.05), Vector3(10.0, 0.0, 0.0), Vector3(0.86, 0.26, 1.08),
					"chitin_plate", "filament_core",
					Color(0.14, 0.18, 0.22), Color(0.18, 0.62, 0.52), Color(0.16, 1.0, 0.78), Color(0.72, 1.0, 0.96),
					0.52, 0.32, 0.26, 0.68, 1.32, 2.45),
				_part_spec("lynx_chest_carapace", "STEALTH CARAPACE", "CLOAK CORE!",
					Vector3(0.0, 0.50, -0.90), Vector3(-12.0, 0.0, 0.0), Vector3(0.96, 0.34, 0.44),
					"chitin_plate", "filament_core",
					Color(0.16, 0.20, 0.24), Color(0.24, 0.74, 0.58), Color(0.24, 1.0, 0.62), Color(0.80, 1.0, 0.92),
					0.56, 0.28, 0.24, 0.36, 1.28, 2.35),
			])
		9: # FOREST HAWK
			specs.assign([
				_part_spec("hawk_breastplate", "FILAMENT BREASTPLATE", "SYRINX CORE!",
					Vector3(0.0, 0.52, -0.88), Vector3(-16.0, 0.0, 0.0), Vector3(1.04, 0.36, 0.44),
					"wing_guard", "filament_core",
					Color(0.24, 0.36, 0.22), Color(0.46, 0.78, 0.32), Color(0.26, 1.0, 0.50), Color(0.86, 1.0, 0.56),
					0.34, 0.48, 0.26, 0.68, 1.36, 2.50),
				_part_spec("hawk_wing_guards", "WING-ROOT GUARDS", "FLIGHT GLANDS!",
					Vector3(0.0, 0.78, 0.22), Vector3(18.0, 0.0, 0.0), Vector3(1.36, 0.24, 0.64),
					"wing_guard", "melty_sap",
					Color(0.28, 0.34, 0.20), Color(0.58, 0.74, 0.28), Color(0.54, 1.0, 0.26), Color(0.94, 1.0, 0.48),
					0.30, 0.52, 0.24, 0.36, 1.32, 2.35),
			])
		10: # BOSS · ARBOR FABRICATOR (4-Zone Industrial CNC Boss)
			specs.assign([
				_part_spec("cnc_reactor_cowl", "CNC REACTOR COWL", "REACTOR CRIT!",
					Vector3(0.0, 0.58, -0.94), Vector3.ZERO, Vector3(0.92, 0.30, 0.36),
					"cnc_cowl", "cnc_reactor",
					Color(0.22, 0.30, 0.24), Color(0.44, 0.88, 0.36), Color(0.20, 1.0, 0.44), Color(0.86, 1.0, 0.74),
					0.74, 0.36, 0.16, 0.82, 0.88, 2.50),
				_part_spec("extruder_arm_l", "LEFT EXTRUDER COWL", "RESIN CONDUIT!",
					Vector3(-0.96, 0.54, -0.18), Vector3(0.0, 74.0, 0.0), Vector3(0.72, 0.26, 0.38),
					"cnc_cowl", "melty_sap",
					Color(0.24, 0.32, 0.24), Color(0.56, 0.84, 0.28), Color(0.46, 1.0, 0.26), Color(0.96, 1.0, 0.44),
					0.70, 0.40, 0.15, 0.62, 0.82, 2.35),
				_part_spec("extruder_arm_r", "RIGHT EXTRUDER COWL", "RESIN CONDUIT!",
					Vector3(0.96, 0.54, -0.18), Vector3(0.0, -74.0, 0.0), Vector3(0.72, 0.26, 0.38),
					"cnc_cowl", "melty_sap",
					Color(0.24, 0.32, 0.24), Color(0.56, 0.84, 0.28), Color(0.46, 1.0, 0.26), Color(0.96, 1.0, 0.44),
					0.70, 0.40, 0.15, 0.42, 0.82, 2.35),
				_part_spec("gantry_cooling_shroud", "COOLING SHROUD", "THERMAL NOZZLE!",
					Vector3(0.0, 0.84, -0.36), Vector3(-24.0, 0.0, 0.0), Vector3(0.88, 0.22, 0.46),
					"cnc_cowl", "cnc_reactor",
					Color(0.20, 0.26, 0.22), Color(0.78, 0.96, 0.34), Color(0.68, 1.0, 0.24), Color(1.0, 1.0, 0.82),
					0.76, 0.34, 0.16, 0.22, 0.90, 2.65),
			])

		# ====================================================================================
		# MOUNTAIN 3 · THE SHATTERED BELFRY (11..15) — Carved Sandstone -> Cracked Molten-Gold Cores
		# ====================================================================================
		11: # GARGOYLE SENTRY
			specs.assign([
				_part_spec("sandstone_chest_shield", "STONE CHEST-SHIELD", "OPTICAL CORE!",
					Vector3(0.0, 0.56, -0.88), Vector3.ZERO, Vector3(1.10, 0.30, 0.40),
					"stone_slab", "gold_fissure",
					Color(0.56, 0.50, 0.38), Color(0.84, 0.68, 0.28), Color(1.0, 0.78, 0.16), Color(1.0, 0.96, 0.64),
					0.16, 0.82, 0.25, 0.70, 1.24, 2.40),
				_part_spec("gothic_crest_visor", "CREST VISOR", "TARGETING PRISM!",
					Vector3(0.0, 0.78, -0.72), Vector3(-12.0, 0.0, 0.0), Vector3(0.96, 0.22, 0.44),
					"crown_mask", "bell_reactor",
					Color(0.52, 0.46, 0.36), Color(0.90, 0.74, 0.30), Color(1.0, 0.84, 0.22), Color(1.0, 0.98, 0.76),
					0.20, 0.78, 0.24, 0.38, 1.22, 2.45),
			])
		12: # GARGOYLE MYSTIC
			specs.assign([
				_part_spec("rune_mantle_shell", "RUNE MANTLE", "BELL-CORE CRIT!",
					Vector3(0.0, 0.62, -0.86), Vector3(-6.0, 0.0, 0.0), Vector3(1.12, 0.30, 0.42),
					"stone_slab", "bell_reactor",
					Color(0.54, 0.48, 0.38), Color(0.92, 0.76, 0.30), Color(1.0, 0.82, 0.22), Color(0.58, 0.96, 1.0),
					0.22, 0.76, 0.24, 0.70, 1.24, 2.45),
				_part_spec("censer_back_casing", "CENSER CASING", "GOLD FISSURE!",
					Vector3(0.0, 0.64, 0.86), Vector3(0.0, 180.0, 0.0), Vector3(1.02, 0.28, 0.44),
					"stone_slab", "gold_fissure",
					Color(0.50, 0.44, 0.35), Color(0.86, 0.68, 0.26), Color(1.0, 0.70, 0.14), Color(1.0, 0.94, 0.62),
					0.20, 0.80, 0.24, 0.38, 1.22, 2.35),
			])
		13: # GARGOYLE SLAYER
			specs.assign([
				_part_spec("slayer_rib_casing", "STONE RIB-CASING", "GOLD-VEIN HEART!",
					Vector3(0.0, 0.58, -0.88), Vector3.ZERO, Vector3(1.08, 0.30, 0.40),
					"stone_slab", "gold_fissure",
					Color(0.50, 0.45, 0.36), Color(0.88, 0.66, 0.22), Color(1.0, 0.72, 0.12), Color(1.0, 0.95, 0.56),
					0.20, 0.78, 0.22, 0.76, 1.22, 2.45),
				_part_spec("slayer_wing_guard_l", "LEFT WING-GUARD", "WING-JOINT CORE!",
					Vector3(-0.92, 0.72, 0.08), Vector3(0.0, 32.0, 18.0), Vector3(0.76, 0.22, 0.52),
					"stone_monolith", "gold_fissure",
					Color(0.48, 0.43, 0.35), Color(0.82, 0.64, 0.24), Color(1.0, 0.66, 0.14), Color(1.0, 0.92, 0.52),
					0.18, 0.82, 0.20, 0.50, 1.15, 2.30),
				_part_spec("slayer_wing_guard_r", "RIGHT WING-GUARD", "WING-JOINT CORE!",
					Vector3(0.92, 0.72, 0.08), Vector3(0.0, -32.0, -18.0), Vector3(0.76, 0.22, 0.52),
					"stone_monolith", "gold_fissure",
					Color(0.48, 0.43, 0.35), Color(0.82, 0.64, 0.24), Color(1.0, 0.66, 0.14), Color(1.0, 0.92, 0.52),
					0.18, 0.82, 0.20, 0.26, 1.15, 2.30),
			])
		14: # GARGOYLE GOLIATH
			specs.assign([
				_part_spec("granite_chest_slab", "GRANITE CHEST-SLAB", "TECTONIC CORE!",
					Vector3(0.0, 0.56, -0.94), Vector3.ZERO, Vector3(1.14, 0.32, 0.42),
					"stone_slab", "gold_fissure",
					Color(0.48, 0.44, 0.36), Color(0.90, 0.70, 0.24), Color(1.0, 0.70, 0.10), Color(1.0, 0.96, 0.56),
					0.16, 0.86, 0.20, 0.78, 1.08, 2.55),
				_part_spec("shoulder_monolith_l", "LEFT MONOLITH", "GOLD-VEIN FAULT!",
					Vector3(-0.96, 0.74, -0.10), Vector3(0.0, 20.0, 18.0), Vector3(0.78, 0.26, 0.64),
					"stone_monolith", "gold_fissure",
					Color(0.46, 0.42, 0.34), Color(0.84, 0.66, 0.24), Color(1.0, 0.64, 0.10), Color(1.0, 0.92, 0.48),
					0.14, 0.88, 0.18, 0.52, 1.00, 2.35),
				_part_spec("shoulder_monolith_r", "RIGHT MONOLITH", "GOLD-VEIN FAULT!",
					Vector3(0.96, 0.74, -0.10), Vector3(0.0, -20.0, -18.0), Vector3(0.78, 0.26, 0.64),
					"stone_monolith", "gold_fissure",
					Color(0.46, 0.42, 0.34), Color(0.84, 0.66, 0.24), Color(1.0, 0.64, 0.10), Color(1.0, 0.92, 0.48),
					0.14, 0.88, 0.18, 0.26, 1.00, 2.35),
			])
		15: # FINAL BOSS · STONE ARCHDEMON (4-Zone Cathedral Colossus)
			specs.assign([
				_part_spec("cathedral_sigil_plate", "SIGIL BREASTPLATE", "BELL-CORE REACTOR!",
					Vector3(0.0, 0.56, -0.94), Vector3.ZERO, Vector3(1.10, 0.30, 0.40),
					"stone_slab", "bell_reactor",
					Color(0.46, 0.40, 0.32), Color(0.96, 0.78, 0.26), Color(1.0, 0.78, 0.14), Color(1.0, 0.98, 0.72),
					0.24, 0.76, 0.16, 0.82, 1.02, 2.50),
				_part_spec("arch_horn_pauldron_l", "LEFT HORN-PAULDRON", "MAGMA SHOULDER!",
					Vector3(-0.98, 0.72, -0.12), Vector3(0.0, 22.0, 22.0), Vector3(0.76, 0.24, 0.58),
					"stone_monolith", "gold_fissure",
					Color(0.44, 0.38, 0.30), Color(0.92, 0.72, 0.24), Color(1.0, 0.62, 0.10), Color(1.0, 0.94, 0.52),
					0.22, 0.80, 0.15, 0.62, 0.95, 2.35),
				_part_spec("arch_horn_pauldron_r", "RIGHT HORN-PAULDRON", "MAGMA SHOULDER!",
					Vector3(0.98, 0.72, -0.12), Vector3(0.0, -22.0, -22.0), Vector3(0.76, 0.24, 0.58),
					"stone_monolith", "gold_fissure",
					Color(0.44, 0.38, 0.30), Color(0.92, 0.72, 0.24), Color(1.0, 0.62, 0.10), Color(1.0, 0.94, 0.52),
					0.22, 0.80, 0.15, 0.42, 0.95, 2.35),
				_part_spec("belfry_crown_mask", "BELFRY CROWN MASK", "SOLAR ARCH-CORE!",
					Vector3(0.0, 0.82, -0.78), Vector3(-10.0, 0.0, 0.0), Vector3(0.92, 0.20, 0.44),
					"crown_mask", "bell_reactor",
					Color(0.42, 0.36, 0.28), Color(1.0, 0.84, 0.32), Color(1.0, 0.88, 0.24), Color(1.0, 1.0, 0.85),
					0.28, 0.70, 0.16, 0.22, 1.04, 2.65),
			])
		_:
			specs.assign([
				_part_spec("default_plate", "ARMOR PLATE", "CORE CRIT!",
					Vector3(0.0, 0.56, -0.88), Vector3.ZERO, Vector3(1.0, 0.28, 0.40),
					"boiler_door", "furnace_core",
					Color(0.38, 0.38, 0.40), Color(0.78, 0.58, 0.24), Color(1.0, 0.45, 0.12), Color(1.0, 0.92, 0.44),
					0.70, 0.42, 0.25, 0.65, 1.20, 2.35),
			])
	return specs
