class_name CanopyEnemy
extends FoundryEnemy
## Mountain 2 "The Canopy" enemies: Stag, Bear, Boar, Lynx, Hawk and the Arbor Fabricator boss.
## Feral pack hunt: beasts hunt from behind (Lynx), overhead (Hawk) and straight through cover (Boar, Bear),
## and weaponise Green Resin Snare Pools. Server-authoritative like FoundryEnemy; clients only play visuals.

@export_group("Beast Pack")
@export var pack_speed_bonus: float = 0.25
@export var overclock_speed: float = 1.3
@export var overclock_seconds: float = 6.0

@export_group("Lynx")
@export var lynx_pounce_damage: float = 34.0
@export var lynx_pounce_speed: float = 26.0
@export var lynx_orbit_radius: float = 7.5
@export var lynx_stalk_time: float = 1.4
@export var lynx_slow_seconds: float = 0.6

@export_group("Boar")
@export var boar_frontal_reduction: float = 0.8
@export var boar_charge_speed: float = 22.0
@export var boar_charge_damage: float = 38.0
@export var boar_concuss_seconds: float = 2.2
@export var boar_exposed_mult: float = 2.0
@export var boar_trail_spacing: float = 4.0

@export_group("Hawk")
@export var hawk_altitude: float = 10.0
@export var hawk_orbit_radius: float = 12.0
@export var hawk_feather_damage: float = 14.0
@export var hawk_feather_speed: float = 22.0
@export var hawk_dive_speed: float = 32.0
@export var hawk_dive_damage: float = 36.0
@export var hawk_crash_seconds: float = 2.5

@export_group("Stag")
@export var stag_gore_damage: float = 30.0
@export var stag_gore_length: float = 15.0
@export var stag_gore_speed: float = 20.0
@export var stag_gore_angle_deg: float = 26.0

@export_group("Bear")
@export var bear_claw_damage: float = 24.0
@export var bear_claw_reach: float = 3.6
@export var bear_maul_damage: float = 44.0
@export var bear_maul_shield_drain: float = 280.0
@export var bear_slam_damage: float = 40.0
@export var bear_slam_radius: float = 3.8
@export var bear_fury_step: float = 0.2

@export_group("Fabricator")
@export var fab_laser_damage: float = 22.0
@export var fab_laser_range: float = 20.0
@export var fab_mortar_damage: float = 7.0
@export var fab_stomp_radius: float = 9.5
@export var fab_stomp_damage: float = 44.0
@export var fab_jam_fraction: float = 0.07
@export var fab_jam_stun: float = 3.5
@export var fab_enraged_hp: float = 0.5
@export var fab_phase2_hp: float = 0.66
@export var fab_phase3_hp: float = 0.33

@export_group("Resin")
@export var snare_radius: float = 2.6
@export var snare_duration: float = 7.0
@export var snare_seconds: float = 1.2

var buff_t: float = 0.0
var _claw_chain: int = 0
var _stalk_t: float = 0.0
var _orbit_sign: float = 1.0
var _cloaked: bool = false
var _concuss_t: float = 0.0
var _charge_travel: float = 0.0
var _trail_accum: float = 0.0
var _crash_t: float = 0.0
var _gore_front: float = 0.0
var _gore_dirs: Array[Vector3] = []
var _jam_damage: float = 0.0
var _printing: bool = false
var _beam: MeshInstance3D = null
var _beam_hit_cd: Dictionary = {}
var _leap_from: Vector3 = Vector3.ZERO

func is_canopy() -> bool:
	return kind >= Kind.STAG and kind <= Kind.FABRICATOR

func _build_capsule() -> void:
	super._build_capsule()
	if kind == Kind.FABRICATOR:
		_beam = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(1.0, 0.85, fab_laser_range)
		_beam.mesh = bm
		_beam.position = Vector3(0.0, 1.15, -fab_laser_range * 0.5 - 2.6)
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.3, 1.0, 0.45, 0.62)
		_beam.material_override = m
		_beam.visible = false
		add_child(_beam)

func _die() -> void:
	if is_canopy():
		_printing = false
		_beam_on(false)
		_set_cloak(false)
	super._die()

# --------------------------------------------------------------------------------------------
# Replicated presentation
# --------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _spawn_snare_rpc(pos: Vector3, radius: float, duration: float, delay: float, dmg: float) -> void:
	var sn: ResinSnare = ResinSnare.new()
	sn.snare_seconds = snare_seconds
	sn.setup(pos, radius, duration, delay, dmg, self)
	get_parent().add_child(sn)
	sn.global_position = pos

