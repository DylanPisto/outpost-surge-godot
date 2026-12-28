class_name BelfryEnemy
extends FoundryEnemy
## Mountain 3 "The Shattered Belfry" enemies: Gargoyle Sentry, Gargoyle Mystic, Gargoyle Slayer,
## Gargoyle Goliath, and Final Boss Stone Archdemon.
## Server-authoritative AI, damage, silence dome, stone-skin ward, fault-lines, and cover pillars;
## clients play replicated clips and VFX.

@export_group("Sentry")
@export var sentry_hop_vy: float = 13.5
@export var sentry_hop_horiz: float = 11.0
@export var sentry_rail_damage: float = 58.0
@export var sentry_rail_speed: float = 46.0
@export var sentry_burst_damage: float = 16.0
@export var sentry_burst_speed: float = 22.0
@export var sentry_burst_count: int = 5
@export var sentry_preferred_min: float = 11.0
@export var sentry_preferred_max: float = 22.0

@export_group("Mystic")
@export var mystic_dome_radius: float = 6.5
@export var mystic_dome_duration: float = 7.0
@export var mystic_ward_amount: float = 140.0
@export var mystic_ward_range: float = 20.0
@export var mystic_ring_count: int = 10
@export var mystic_ring_damage: float = 16.0
@export var mystic_ring_speed: float = 13.5
@export var mystic_lantern_weakpoint_mult: float = 2.5
@export var mystic_lantern_shatter_stun: float = 2.0

@export_group("Slayer")
@export var slayer_dive_speed: float = 24.0
@export var slayer_dive_damage: float = 34.0
@export var slayer_claw_damage: float = 22.0
@export var slayer_claw_reach: float = 3.6
@export var slayer_tail_damage: float = 36.0
@export var slayer_tail_radius: float = 4.8
@export var slayer_tail_shard_count: int = 8
@export var slayer_tail_shard_speed: float = 14.0
@export var slayer_parry_break_stun: float = 1.5

@export_group("Goliath")
@export var goliath_fault_damage: float = 48.0
@export var goliath_fault_length: float = 15.0
@export var goliath_fault_width: float = 2.4
@export var goliath_fault_delay: float = 0.70
@export var goliath_grab_speed: float = 17.5
@export var goliath_grab_damage: float = 54.0
@export var goliath_grab_reach: float = 2.8

@export_group("Archdemon")
@export var arch_curtain_damage: float = 18.0
@export var arch_curtain_speed: float = 17.0
@export var arch_curtain_waves: int = 5
@export var arch_cleave_damage: float = 48.0
@export var arch_cleave_speed: float = 16.0
@export var arch_discharge_damage: float = 78.0
@export var arch_discharge_radius: float = 28.0
@export var arch_cataclysm_damage: float = 52.0
@export var arch_cataclysm_radius: float = 9.5
@export var arch_cataclysm_orbs: int = 12
@export var arch_phase2_hp: float = 0.65
@export var arch_phase3_hp: float = 0.30
@export var arch_exposed_mult: float = 1.75
@export var arch_pillar_count: int = 3

var stone_ward: float = 0.0
var _ward_vis: MeshInstance3D = null
var _laser_vis: MeshInstance3D = null
var _dome_vis: MeshInstance3D = null
var _dome_left: float = 0.0
var _dome_tick: float = 0.0
var _combo_step: int = 0
var _fault_timer: float = 0.0
var _fault_origin: Vector3 = Vector3.ZERO
var _fault_dirs: Array[Vector3] = []
var _curtain_wave_idx: int = 0
var _exposed_t: float = 0.0
var _cataclysm_orbs_fired: bool = false
var _pillars: Array[Node3D] = []
var _pillar_seq: int = 0

func is_belfry() -> bool:
	return kind >= Kind.SENTRY and kind <= Kind.ARCHDEMON

func _build_capsule() -> void:
	super._build_capsule()
	if not is_belfry():
		return
	# Stone-Skin Ward shimmer shell (used when Mystic wards any Belfry gargoyle)
	_ward_vis = MeshInstance3D.new()
	var ws: SphereMesh = SphereMesh.new()
	ws.radius = BODY_RADIUS[kind] * 1.45
	ws.height = BODY_HEIGHT[kind] * 1.15
	_ward_vis.mesh = ws
	_ward_vis.position = Vector3(0.0, BODY_HEIGHT[kind] * 0.52, 0.0)
	var wm: StandardMaterial3D = StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.albedo_color = Color(0.45, 0.88, 1.0, 0.24)
	_ward_vis.material_override = wm
	_ward_vis.visible = false
	add_child(_ward_vis)

	if kind == Kind.SENTRY:
		_laser_vis = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(0.09, 0.09, 32.0)
		_laser_vis.mesh = bm
		_laser_vis.position = Vector3(0.0, BODY_HEIGHT[kind] * 0.65, -16.5)
		var lm: StandardMaterial3D = StandardMaterial3D.new()
		lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lm.albedo_color = Color(0.35, 0.95, 1.0, 0.7)
		_laser_vis.material_override = lm
		_laser_vis.visible = false
		add_child(_laser_vis)
	elif kind == Kind.MYSTIC:
		_dome_vis = MeshInstance3D.new()
		var ds: SphereMesh = SphereMesh.new()
		ds.radius = mystic_dome_radius
		ds.height = mystic_dome_radius * 2.0
		_dome_vis.mesh = ds
		_dome_vis.position = Vector3(0.0, 0.5, 0.0)
		var dm: StandardMaterial3D = StandardMaterial3D.new()
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.cull_mode = BaseMaterial3D.CULL_DISABLED
		dm.albedo_color = Color(0.28, 0.72, 1.0, 0.16)
		_dome_vis.material_override = dm
		_dome_vis.visible = false
		add_child(_dome_vis)