@rpc("authority", "call_local", "reliable")
func _cloak_rpc(on: bool) -> void:
	_cloaked = on
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(_visual, meshes)
	for mi: MeshInstance3D in meshes:
		mi.transparency = 0.82 if on else 0.0
	if damage_parts != null:
		damage_parts.set_cloaked(on)
	if gait_rig != null:
		gait_rig.set_cloaked(on)

@rpc("authority", "call_local", "reliable")
func _beam_rpc(on: bool) -> void:
	if _beam != null:
		_beam.visible = on

func _snare(pos: Vector3, radius: float, delay: float, dmg: float = 0.0) -> void:
	if multiplayer.has_multiplayer_peer():
		_spawn_snare_rpc.rpc(pos, radius, snare_duration, delay, dmg * dmg_mult)
	else:
		_spawn_snare_rpc(pos, radius, snare_duration, delay, dmg * dmg_mult)

func _set_cloak(on: bool) -> void:
	if on == _cloaked:
		return
	if multiplayer.has_multiplayer_peer():
		_cloak_rpc.rpc(on)
	else:
		_cloak_rpc(on)

func _beam_on(on: bool) -> void:
	if multiplayer.has_multiplayer_peer():
		_beam_rpc.rpc(on)
	else:
		_beam_rpc(on)

func _snare_player(p: Node3D, seconds: float) -> void:
	if multiplayer.has_multiplayer_peer():
		p.rpc_id(p.get_multiplayer_authority(), "apply_snare", seconds)
	else:
		p.call("apply_snare", seconds)

# --------------------------------------------------------------------------------------------
# Damage rules
# --------------------------------------------------------------------------------------------

func take_damage(amount: float, impulse: Vector3 = Vector3.ZERO, is_crit: bool = false, stagger_sec: float = 0.0, hit_pos: Vector3 = Vector3.ZERO, attacker_peer: int = 0) -> void:
	if not is_canopy() or ai == AI.DEAD:
		super.take_damage(amount, impulse, is_crit, stagger_sec, hit_pos, attacker_peer)
		return
	var amt: float = amount
	var st: float = stagger_sec
	match kind:
		Kind.BOAR:
			var tusk_broken: bool = damage_parts != null and damage_parts.is_part_broken_by_id("tusk_faceplate")
			if _concuss_t > 0.0:
				amt *= boar_exposed_mult
			elif not tusk_broken and hit_pos != Vector3.ZERO and _flat(hit_pos - global_position).normalized().dot(_fwd()) > 0.35:
				amt *= (1.0 - boar_frontal_reduction)
				st = 0.0
		Kind.HAWK:
			if _crash_t > 0.0:
				amt *= 2.0
			elif _attack == "talon" and ai == AI.TELEGRAPH and amount >= 1.0 and _is_authority_host():
				# Shot while tucking its wings: aerial stagger crashes it to the floor
				_crash_t = hawk_crash_seconds
				st = hawk_crash_seconds
				_emit_popup(global_position + Vector3(0.0, 1.5, 0.0), "CRASHED!", Color(0.6, 1.0, 0.6))
		Kind.FABRICATOR:
			st = 0.0
			if _printing and _is_authority_host():
				_jam_damage += amt
				if _jam_damage >= max_health * fab_jam_fraction:
					_jam_print()
		Kind.BEAR:
			if ai == AI.TELEGRAPH and _attack == "maul":
				st = 0.0
	super.take_damage(amt, impulse, is_crit, st, hit_pos, attacker_peer)

func _jam_print() -> void:
	_printing = false
	_jam_damage = 0.0
	_cd["print"] = 8.0
	stagger_timer = fab_jam_stun
	_emit_popup(global_position + Vector3(0.0, 6.0, 0.0), "EXTRUDER JAMMED!", Color(0.5, 1.0, 0.5))
	_beam_on(false)

# --------------------------------------------------------------------------------------------
# Brain
# --------------------------------------------------------------------------------------------

func _ai_tick(delta: float) -> void:
	if is_canopy():
		buff_t = maxf(0.0, buff_t - delta)
		_concuss_t = maxf(0.0, _concuss_t - delta)
		_crash_t = maxf(0.0, _crash_t - delta)
		if kind == Kind.FABRICATOR:
			_update_fabricator_phase()
		if buff_t > 0.0:
			# Overclock also speeds up cooldowns
			for k: Variant in _cd.keys():
				_cd[k] = maxf(0.0, float(_cd[k]) - delta * (overclock_speed - 1.0))
	super._ai_tick(delta)
	if is_canopy() and kind == Kind.HAWK:
		_hawk_gravity_fix(delta)

func _update_fabricator_phase() -> void:
	var ratio: float = health / maxf(1.0, max_health)
	var np: int = 1
	if ratio < fab_phase3_hp:
		np = 3
	elif ratio < fab_phase2_hp:
		np = 2
	if np != phase and ai != AI.DEAD:
		if np == 2:
			_enter_boss_mode(2, "OVERCLOCKED GANTRY", Color(0.24, 1.0, 0.44))
			var sq2: Array[int] = []
			sq2.assign([Kind.LYNX, Kind.HAWK, Kind.BOAR])
			_summon_tactical_wave(sq2, 3)
		else:
			_enter_boss_mode(3, "BIO-REACTOR MELTDOWN", Color(0.76, 1.0, 0.24))
			var sq3: Array[int] = []
			sq3.assign([Kind.LYNX, Kind.HAWK, Kind.STAG, Kind.BOAR])
			_summon_tactical_wave(sq3, 4)

func _speed(base: float) -> float:
	var s: float = base * (1.0 + pack_speed_bonus if kind != Kind.FABRICATOR else (1.0 + 0.16 * float(phase - 1)))
	if buff_t > 0.0:
		s *= overclock_speed
	return s

func _hawk_gravity_fix(delta: float) -> void:
	# GymDummy applies gravity when airborne; hover by cancelling it unless crashed / dead
	if _crash_t > 0.0 or ai == AI.DEAD or stagger_timer > 0.0:
		return
	velocity.y += _gravity * delta

func _hawk_hold(delta: float, target_y: float) -> void:
	var want: float = clampf((target_y - global_position.y) * 2.5, -9.0, 9.0)
	velocity.y = lerpf(velocity.y, want, clampf(delta * 6.0, 0.0, 1.0))

func _tick_chase(delta: float) -> void:
	if not is_canopy():
		super._tick_chase(delta)
		return
	if _target == null:
		_halt(delta)
		_net_clip("fly" if kind == Kind.HAWK else "idle")
		if kind == Kind.HAWK:
			_hawk_hold(delta, global_position.y)
		return
	var to_t: Vector3 = _dir_to(_target.global_position)
	var dist: float = _flat(_target.global_position - global_position).length()
	var spd: float = _speed(MOVE_SPEED[kind])
	match kind:
		Kind.LYNX:
			_chase_lynx(delta, to_t, dist, spd)
		Kind.BOAR:
			_face(to_t, delta, 4.0)
			var keep: float = 9.0
			if dist > keep + 6.0:
				_move(to_t, spd, delta)
			else:
				# lines itself up for the next charge
				_move(to_t.cross(Vector3.UP) * _strafe_sign, spd * 0.4, delta)
			_strafe_t -= delta
			if _strafe_t <= 0.0:
				_strafe_t = randf_range(1.5, 3.0)
				_strafe_sign = -_strafe_sign
			if dist > 7.0 and dist < 24.0 and _ready_cd("charge"):
				_begin_attack("charge")
		Kind.HAWK:
			_chase_hawk(delta, to_t, dist, spd)
		Kind.STAG:
			_face(to_t, delta, 6.0)
			if dist < 9.0:
				_move(-to_t, spd, delta)
			elif dist > 16.0:
				_move(to_t, spd, delta)
			else:
				_strafe_t -= delta
				if _strafe_t <= 0.0:
					_strafe_t = randf_range(1.4, 2.8)
					_strafe_sign = -_strafe_sign
				_move(to_t.cross(Vector3.UP) * _strafe_sign, spd * 0.6, delta)
			if _ready_cd("call") and _beast_allies() >= 2:
				_begin_attack("call")
			elif _ready_cd("gore") and dist < 18.0:
				_begin_attack("gore")
		Kind.BEAR:
			_face(to_t, delta, 6.0)
			_move(to_t, spd, delta)
			if dist < bear_claw_reach - 0.5 and _ready_cd("claw"):
				_claw_chain = _fury_chain() - 1
				_begin_attack("claw")
			elif dist < 5.0 and _ready_cd("maul"):
				_begin_attack("maul")
			elif dist > 5.0 and dist < 13.0 and _ready_cd("bodyslam") and health / maxf(1.0, max_health) < 0.85:
				_begin_attack("bodyslam")
		Kind.FABRICATOR:
			_face(to_t, delta, 3.0)
			if dist > 11.0:
				_move(to_t, spd, delta)
			elif dist < 6.0:
				_move(-to_t, spd * 0.6, delta)
			else:
				_halt(delta)
			_fab_choose(dist)
	if ai == AI.CHASE:
		if kind == Kind.HAWK:
			_net_clip("fly")
		elif kind == Kind.LYNX and _cloaked and Vector2(velocity.x, velocity.z).length() > 0.6:
			_net_clip("run")
		else:
			_loco_clip(1.0)