func _exit_tree() -> void:
	super._exit_tree()
	for pil: Node3D in _pillars:
		if pil != null and is_instance_valid(pil):
			pil.queue_free()
	_pillars.clear()

# --------------------------------------------------------------------------------------------
# Replicated presentation
# --------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _laser_rpc(on: bool, hot: bool) -> void:
	if _laser_vis == null:
		return
	_laser_vis.visible = on
	var lm: StandardMaterial3D = _laser_vis.material_override as StandardMaterial3D
	if lm != null:
		lm.albedo_color = Color(1.0, 0.96, 0.85, 0.95) if hot else Color(0.35, 0.95, 1.0, 0.65)

@rpc("authority", "call_local", "reliable")
func _dome_rpc(on: bool) -> void:
	if _dome_vis != null:
		_dome_vis.visible = on

@rpc("authority", "call_local", "reliable")
func _ward_rpc(on: bool) -> void:
	if _ward_vis != null:
		_ward_vis.visible = on

@rpc("authority", "call_local", "reliable")
func _spawn_pillar_rpc(p_name: String, pos: Vector3) -> void:
	if get_parent() == null:
		return
	var pil: CSGBox3D = CSGBox3D.new()
	pil.name = p_name
	pil.size = Vector3(2.2, 4.4, 2.2)
	pil.use_collision = true
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.48, 0.56)
	mat.emission_enabled = true
	mat.emission = Color(0.12, 0.32, 0.42)
	pil.material = mat
	get_parent().add_child(pil)
	pil.global_position = Vector3(pos.x, global_position.y + 2.2, pos.z)
	_pillars.append(pil)

@rpc("authority", "call_local", "reliable")
func _shatter_pillar_rpc(p_name: String) -> void:
	if get_parent() == null:
		return
	var pil: Node3D = get_parent().get_node_or_null(p_name) as Node3D
	if pil != null:
		VfxManager.spawn_burst(get_parent(), pil.global_position, Color(0.55, 0.88, 1.0), 0.6, 3.8, 0.45)
		VfxManager.spawn_popup(get_parent(), pil.global_position + Vector3(0.0, 2.2, 0.0), "PILLAR SHATTERED!", Color(0.6, 0.9, 1.0))
		_pillars.erase(pil)
		pil.queue_free()

func _set_laser(on: bool, hot: bool = false) -> void:
	if multiplayer.has_multiplayer_peer():
		_laser_rpc.rpc(on, hot)
	else:
		_laser_rpc(on, hot)

func _set_dome(on: bool) -> void:
	if multiplayer.has_multiplayer_peer():
		_dome_rpc.rpc(on)
	else:
		_dome_rpc(on)

func _set_ward_vis(on: bool) -> void:
	if multiplayer.has_multiplayer_peer():
		_ward_rpc.rpc(on)
	else:
		_ward_rpc(on)

func _silence_player(p: Node3D, seconds: float) -> void:
	if not p.has_method("apply_silence"):
		return
	if multiplayer.has_multiplayer_peer():
		p.rpc_id(p.get_multiplayer_authority(), "apply_silence", seconds)
	else:
		p.call("apply_silence", seconds)

func _hurt_unblockable(p: Node3D, dmg: float, as_projectile: bool) -> String:
	return str(p.call("receive_hit", dmg * dmg_mult, self, global_position, as_projectile, true))

# --------------------------------------------------------------------------------------------
# Damage, Weakpoints & Stone-Skin Ward
# --------------------------------------------------------------------------------------------

func apply_stone_ward(amount: float) -> void:
	stone_ward = maxf(stone_ward, amount)
	_set_ward_vis(true)