func _beast_allies() -> int:
	var n: int = 0
	for c: Node in get_parent().get_children():
		var e: CanopyEnemy = c as CanopyEnemy
		if e != null and e != self and e.ai != AI.DEAD and e.kind != Kind.FABRICATOR:
			n += 1
	return n

func _fury_chain() -> int:
	var ratio: float = health / maxf(1.0, max_health)
	return clampi(1 + int((1.0 - ratio) / bear_fury_step), 1, 4)

func _chase_lynx(delta: float, to_t: Vector3, dist: float, spd: float) -> void:
	# Spirit-camo stalk: circle the target's flank, then pounce
	_set_cloak(true)
	_face(to_t, delta, 10.0)
	_stalk_t += delta
	var tang: Vector3 = to_t.cross(Vector3.UP) * _orbit_sign
	var radial: float = clampf((dist - lynx_orbit_radius) * 0.4, -1.0, 1.0)
	_move((tang + to_t * radial).normalized(), spd * 0.8, delta)
	if _stalk_t > 3.0:
		_stalk_t = 0.0
		_orbit_sign = -_orbit_sign
	if _stalk_t > lynx_stalk_time and dist < 11.0 and _ready_cd("pounce"):
		_begin_attack("pounce")

func _chase_hawk(delta: float, to_t: Vector3, dist: float, spd: float) -> void:
	var tp: Vector3 = _target.global_position
	_face(to_t, delta, 7.0)
	var tang: Vector3 = to_t.cross(Vector3.UP) * _orbit_sign
	var radial: float = clampf((dist - hawk_orbit_radius) * 0.35, -1.0, 1.0)
	if _crash_t > 0.0:
		_halt(delta)
		return
	_move((tang + to_t * radial).normalized(), spd * 0.75, delta)
	_hawk_hold(delta, tp.y + hawk_altitude)
	_strafe_t -= delta
	if _strafe_t <= 0.0:
		_strafe_t = randf_range(3.0, 6.0)
		_orbit_sign = -_orbit_sign
	if dist < 22.0:
		if _ready_cd("talon") and (_target.global_position.y - global_position.y > -6.0 and randf() < 0.02):
			_begin_attack("talon")
		elif _ready_cd("feather"):
			_begin_attack("feather")

func _fab_choose(dist: float) -> void:
	var add_cap: int = 3 if phase <= 2 else 4
	if phase >= 3 and _ready_cd("resin_nova"):
		_begin_attack("resin_nova")
	elif phase >= 2 and _ready_cd("gantry_waves"):
		_begin_attack("gantry_waves")
	elif dist < 9.0 and _ready_cd("stomp"):
		_begin_attack("stomp")
	elif _ready_cd("print") and _count_live_adds() < (add_cap - 1):
		_begin_attack("print")
	elif _ready_cd("laser") and dist < fab_laser_range - 1.5:
		_begin_attack("laser")
	elif _ready_cd("mortar") and (dist > 6.0 or phase >= 2):
		_begin_attack("mortar")

# --------------------------------------------------------------------------------------------
# Attack lifecycle
# --------------------------------------------------------------------------------------------