func take_damage(amount: float, impulse: Vector3 = Vector3.ZERO, is_crit: bool = false, stagger_sec: float = 0.0, hit_pos: Vector3 = Vector3.ZERO, attacker_peer: int = 0) -> void:
	if not is_belfry() or ai == AI.DEAD:
		super.take_damage(amount, impulse, is_crit, stagger_sec, hit_pos, attacker_peer)
		return
	var amt: float = amount
	var st: float = stagger_sec

	# Mystic lantern weakpoint (front/upper hit or head crit, without double-stacking on exposed core): 2.5x + shatters Silence Dome
	if kind == Kind.MYSTIC and amt > 0.0:
		var on_exposed_core: bool = damage_parts != null and damage_parts.is_point_exposed_core(hit_pos)
		var front_or_high: bool = hit_pos == Vector3.ZERO or (hit_pos.y >= global_position.y + 1.35 and _flat(hit_pos - global_position).dot(_fwd()) >= -0.15)
		var hit_lantern: bool = (is_crit and not on_exposed_core) or (front_or_high and not on_exposed_core)
		if hit_lantern:
			amt *= mystic_lantern_weakpoint_mult
		if (hit_lantern or on_exposed_core) and _dome_left > 0.0 and _is_authority_host():
			_dome_left = 0.0
			_set_dome(false)
			st = maxf(st, mystic_lantern_shatter_stun)
			_emit_popup(global_position + Vector3(0.0, 2.8, 0.0), "LANTERN SHATTERED!", Color(0.55, 0.95, 1.0))

	# Archdemon exposed chest reactor after Dive-Slam or Parry
	if kind == Kind.ARCHDEMON:
		if _exposed_t > 0.0:
			amt *= arch_exposed_mult
		if ai == AI.TELEGRAPH or ai == AI.ATTACK:
			st = 0.0

	# Goliath carries super-armor through Fault-Lines slam (can still be staggered out of Siege Grab!)
	if kind == Kind.GOLIATH and _attack == "fault" and (ai == AI.TELEGRAPH or ai == AI.ATTACK):
		st = 0.0

	# Stone-Skin Ward absorbs damage before HP (scaled by head crit / exposed core multiplier!)
	if stone_ward > 0.0 and amt > 0.0:
		var ward_mult: float = 1.0
		if damage_parts != null and damage_parts.is_point_exposed_core(hit_pos):
			var c_idx: int = damage_parts.find_exposed_core_index(hit_pos)
			if c_idx >= 0:
				ward_mult = float(damage_parts.get_part_spec_summary(c_idx).get("crit_mult", EnemyDamageParts.CRIT_BASE_MULT))
		elif is_crit:
			ward_mult = EnemyDamageParts.CRIT_BASE_MULT
		var eff_ward_dmg: float = amt * ward_mult
		var absorbed: float = minf(stone_ward, eff_ward_dmg)
		stone_ward = maxf(0.0, stone_ward - absorbed)
		amt = maxf(0.0, (eff_ward_dmg - absorbed) / maxf(1.0, ward_mult))
		if stone_ward <= 0.01:
			stone_ward = 0.0
			_set_ward_vis(false)
			_emit_popup(global_position + Vector3(0.0, BODY_HEIGHT[kind] + 0.4, 0.0), "WARD BROKEN!", Color(0.5, 0.9, 1.0))
		if amt <= 0.01:
			super.take_damage(0.0, impulse * 0.2, false, st, hit_pos, attacker_peer)
			return

	super.take_damage(amt, impulse, is_crit, st, hit_pos, attacker_peer)

func _die() -> void:
	if is_belfry():
		_dome_left = 0.0
		_set_dome(false)
		_set_laser(false, false)
		_set_ward_vis(false)
		_fault_timer = 0.0
	super._die()

func _cancel_attack() -> void:
	if is_belfry():
		_set_laser(false, false)
		_combo_step = 0
	super._cancel_attack()

# --------------------------------------------------------------------------------------------
# Brain
# --------------------------------------------------------------------------------------------

func _ai_tick(delta: float) -> void:
	if is_belfry():
		_exposed_t = maxf(0.0, _exposed_t - delta)
		if kind == Kind.ARCHDEMON:
			_update_archdemon_phase()
		if kind == Kind.MYSTIC and _dome_left > 0.0:
			_tick_silence_dome(delta)
		if kind == Kind.GOLIATH and _fault_timer > 0.0:
			_tick_fault_detonation(delta)
	super._ai_tick(delta)

func _tick_silence_dome(delta: float) -> void:
	_dome_left -= delta
	if _dome_left <= 0.0:
		_dome_left = 0.0
		_set_dome(false)
		return
	_dome_tick += delta
	if _dome_tick < 0.25:
		return
	_dome_tick = 0.0
	for p: Node3D in _players():
		if _flat(p.global_position - global_position).length() <= mystic_dome_radius:
			_silence_player(p, 0.65)

func _tick_fault_detonation(delta: float) -> void:
	_fault_timer -= delta
	if _fault_timer > 0.0:
		return
	_fault_timer = 0.0
	for d: Vector3 in _fault_dirs:
		_emit_blast(_fault_origin + d * (goliath_fault_length * 0.5), 2.8, Color(0.35, 0.9, 1.0))
	for p: Node3D in _players():
		if not _grounded(p):
			continue
		var rel: Vector3 = _flat(p.global_position - _fault_origin)
		for d: Vector3 in _fault_dirs:
			var along: float = rel.dot(d)
			var lat: float = absf(rel.dot(d.cross(Vector3.UP)))
			if along >= -1.0 and along <= goliath_fault_length and lat <= goliath_fault_width * 0.5:
				_hurt(p, goliath_fault_damage, true)
				break