func _begin_attack(name_: String) -> void:
	super._begin_attack(name_)
	if not is_canopy():
		return
	var def: Dictionary = ATTACKS[name_]
	var tele_t: float = float(def["tele_t"])
	var col: Color = Color(0.4, 1.0, 0.4)
	match name_:
		"pounce":
			_set_cloak(false)
			col = Color(0.3, 1.0, 0.7)
			_charge_travel = 0.0
		"charge":
			col = Color(0.7, 1.0, 0.4)
			_charge_travel = 0.0
			_trail_accum = 0.0
			_emit_indicator(1, global_position, rotation.y, 22.0, 2.0, tele_t, Color(0.5, 1.0, 0.3))
		"talon":
			_locked_pos = _predict_target(0.35)
			_emit_indicator(0, _locked_pos, 0.0, 2.2, 0.0, tele_t + 0.35, Color(0.5, 1.0, 0.5))
		"call":
			col = Color(0.4, 1.0, 0.3)
		"gore":
			_gore_dirs.clear()
			for a: float in [-stag_gore_angle_deg, 0.0, stag_gore_angle_deg]:
				var d: Vector3 = _locked_dir.rotated(Vector3.UP, deg_to_rad(a))
				_gore_dirs.append(d)
				_emit_indicator(1, global_position, atan2(-d.x, -d.z), stag_gore_length, 2.2, tele_t, Color(0.4, 1.0, 0.3))
		"maul":
			col = Color(0.9, 0.9, 0.3)
			_emit_indicator(0, global_position + _fwd() * 1.8, 0.0, 3.2, 0.0, tele_t, Color(1.0, 0.9, 0.3))
		"bodyslam":
			_locked_pos = _predict_target(0.5)
			_leap_from = global_position
			_emit_indicator(0, _locked_pos, 0.0, bear_slam_radius, 0.0, tele_t + 0.35, Color(1.0, 0.5, 0.2))
		"print":
			_printing = true
			_jam_damage = 0.0
			col = Color(0.4, 1.0, 0.55)
			_emit_popup(global_position + Vector3(0.0, BODY_HEIGHT[kind] + 0.9, 0.0), "PRINTING… SHOOT THE SPOOLS!", Color(0.5, 1.0, 0.6))
		"laser":
			col = Color(0.3, 1.0, 0.5)
		"mortar":
			col = Color(0.5, 1.0, 0.3)
		"stomp":
			col = Color(0.5, 1.0, 0.3)
			_emit_indicator(0, global_position, 0.0, fab_stomp_radius, 0.0, tele_t, Color(0.5, 1.0, 0.3))
		"gantry_waves":
			col = Color(0.24, 1.0, 0.44)
			_boss_lane_dirs.clear()
			var lanes: int = 5
			var base_a: float = atan2(-_locked_dir.x, -_locked_dir.z)
			for li: int in range(lanes):
				var a: float = base_a + TAU * float(li) / float(lanes)
				var d: Vector3 = Vector3(-sin(a), 0.0, -cos(a))
				_boss_lane_dirs.append(d)
				_emit_indicator(1, global_position, a, 18.5, 2.5, tele_t, Color(0.28, 1.0, 0.42))
		"resin_nova":
			col = Color(0.68, 1.0, 0.24)
			_boss_rain_pts.clear()
			for p: Node3D in _players():
				_boss_rain_pts.append(_predict_target_of(p, 0.7))
			var extra_g: int = maxi(3, 5 - _boss_rain_pts.size())
			for gi: int in range(extra_g):
				var ang: float = TAU * float(gi) / float(extra_g) + randf_range(-0.3, 0.3)
				var pt: Vector3 = global_position + Vector3(cos(ang), 0.0, sin(ang)) * randf_range(7.0, 14.5)
				pt.y = global_position.y
				_boss_rain_pts.append(pt)
			for gpt: Vector3 in _boss_rain_pts:
				_emit_indicator(0, gpt, 0.0, 3.3, 0.0, tele_t, Color(0.36, 1.0, 0.32))
	if multiplayer.has_multiplayer_peer():
		_tele_light_rpc.rpc(true, col)
	else:
		_tele_light_rpc(true, col)

func _tick_telegraph(delta: float) -> void:
	if not is_canopy():
		super._tick_telegraph(delta)
		return
	var tele_t: float = float(ATTACKS[_attack]["tele_t"])
	if _target != null and _state_t < tele_t * 0.6:
		match _attack:
			"pounce", "charge", "claw", "maul":
				_locked_dir = _dir_to(_target.global_position)
				_face(_locked_dir, delta, 10.0)
			"feather":
				_face(_dir_to(_target.global_position), delta, 8.0)
	if kind == Kind.HAWK and _crash_t <= 0.0:
		_hawk_hold(delta, global_position.y)
	super._tick_telegraph(delta)

func _tick_attack(delta: float) -> void:
	if not is_canopy():
		super._tick_attack(delta)
		return
	var def: Dictionary = ATTACKS[_attack]
	var dur: float = float(def["dur"])
	var impact: float = float(def["impact"])
	match _attack:
		"pounce":
			if _state_t < 0.45:
				velocity.x = _locked_dir.x * lynx_pounce_speed
				velocity.z = _locked_dir.z * lynx_pounce_speed
				_melee_sphere(BODY_RADIUS[kind] + 1.3, lynx_pounce_damage, lynx_slow_seconds)
			else:
				_halt(delta)
		"charge":
			_tick_charge(delta)
		"talon":
			_tick_talon(delta)
		"bodyslam":
			_tick_leap(delta, impact)
		"laser":
			_tick_laser(delta)
		"print":
			_halt(delta)
		_:
			_halt(delta)
			if kind == Kind.HAWK:
				_hawk_hold(delta, global_position.y)
	if not _impact_done and _state_t >= impact and not (_attack in ["pounce", "charge", "talon", "laser"]):
		_impact_done = true
		_do_impact()
	if _attack == "gore" and _impact_done:
		_tick_gore(delta)
	if _state_t >= dur:
		_end_attack()

func _end_attack() -> void:
	var finished: String = _attack
	if finished == "print":
		_printing = false
	if finished == "laser":
		_beam_on(false)
	super._end_attack()
	if not is_canopy():
		return
	if finished == "claw" and _claw_chain > 0 and ai != AI.DEAD and _target != null:
		_claw_chain -= 1
		_cd["claw"] = 0.0
		_begin_attack("claw")
	elif finished == "pounce":
		_set_cloak(false)
		_stalk_t = -1.0
	elif kind == Kind.FABRICATOR and phase > 1:
		var mult: float = 1.0 - 0.16 * float(phase - 1)
		for k: Variant in _cd.keys():
			_cd[k] = float(_cd[k]) * mult

func _cancel_attack() -> void:
	if _attack == "print":
		_printing = false
	if _attack == "laser":
		_beam_on(false)
	super._cancel_attack()

func _melee_sphere(radius: float, dmg: float, snare_s: float = 0.0) -> void:
	for p: Node3D in _players():
		var pid: int = p.get_multiplayer_authority()
		if _hit_peers.has(pid):
			continue
		var rel: Vector3 = p.global_position - global_position
		if Vector2(rel.x, rel.z).length() <= radius and absf(rel.y) < 2.2:
			_hit_peers[pid] = true
			var res: String = _hurt(p, dmg, false)
			if res == "hit" and snare_s > 0.0:
				_snare_player(p, snare_s)
			elif res == "parried" and kind == Kind.LYNX:
				# Perfect parry on the pounce slams the lynx onto its back
				stagger_timer = 1.5
				_emit_popup(global_position + Vector3(0.0, 1.5, 0.0), "PARRIED!", Color(0.6, 1.0, 0.8))

func _melee_cone(reach: float, min_dot: float, dmg: float) -> Array[String]:
	var results: Array[String] = []
	var f: Vector3 = _fwd()
	for p: Node3D in _players():
		var rel: Vector3 = _flat(p.global_position - global_position)
		if rel.length() <= reach and (rel.length() < 0.8 or rel.normalized().dot(f) > min_dot):
			results.append(_hurt(p, dmg, false))
	return results

func _tick_charge(delta: float) -> void:
	var step: float = boar_charge_speed * delta
	if _charge_travel < 22.0:
		velocity.x = _locked_dir.x * boar_charge_speed
		velocity.z = _locked_dir.z * boar_charge_speed
		_charge_travel += step
		_trail_accum += step
		if _trail_accum >= boar_trail_spacing:
			_trail_accum = 0.0
			_snare(global_position, snare_radius * 0.8, 0.1)
		_melee_sphere(BODY_RADIUS[kind] + 1.0, boar_charge_damage, 0.8)
		if _state_t > 0.2 and (is_on_wall() or Vector2(get_real_velocity().x, get_real_velocity().z).length() < boar_charge_speed * 0.3):
			_concuss()
	else:
		_halt(delta)

func _concuss() -> void:
	_concuss_t = boar_concuss_seconds
	stagger_timer = boar_concuss_seconds
	_emit_popup(global_position + Vector3(0.0, 2.0, 0.0), "CONCUSSED — RIBS EXPOSED", Color(1.0, 0.9, 0.3))
	_emit_blast(global_position + _fwd() * 1.2, 2.5, Color(0.8, 1.0, 0.4))

func _tick_talon(delta: float) -> void:
	if _state_t < 0.8:
		var aim: Vector3 = _locked_pos + Vector3(0.0, 0.6, 0.0) - global_position
		if aim.length() > 1.6 and not is_on_floor():
			var d: Vector3 = aim.normalized()
			velocity = d * hawk_dive_speed
			velocity.y += 0.0
			_face(Vector3(d.x, 0.0, d.z), delta, 12.0)
		else:
			_halt(delta)
		for p: Node3D in _players():
			var pid: int = p.get_multiplayer_authority()
			if _hit_peers.has(pid):
				continue
			if p.global_position.distance_to(global_position + Vector3(0.0, -0.5, 0.0)) <= BODY_RADIUS[kind] + 1.6:
				_hit_peers[pid] = true
				var mult: float = 1.5 if p.global_position.y - _locked_pos.y > 0.9 else 1.0
				_hurt(p, hawk_dive_damage * mult, false)
	else:
		_halt(delta)
		_hawk_hold(delta, _target.global_position.y + hawk_altitude if _target != null else global_position.y + 6.0)