func _update_archdemon_phase() -> void:
	var ratio: float = health / maxf(1.0, max_health)
	var np: int = 1
	if ratio < arch_phase3_hp:
		np = 3
	elif ratio < arch_phase2_hp:
		np = 2
	if np != phase and ai != AI.DEAD:
		if np == 2:
			_enter_boss_mode(2, "FRACTURED BELFRY", Color(1.0, 0.78, 0.18))
			_spawn_cover_pillars()
			var sq2: Array[int] = []
			sq2.assign([Kind.SENTRY, Kind.SLAYER, Kind.MYSTIC])
			_summon_tactical_wave(sq2, 3)
			_summon_cd = 24.0
		else:
			_enter_boss_mode(3, "SOLAR APOCALYPSE", Color(1.0, 0.92, 0.36))
			if _pillars.size() < 2:
				_spawn_cover_pillars()
			var sq3: Array[int] = []
			sq3.assign([Kind.SLAYER, Kind.SENTRY, Kind.MYSTIC, Kind.SLAYER])
			_summon_tactical_wave(sq3, 4)
			_summon_cd = 22.0

func _spawn_cover_pillars() -> void:
	for i: int in range(arch_pillar_count):
		_pillar_seq += 1
		var ang: float = TAU * float(i) / float(maxi(1, arch_pillar_count)) + 0.5
		var pos: Vector3 = global_position + Vector3(cos(ang), 0.0, sin(ang)) * 10.5
		var nm: String = "%s_pil_%d" % [String(name), _pillar_seq]
		if multiplayer.has_multiplayer_peer():
			_spawn_pillar_rpc.rpc(nm, pos)
		else:
			_spawn_pillar_rpc(nm, pos)

func _tick_chase(delta: float) -> void:
	if not is_belfry():
		super._tick_chase(delta)
		return
	if _target == null:
		_halt(delta)
		_net_clip("idle")
		return
	var to_t: Vector3 = _dir_to(_target.global_position)
	var dist: float = _flat(_target.global_position - global_position).length()
	var spd: float = MOVE_SPEED[kind] * (1.0 + 0.16 * float(phase - 1) if kind == Kind.ARCHDEMON else 1.0)
	match kind:
		Kind.SENTRY:
			_face(to_t, delta, 9.0)
			if dist < sentry_preferred_min:
				_move(-to_t, spd * 1.1, delta)
			elif dist > sentry_preferred_max:
				_move(to_t, spd, delta)
			else:
				_strafe_t -= delta
				if _strafe_t <= 0.0:
					_strafe_t = randf_range(1.6, 3.0)
					_strafe_sign = -_strafe_sign
				_move(to_t.cross(Vector3.UP) * _strafe_sign, spd * 0.65, delta)
			if dist < 8.5 and _ready_cd("hop"):
				_begin_attack("hop")
			elif dist < 34.0 and _ready_cd("rail"):
				_begin_attack("rail")
			elif dist < 24.0 and _ready_cd("burst"):
				_begin_attack("burst")
		Kind.MYSTIC:
			_face(to_t, delta, 7.0)
			if dist < 5.5:
				_move(-to_t, spd, delta)
			elif dist > 11.0:
				_move(to_t, spd, delta)
			else:
				_strafe_t -= delta
				if _strafe_t <= 0.0:
					_strafe_t = randf_range(1.8, 3.2)
					_strafe_sign = -_strafe_sign
				_move(to_t.cross(Vector3.UP) * _strafe_sign, spd * 0.6, delta)
			if _dome_left <= 0.0 and dist < 13.0 and _ready_cd("dome"):
				_begin_attack("dome")
			elif _ready_cd("ward") and dist < 22.0:
				_begin_attack("ward")
		Kind.SLAYER:
			_face(to_t, delta, 12.0)
			_move(to_t, spd, delta)
			var airborne_target: bool = _target.global_position.y - global_position.y > 1.2
			if (airborne_target or (dist > 6.5 and dist < 17.0)) and _ready_cd("wingdive"):
				_begin_attack("wingdive")
			elif dist < slayer_claw_reach and _ready_cd("claw1"):
				_combo_step = 1
				_begin_attack("claw1")
		Kind.GOLIATH:
			_face(to_t, delta, 5.0)
			_move(to_t, spd, delta)
			if dist < 9.0 and dist > 2.2 and _ready_cd("grab"):
				_begin_attack("grab")
			elif dist < 15.0 and _ready_cd("fault"):
				_begin_attack("fault")
		Kind.ARCHDEMON:
			_face(to_t, delta, 4.5)
			if dist > 13.0:
				_move(to_t, spd, delta)
			elif dist < 6.5:
				_move(-to_t, spd * 0.5, delta)
			else:
				_halt(delta)
			_archdemon_choose(dist)
	if ai == AI.CHASE:
		_loco_clip(1.0)

func _archdemon_choose(dist: float) -> void:
	if phase >= 3 and _ready_cd("solar_barrage"):
		_begin_attack("solar_barrage")
	elif phase >= 3 and _ready_cd("cataclysm"):
		_begin_attack("cataclysm")
	elif phase >= 2 and _ready_cd("fault_star"):
		_begin_attack("fault_star")
	elif phase >= 2 and _ready_cd("discharge"):
		_begin_attack("discharge")
	elif dist < 8.5 and _ready_cd("cleave"):
		_begin_attack("cleave")
	elif _ready_cd("curtain"):
		_begin_attack("curtain")
	elif phase >= 2 and _summon_cd <= 0.0 and _count_live_adds() < (2 if phase == 2 else 3):
		_summon_cd = 24.0 if phase == 2 else 22.0
		var sq: Array[int] = []
		if phase == 2:
			sq.assign([Kind.SENTRY, Kind.SLAYER])
		else:
			sq.assign([Kind.SLAYER, Kind.MYSTIC, Kind.SENTRY])
		_summon_tactical_wave(sq, 3 if phase == 2 else 4)