func _tick_leap(delta: float, impact: float) -> void:
	if _state_t < 0.05 and is_on_floor():
		var to_lock: Vector3 = _flat(_locked_pos - global_position)
		var t: float = maxf(0.2, impact + 0.25)
		velocity.x = to_lock.x / t
		velocity.z = to_lock.z / t
		velocity.y = 7.0
	_face(_dir_to(_locked_pos), delta, 12.0)

func _tick_laser(delta: float) -> void:
	_halt(delta)
	if _state_t < 0.2:
		_beam_on(true)
	var sweep_t: float = clampf((_state_t - 0.2) / 1.2, 0.0, 1.0)
	var base_yaw: float = atan2(-_locked_dir.x, -_locked_dir.z)
	var arc: float = deg_to_rad(100.0 if phase == 1 else (130.0 if phase == 2 else 155.0))
	rotation.y = base_yaw + lerpf(arc * 0.5, -arc * 0.5, sweep_t)
	if _state_t < 0.2 or _state_t > 1.45:
		return
	for k: Variant in _beam_hit_cd.keys():
		_beam_hit_cd[k] = maxf(0.0, float(_beam_hit_cd[k]) - delta)
	var f: Vector3 = _fwd()
	var right: Vector3 = f.cross(Vector3.UP)
	for p: Node3D in _players():
		var pid: int = p.get_multiplayer_authority()
		if float(_beam_hit_cd.get(pid, 0.0)) > 0.0:
			continue
		var rel: Vector3 = _flat(p.global_position - global_position)
		var along: float = rel.dot(f)
		if along > 2.2 and along <= fab_laser_range + 2.6 and absf(rel.dot(right)) <= 0.9 + along * 0.05 and p.global_position.y - global_position.y < 1.3:
			_beam_hit_cd[pid] = 0.4
			_hurt(p, fab_laser_damage, true)

func _tick_gore(delta: float) -> void:
	_gore_front += stag_gore_speed * delta
	for p: Node3D in _players():
		var pid: int = p.get_multiplayer_authority()
		if _hit_peers.has(pid):
			continue
		var rel: Vector3 = _flat(p.global_position - global_position)
		for d: Vector3 in _gore_dirs:
			var along: float = rel.dot(d)
			var lat: float = absf(rel.dot(d.cross(Vector3.UP)))
			if along > 0.3 and along <= minf(_gore_front, stag_gore_length) and lat <= 1.1 and _grounded(p):
				_hit_peers[pid] = true
				_hurt(p, stag_gore_damage, true)
				break