# --------------------------------------------------------------------------------------------
# Attack Lifecycle
# --------------------------------------------------------------------------------------------

func _begin_attack(name_: String) -> void:
	super._begin_attack(name_)
	if not is_belfry():
		return
	var def: Dictionary = ATTACKS[name_]
	var tele_t: float = float(def["tele_t"])
	var col: Color = Color(0.35, 0.88, 1.0)
	match name_:
		"rail":
			_set_laser(true, false)
		"burst":
			col = Color(0.45, 0.92, 1.0)
		"dome":
			_emit_indicator(0, global_position, 0.0, mystic_dome_radius, 0.0, tele_t, Color(0.28, 0.72, 1.0))
		"ward":
			col = Color(0.55, 0.95, 1.0)
		"wingdive":
			col = Color(0.5, 0.85, 1.0)
			_locked_pos = _predict_target(0.3)
		"tailwhip":
			col = Color(1.0, 0.8, 0.3)
			_emit_indicator(0, global_position, 0.0, slayer_tail_radius, 0.0, tele_t, Color(0.45, 0.9, 1.0))
		"fault":
			_fault_origin = global_position
			_fault_dirs.clear()
			var base_dir: Vector3 = _locked_dir
			for deg: float in [0.0, 90.0, 45.0, -45.0]:
				var d: Vector3 = base_dir.rotated(Vector3.UP, deg_to_rad(deg))
				_fault_dirs.append(d)
				_emit_indicator(1, global_position, atan2(-d.x, -d.z), goliath_fault_length, goliath_fault_width, tele_t + goliath_fault_delay, Color(0.35, 0.92, 1.0))
		"grab":
			col = Color(1.0, 0.25, 0.25)
			_emit_popup(global_position + Vector3(0.0, BODY_HEIGHT[kind] + 0.6, 0.0), "UNBLOCKABLE GRAB!", Color(1.0, 0.35, 0.35))
			_emit_indicator(1, global_position, rotation.y, 10.0, 2.4, tele_t, Color(1.0, 0.25, 0.25))
		"curtain":
			_curtain_wave_idx = 0
		"cleave":
			col = Color(0.95, 0.45, 1.0)
		"discharge":
			col = Color(0.85, 0.96, 1.0)
			if _pillars.is_empty():
				_spawn_cover_pillars()
			_emit_popup(global_position + Vector3(0.0, BODY_HEIGHT[kind] + 0.8, 0.0), "CORE DISCHARGE — USE PILLARS!", Color(1.0, 0.86, 0.32))
			_emit_indicator(0, global_position, 0.0, arch_discharge_radius, 0.0, tele_t, Color(1.0, 0.78, 0.24))
		"cataclysm":
			_cataclysm_orbs_fired = false
			_locked_pos = _predict_target(0.6)
			_emit_indicator(0, _locked_pos, 0.0, arch_cataclysm_radius, 0.0, tele_t + 0.45, Color(1.0, 0.82, 0.22))
		"fault_star":
			col = Color(1.0, 0.76, 0.16)
			_boss_lane_dirs.clear()
			var rays: int = 5 if phase < 3 else 6
			var base_a: float = atan2(-_locked_dir.x, -_locked_dir.z)
			for ri: int in range(rays):
				var a: float = base_a + TAU * float(ri) / float(rays)
				var d: Vector3 = Vector3(-sin(a), 0.0, -cos(a))
				_boss_lane_dirs.append(d)
				_emit_indicator(1, global_position, a, 18.5, 2.5, tele_t, Color(1.0, 0.78, 0.18))
		"solar_barrage":
			col = Color(1.0, 0.90, 0.32)
			_boss_rain_pts.clear()
			for p: Node3D in _players():
				_boss_rain_pts.append(_predict_target(0.65) if p == _target else p.global_position)
			var extra_s: int = maxi(4, 6 - _boss_rain_pts.size())
			for si: int in range(extra_s):
				var ang: float = TAU * float(si) / float(extra_s) + randf_range(-0.3, 0.3)
				var pt: Vector3 = global_position + Vector3(cos(ang), 0.0, sin(ang)) * randf_range(7.0, 15.0)
				pt.y = global_position.y
				_boss_rain_pts.append(pt)
			for spt: Vector3 in _boss_rain_pts:
				_emit_indicator(0, spt, 0.0, 3.5, 0.0, tele_t, Color(1.0, 0.84, 0.24))
	if multiplayer.has_multiplayer_peer():
		_tele_light_rpc.rpc(true, col)
	else:
		_tele_light_rpc(true, col)

func _tick_telegraph(delta: float) -> void:
	if not is_belfry():
		super._tick_telegraph(delta)
		return
	var tele_t: float = float(ATTACKS[_attack]["tele_t"])
	if _target != null and _state_t < tele_t * 0.7:
		match _attack:
			"rail", "burst", "wingdive", "claw1", "claw2", "grab", "cleave", "curtain":
				_locked_dir = _dir_to(_target.global_position)
				_face(_locked_dir, delta, 10.0)
	if _attack == "rail" and _state_t >= tele_t * 0.72:
		_set_laser(true, true)
	if _attack == "cataclysm" and _state_t > 0.35:
		# Lift off during wind-up to rain arc-orbs
		velocity.y = lerpf(velocity.y, 4.5, clampf(delta * 6.0, 0.0, 1.0))
		if not _cataclysm_orbs_fired and _state_t >= tele_t * 0.65:
			_cataclysm_orbs_fired = true
			_fire_cataclysm_orbs()
	super._tick_telegraph(delta)

func _tick_attack(delta: float) -> void:
	if not is_belfry():
		super._tick_attack(delta)
		return
	var def: Dictionary = ATTACKS[_attack]
	var dur: float = float(def["dur"])
	var impact: float = float(def["impact"])
	match _attack:
		"hop":
			if _state_t < 0.08:
				var away: Vector3 = (-_locked_dir + _locked_dir.cross(Vector3.UP) * _strafe_sign * 0.7).normalized()
				velocity.x = away.x * sentry_hop_horiz
				velocity.z = away.z * sentry_hop_horiz
				velocity.y = sentry_hop_vy
		"wingdive":
			if _state_t < 0.45:
				var d: Vector3 = _locked_dir
				velocity.x = d.x * slayer_dive_speed
				velocity.z = d.z * slayer_dive_speed
				_slayer_hit_sphere(BODY_RADIUS[kind] + 1.4, slayer_dive_damage, false)
			else:
				_halt(delta)
		"grab":
			if _state_t < 0.55:
				velocity.x = _locked_dir.x * goliath_grab_speed
				velocity.z = _locked_dir.z * goliath_grab_speed
				_goliath_grab_check()
			else:
				_halt(delta)
		"curtain":
			_tick_curtain(delta)
		"cleave":
			if _state_t < 0.40:
				velocity.x = _locked_dir.x * arch_cleave_speed
				velocity.z = _locked_dir.z * arch_cleave_speed
				_arch_cleave_check()
			else:
				_halt(delta)
		"cataclysm":
			if _state_t < impact:
				var to_lock: Vector3 = _flat(_locked_pos - global_position)
				velocity.x = to_lock.x * 3.0
				velocity.z = to_lock.z * 3.0
				velocity.y = -18.0
			else:
				_halt(delta)
		_:
			_halt(delta)
	if not _impact_done and _state_t >= impact and not (_attack in ["hop", "wingdive", "grab", "curtain", "cleave"]):
		_impact_done = true
		_do_impact()
	if _state_t >= dur:
		_end_attack()

func _end_attack() -> void:
	var finished: String = _attack
	if finished == "rail":
		_set_laser(false, false)
	super._end_attack()
	if not is_belfry():
		return
	# Slayer 3-hit roll-catch combo: claw1 -> claw2 -> delayed tailwhip
	if kind == Kind.SLAYER and ai != AI.DEAD and stagger_timer <= 0.0 and _target != null:
		if finished == "claw1" and _combo_step == 1:
			_combo_step = 2
			_begin_attack("claw2")
			return
		elif finished == "claw2" and _combo_step == 2:
			_combo_step = 3
			_begin_attack("tailwhip")
			return
		elif finished == "tailwhip":
			_combo_step = 0
			_cd["claw1"] = 4.0
	# Archdemon phase speed scaling + exposed reactor window after Cathedral Dive-Slam
	if kind == Kind.ARCHDEMON:
		if finished == "cataclysm":
			_exposed_t = 3.0
			_emit_popup(global_position + Vector3(0.0, 4.8, 0.0), "REACTOR EXPOSED!", Color(0.55, 1.0, 0.8))
		if phase > 1:
			for k: Variant in _cd.keys():
				_cd[k] = float(_cd[k]) * (1.0 - 0.14 * float(phase - 1))