func _do_impact() -> void:
	if not is_canopy():
		super._do_impact()
		return
	match _attack:
		"feather":
			var base: Vector3 = _aim_at_target()
			var spread: float = deg_to_rad(bullet_fan_spread_deg)
			for i: int in range(5):
				var off: float = (float(i) - 2.0) * spread
				_fire_orb(_muzzle(), base.rotated(Vector3.UP, off), hawk_feather_speed, hawk_feather_damage, Color(0.6, 1.0, 0.7))
			# second, slower, offset diagonal volley (bullet-hell weave)
			for j: int in range(4):
				var off2: float = (float(j) - 1.5) * spread
				_fire_orb(_muzzle(), base.rotated(Vector3.UP, off2).rotated(base.cross(Vector3.UP).normalized(), deg_to_rad(8.0)), hawk_feather_speed * 0.7, hawk_feather_damage, Color(0.5, 0.9, 0.9))
		"call":
			buff_t = overclock_seconds
			_emit_blast(global_position, 10.0, Color(0.4, 1.0, 0.3))
			_emit_popup(global_position + Vector3(0.0, 3.0, 0.0), "CANOPY OVERCLOCK!", Color(0.5, 1.0, 0.4))
			for c: Node in get_parent().get_children():
				var e: CanopyEnemy = c as CanopyEnemy
				if e != null and e.ai != AI.DEAD and e.kind != Kind.FABRICATOR and e.global_position.distance_to(global_position) < 22.0:
					e.buff_t = overclock_seconds
		"gore":
			_gore_front = 0.0
			for d: Vector3 in _gore_dirs:
				for dist_i: int in [5, 10, 14]:
					var pos: Vector3 = global_position + d * float(dist_i)
					_snare(pos, snare_radius * 0.9, float(dist_i) / stag_gore_speed)
		"claw":
			var res: Array[String] = _melee_cone(bear_claw_reach, 0.1, bear_claw_damage)
			if res.is_empty():
				pass
		"maul":
			var f: Vector3 = _fwd()
			var center: Vector3 = global_position + f * 1.8
			_emit_blast(center, 3.2, Color(0.9, 0.9, 0.3))
			for p: Node3D in _players():
				if _flat(p.global_position - center).length() <= 3.2 and _grounded(p):
					var r: String = _hurt(p, bear_maul_damage, false)
					if r == "blocked":
						var sm: float = float(p.get("shield_meter"))
						p.set("shield_meter", maxf(0.0, sm - bear_maul_shield_drain))
			for a: float in [0.0, 120.0, 240.0]:
				_snare(center + f.rotated(Vector3.UP, deg_to_rad(a)) * 2.4, snare_radius * 0.7, 0.2)
		"bodyslam":
			_emit_blast(global_position, bear_slam_radius, Color(1.0, 0.6, 0.25))
			for p: Node3D in _players():
				if _flat(p.global_position - global_position).length() <= bear_slam_radius and _grounded(p):
					_hurt(p, bear_slam_damage, true)
			_snare(global_position, bear_slam_radius * 0.8, 0.1)
		"print":
			if _printing:
				_printing = false
				var squad: Array[int] = []
				if phase == 1:
					squad.assign([Kind.LYNX, Kind.HAWK])
				elif phase == 2:
					squad.assign([Kind.LYNX, Kind.HAWK, Kind.BOAR])
				else:
					squad.assign([Kind.LYNX, Kind.STAG, Kind.HAWK])
				_summon_tactical_wave(squad, 3 if phase <= 2 else 4)
		"mortar":
			for p: Node3D in _players():
				_snare(_predict_target_of(p, 0.9), 3.2, 0.9, fab_mortar_damage)
			var extra: int = 1 if phase == 1 else (3 if phase == 2 else 4)
			for i: int in range(extra):
				var ang: float = randf() * TAU
				var tgt: Vector3 = (_target.global_position if _target != null else global_position)
				_snare(tgt + Vector3(cos(ang), 0.0, sin(ang)) * randf_range(3.5, 8.5), 3.0, 0.9, fab_mortar_damage)
		"stomp":
			_emit_blast(global_position, fab_stomp_radius, Color(0.5, 1.0, 0.3))
			for p: Node3D in _players():
				if _flat(p.global_position - global_position).length() <= fab_stomp_radius and _grounded(p):
					_hurt(p, fab_stomp_damage, true)
		"gantry_waves":
			_strike_boss_lanes(_boss_lane_dirs, 18.5, 2.5, 38.0, Color(0.28, 1.0, 0.44), false)
			var base_f: Vector3 = _aim_at_target()
			for oi: int in range(6):
				var off: float = (float(oi) - 2.5) * deg_to_rad(13.0)
				_fire_orb(_muzzle(), base_f.rotated(Vector3.UP, off), 18.0, 16.0, Color(0.32, 1.0, 0.48))
		"resin_nova":
			for gpt: Vector3 in _boss_rain_pts:
				_emit_blast(gpt, 3.3, Color(0.30, 1.0, 0.38))
				if get_parent() != null:
					VfxManager.spawn_green_ooze_splatter(get_parent(), gpt + Vector3(0.0, 0.5, 0.0), Vector3.UP, global_position.y, 4, 1.15)
				for p: Node3D in _players():
					if _flat(p.global_position - gpt).length() <= 3.3 and _grounded(p):
						_hurt(p, 42.0, true)
				_snare(gpt, 3.0, 0.1, fab_mortar_damage)
			# Double-ring alternating low (jump) + high (slide) emerald bullet-hell pulse
			var low_o: Vector3 = global_position + Vector3(0.0, 0.55, 0.0)
			var high_o: Vector3 = global_position + Vector3(0.0, 1.65, 0.0)
			for ri: int in range(10):
				var a1: float = TAU * float(ri) / 10.0
				_fire_orb(low_o, Vector3.FORWARD.rotated(Vector3.UP, a1), 12.5, 16.0, Color(0.26, 1.0, 0.44))
				_fire_orb(high_o, Vector3.FORWARD.rotated(Vector3.UP, a1 + PI / 10.0), 10.5, 16.0, Color(0.76, 1.0, 0.26))

func _predict_target_of(p: Node3D, lead: float) -> Vector3:
	var v: Vector3 = Vector3.ZERO
	if p is CharacterBody3D:
		v = (p as CharacterBody3D).velocity
	var out: Vector3 = p.global_position + Vector3(v.x, 0.0, v.z) * lead
	out.y = p.global_position.y
	return out