func _do_impact() -> void:
	if not is_belfry():
		super._do_impact()
		return
	match _attack:
		"rail":
			_set_laser(false, false)
			var dir: Vector3 = _aim_at_target()
			_fire_orb(_muzzle(), dir, sentry_rail_speed, sentry_rail_damage, Color(0.7, 0.98, 1.0))
			_emit_blast(_muzzle(), 1.4, Color(0.4, 0.95, 1.0))
		"burst":
			var base: Vector3 = _aim_at_target()
			var spread: float = deg_to_rad(bullet_fan_spread_deg)
			for i: int in range(sentry_burst_count):
				var off: float = (float(i) - float(sentry_burst_count - 1) * 0.5) * spread
				_fire_orb(_muzzle(), base.rotated(Vector3.UP, off), sentry_burst_speed, sentry_burst_damage, Color(0.35, 0.9, 1.0))
		"dome":
			_dome_left = mystic_dome_duration
			_dome_tick = 0.25
			_set_dome(true)
			_emit_blast(global_position, mystic_dome_radius * 0.7, Color(0.28, 0.72, 1.0))
			_emit_popup(global_position + Vector3(0.0, 2.8, 0.0), "SILENCE DOME!", Color(0.4, 0.85, 1.0))
		"ward":
			apply_stone_ward(mystic_ward_amount)
			for n: Node in get_parent().get_children():
				var ally: BelfryEnemy = n as BelfryEnemy
				if ally != null and ally != self and ally.ai != AI.DEAD and ally.global_position.distance_to(global_position) <= mystic_ward_range:
					ally.apply_stone_ward(mystic_ward_amount)
			var gap: int = randi() % mystic_ring_count
			for ri: int in range(mystic_ring_count):
				if ri == gap or ri == (gap + 1) % mystic_ring_count:
					continue
				var ang: float = TAU * float(ri) / float(mystic_ring_count)
				_fire_orb(_muzzle(), Vector3.FORWARD.rotated(Vector3.UP, ang), mystic_ring_speed, mystic_ring_damage, Color(0.45, 0.9, 1.0))
		"claw1", "claw2":
			_slayer_claw_cone()
		"tailwhip":
			_emit_blast(global_position, slayer_tail_radius, Color(0.45, 0.9, 1.0))
			for p: Node3D in _players():
				if _flat(p.global_position - global_position).length() <= slayer_tail_radius and _grounded(p):
					_hurt(p, slayer_tail_damage, false)
			var low_origin: Vector3 = global_position + Vector3(0.0, 0.45, 0.0)
			for i: int in range(slayer_tail_shard_count):
				var ang: float = TAU * float(i) / float(slayer_tail_shard_count)
				_fire_orb(low_origin, Vector3.FORWARD.rotated(Vector3.UP, ang), slayer_tail_shard_speed, 14.0, Color(0.55, 0.9, 1.0))
		"fault":
			_fault_timer = goliath_fault_delay
			_emit_blast(global_position, 3.0, Color(0.35, 0.92, 1.0))
		"discharge":
			_do_core_discharge()
		"cataclysm":
			_emit_blast(global_position, arch_cataclysm_radius, Color(1.0, 0.80, 0.22))
			for p: Node3D in _players():
				if _flat(p.global_position - global_position).length() <= arch_cataclysm_radius and _grounded(p):
					_hurt(p, arch_cataclysm_damage, true)
		"fault_star":
			_strike_boss_lanes(_boss_lane_dirs, 18.5, 2.5, 46.0, Color(1.0, 0.78, 0.18), false)
			if get_parent() != null:
				for d: Vector3 in _boss_lane_dirs:
					var mid: Vector3 = global_position + d * 7.5 + Vector3(0.0, 0.4, 0.0)
					VfxManager.spawn_material_chunks(get_parent(), mid, Vector3.UP, global_position.y, "stone", Color(0.54, 0.48, 0.36), Color(1.0, 0.82, 0.24), 2, 1.15)
					VfxManager.spawn_smoke_plume(get_parent(), mid, Color(0.46, 0.42, 0.34), 2, 1.0, 1.9, 0.85, Color(1.0, 0.80, 0.20, 0.45))
		"solar_barrage":
			for spt: Vector3 in _boss_rain_pts:
				_emit_blast(spt, 3.5, Color(1.0, 0.84, 0.24))
				if get_parent() != null:
					VfxManager.spawn_material_chunks(get_parent(), spt + Vector3(0.0, 0.6, 0.0), Vector3.UP, global_position.y, "stone", Color(0.52, 0.46, 0.35), Color(1.0, 0.86, 0.26), 2, 1.1)
					VfxManager.spawn_smoke_plume(get_parent(), spt + Vector3(0.0, 0.4, 0.0), Color(0.48, 0.44, 0.34), 2, 1.1, 2.0, 0.85, Color(1.0, 0.86, 0.26, 0.50))
				for p: Node3D in _players():
					if _flat(p.global_position - spt).length() <= 3.5 and _grounded(p):
						_hurt(p, 46.0, true)
			# Sweeping 12-orb golden spiral bullet-hell ring
			var ring_o: Vector3 = global_position + Vector3(0.0, 1.15, 0.0)
			for k: int in range(12):
				var ang: float = TAU * float(k) / 12.0 + 0.25
				_fire_orb(ring_o, Vector3.FORWARD.rotated(Vector3.UP, ang), 13.5, 18.0, Color(1.0, 0.84, 0.22))

func _slayer_claw_cone() -> void:
	var f: Vector3 = _fwd()
	for p: Node3D in _players():
		var rel: Vector3 = _flat(p.global_position - global_position)
		if rel.length() <= slayer_claw_reach and (rel.length() < 0.8 or rel.normalized().dot(f) > 0.1):
			var res: String = _hurt(p, slayer_claw_damage, false)
			if res == "parried":
				_combo_step = 0
				stagger_timer = slayer_parry_break_stun
				_emit_popup(global_position + Vector3(0.0, 2.4, 0.0), "COMBO BROKEN!", Color(1.0, 0.9, 0.35))

func _slayer_hit_sphere(radius: float, dmg: float, unblockable: bool) -> void:
	for p: Node3D in _players():
		var pid: int = p.get_multiplayer_authority()
		if _hit_peers.has(pid):
			continue
		var rel: Vector3 = p.global_position - global_position
		if Vector2(rel.x, rel.z).length() <= radius and absf(rel.y) < 2.2:
			_hit_peers[pid] = true
			var res: String = _hurt_unblockable(p, dmg, false) if unblockable else _hurt(p, dmg, false)
			if res == "parried":
				stagger_timer = slayer_parry_break_stun
				_emit_popup(global_position + Vector3(0.0, 2.4, 0.0), "PARRIED!", Color(1.0, 0.9, 0.35))

func _goliath_grab_check() -> void:
	for p: Node3D in _players():
		var pid: int = p.get_multiplayer_authority()
		if _hit_peers.has(pid):
			continue
		var rel: Vector3 = p.global_position - global_position
		if Vector2(rel.x, rel.z).length() <= goliath_grab_reach and absf(rel.y) < 2.4:
			_hit_peers[pid] = true
			_hurt_unblockable(p, goliath_grab_damage, false)
			_emit_blast(p.global_position, 2.4, Color(1.0, 0.35, 0.3))

func _arch_cleave_check() -> void:
	for p: Node3D in _players():
		var pid: int = p.get_multiplayer_authority()
		if _hit_peers.has(pid):
			continue
		if _flat(p.global_position - global_position).length() <= BODY_RADIUS[kind] + 2.4:
			_hit_peers[pid] = true
			var res: String = _hurt(p, arch_cleave_damage, false)
			if res == "parried":
				stagger_timer = 1.5
				_exposed_t = 3.0
				_emit_popup(global_position + Vector3(0.0, 4.8, 0.0), "PARRIED — REACTOR EXPOSED!", Color(1.0, 0.92, 0.4))

func _tick_curtain(delta: float) -> void:
	_halt(delta)
	var sweep_t: float = clampf((_state_t - 0.15) / 1.35, 0.0, 1.0)
	var base_yaw: float = atan2(-_locked_dir.x, -_locked_dir.z)
	var arc: float = deg_to_rad(100.0 if phase < 3 else 130.0)
	rotation.y = base_yaw + lerpf(arc * 0.5, -arc * 0.5, sweep_t)
	var waves: int = arch_curtain_waves + (2 if phase >= 3 else 0)
	var target_idx: int = int(floor(sweep_t * float(waves)))
	if target_idx > _curtain_wave_idx and _curtain_wave_idx < waves:
		_curtain_wave_idx += 1
		# Alternating HIGH (slide under) and LOW (jump over) plasma curtain rows
		var high_row: bool = (_curtain_wave_idx % 2) == 0
		var y_off: float = 1.65 if high_row else 0.45
		var col: Color = Color(0.95, 0.45, 1.0) if high_row else Color(0.35, 0.92, 1.0)
		var origin: Vector3 = Vector3(global_position.x, global_position.y + y_off, global_position.z) + _fwd() * 1.4
		var fan: int = 5 if phase < 3 else 7
		var sp: float = deg_to_rad(12.0)
		for i: int in range(fan):
			var off: float = (float(i) - float(fan - 1) * 0.5) * sp
			var dir: Vector3 = _fwd().rotated(Vector3.UP, off)
			_fire_orb(origin, dir, arch_curtain_speed, arch_curtain_damage, col)

func _fire_cataclysm_orbs() -> void:
	var origin: Vector3 = global_position + Vector3(0.0, 3.6, 0.0)
	for i: int in range(arch_cataclysm_orbs):
		var ang: float = TAU * float(i) / float(arch_cataclysm_orbs)
		var dir: Vector3 = (Vector3(cos(ang), -0.35, sin(ang))).normalized()
		_fire_orb(origin, dir, 15.0, 18.0, Color(0.55, 0.95, 1.0))

func _do_core_discharge() -> void:
	_emit_blast(global_position, arch_discharge_radius * 0.65, Color(0.6, 0.96, 1.0))
	var used_pillars: Array[Node3D] = []
	for p: Node3D in _players():
		var rel: Vector3 = _flat(p.global_position - global_position)
		if rel.length() > arch_discharge_radius:
			continue
		var cover: Node3D = _find_covering_pillar(p.global_position)
		if cover != null:
			if not used_pillars.has(cover):
				used_pillars.append(cover)
		else:
			_hurt(p, arch_discharge_damage, true)
	# Shatter any pillar that absorbed the blast (finite cover!)
	for pil: Node3D in used_pillars:
		if pil != null and is_instance_valid(pil):
			var nm: String = String(pil.name)
			if multiplayer.has_multiplayer_peer():
				_shatter_pillar_rpc.rpc(nm)
			else:
				_shatter_pillar_rpc(nm)

func _find_covering_pillar(player_pos: Vector3) -> Node3D:
	var to_p: Vector3 = _flat(player_pos - global_position)
	var p_dist: float = to_p.length()
	if p_dist < 1.0:
		return null
	var dir: Vector3 = to_p / p_dist
	for pil: Node3D in _pillars:
		if pil == null or not is_instance_valid(pil):
			continue
		var to_pil: Vector3 = _flat(pil.global_position - global_position)
		var along: float = to_pil.dot(dir)
		if along > 0.5 and along < p_dist:
			var perp: float = (to_pil - dir * along).length()
			if perp <= 1.9:
				return pil
	return null
