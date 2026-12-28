class_name EnemyGaitRig
extends RefCounted
## Biome-distinct procedural locomotion & animation feel rig for all 16 Outpost Surge enemies:
## - Mountain 1 (Candle Men): Goofy asymmetric 2-beat hopping/skipping run with wax squash-and-stretch,
##   jaunty waddle roll, high skip knees, flailing arms, and bobblehead tilt.
## - Mountain 2 (Nature Creatures): Glitchy scary-movie possessed puppet / marionette motion with
##   non-fluid stepped stop-motion animation playback (7.5-11.5 FPS + eerie micro-freezes), instant
##   crooked head snaps, overhead wire yanks, stepped visual lag-snaps, and periodic tremor spasms.
## - Mountain 3 (Stone Enemies): Heavy granite weight-dragging stride that stays quick while visibly
##   hauling massive mass — deep hunched drag-heave-STOMP cadence, lagging limbs, impact squash/shudder,
##   and subtle ground stone-dust footfalls.

enum Style { CANDLE_SKIP, NATURE_PUPPET, STONE_HEAVY }

const KIND_ARCHER: int = 0
const KIND_SAPPER: int = 1
const KIND_MEDIC: int = 2
const KIND_BRUTE: int = 3
const KIND_WEAVER: int = 4
const KIND_STAG: int = 5
const KIND_BEAR: int = 6
const KIND_BOAR: int = 7
const KIND_LYNX: int = 8
const KIND_HAWK: int = 9
const KIND_FABRICATOR: int = 10
const KIND_SENTRY: int = 11
const KIND_MYSTIC: int = 12
const KIND_SLAYER: int = 13
const KIND_GOLIATH: int = 14
const KIND_ARCHDEMON: int = 15

var kind: int = 0
var style: int = Style.CANDLE_SKIP
var _body_radius: float = 0.5
var _move_speed: float = 5.0

var _visual: Node3D = null
var _skeleton: Skeleton3D = null
var _anim: AnimationPlayer = null

var _base_vis_pos: Vector3 = Vector3.ZERO
var _base_vis_scale: Vector3 = Vector3.ONE
var _prev_world_pos: Vector3 = Vector3.ZERO
var _has_prev_world: bool = false
var _smoothed_hspd: float = 0.0

var _clip_name: String = "idle"
var _clip_speed: float = 1.0
var _cloaked: bool = false
var _is_dead: bool = false

# Shared gait phase & RNG (deterministic per-instance jitter so squads never sync identically!)
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _gait_phase: float = 0.0
var _idle_t: float = 0.0
var _move_blend: float = 0.0

# Stone stomp edge detector + dust cooldown
var _prev_step_half: float = 0.0
var _stomp_imp: float = 0.0
var _stomp_side: float = 1.0
var _dust_cd: float = 0.0

# Nature puppet stop-motion & marionette state
var _puppet_step_cd: float = 0.0
var _puppet_clip_pos: float = 0.0
var _puppet_step_count: int = 0
var _puppet_head_cd: float = 0.0
var _puppet_head_roll: float = 0.0
var _puppet_head_yaw: float = 0.0
var _puppet_head_pitch: float = 0.0
var _puppet_body_roll: float = 0.0
var _puppet_body_pitch: float = 0.0
var _puppet_yank_y: float = 0.0
var _puppet_limb_l: float = 0.0
var _puppet_limb_r: float = 0.0
var _puppet_spasm_cd: float = 1.4
var _puppet_spasm_left: float = 0.0
var _puppet_anchor_world: Vector3 = Vector3.ZERO
var _puppet_has_anchor: bool = false

# Cached bone indices (resolved flexibly across Mixamo, Quadruped, Avian, Arachnid, Fabricator, Sentry)
var _b_hips: int = -1
var _b_spine1: int = -1
var _b_spine2: int = -1
var _b_neck: int = -1
var _b_head: int = -1
var _b_arm_l: int = -1
var _b_arm_r: int = -1
var _b_forearm_l: int = -1
var _b_forearm_r: int = -1
var _b_upleg_l: int = -1
var _b_upleg_r: int = -1
var _b_leg_l: int = -1
var _b_leg_r: int = -1
var _b_wing_l: int = -1
var _b_wing_r: int = -1

# Drift-free per-bone overlay memory
var _last_base_rot: Dictionary = {}
var _last_applied_rot: Dictionary = {}
var _last_base_pos: Dictionary = {}
var _last_applied_pos: Dictionary = {}

# Public telemetry (used by tests & debugging)
var last_hop_y: float = 0.0
var last_stomp_imp: float = 0.0
var last_puppet_step_ticks: int = 0
var last_puppet_head_snap_deg: float = 0.0

func setup(p_kind: int, body_radius: float, move_speed: float, visual: Node3D, skeleton: Skeleton3D, anim: AnimationPlayer, seed_val: int = 0) -> void:
	kind = p_kind
	_body_radius = maxf(0.35, body_radius)
	_move_speed = maxf(2.5, move_speed)
	_visual = visual
	_skeleton = skeleton
	_anim = anim
	_rng.seed = seed_val if seed_val != 0 else (int(Time.get_ticks_usec()) ^ (p_kind * 2654435761))
	_gait_phase = _rng.randf()
	_idle_t = _rng.randf_range(0.0, TAU)
	_puppet_spasm_cd = _rng.randf_range(0.9, 2.2)

	if kind <= KIND_WEAVER:
		style = Style.CANDLE_SKIP
	elif kind <= KIND_FABRICATOR:
		style = Style.NATURE_PUPPET
	else:
		style = Style.STONE_HEAVY

	if _visual != null:
		_base_vis_pos = _visual.position
		_base_vis_scale = _visual.scale

	_resolve_bones()

func _find_first(names: Array[String]) -> int:
	if _skeleton == null:
		return -1
	for nm: String in names:
		var idx: int = _skeleton.find_bone(nm)
		if idx >= 0:
			return idx
	return -1

func _resolve_bones() -> void:
	_b_hips = _find_first(["mixamorig_Hips", "hips", "thorax", "chassis", "piston_lower", "body"])
	_b_spine1 = _find_first(["mixamorig_Spine", "spine2", "spine_02", "abdomen", "gantry", "torso"])
	_b_spine2 = _find_first(["mixamorig_Spine2", "mixamorig_Spine1", "chest", "torso"])
	_b_neck = _find_first(["mixamorig_Neck", "neck1", "neck_01", "neck2"])
	_b_head = _find_first(["mixamorig_Head", "head", "toolhead"])
	_b_arm_l = _find_first(["mixamorig_LeftArm", "frontUpr.L", "clavicle.L", "leg_FL_upper"])
	_b_arm_r = _find_first(["mixamorig_RightArm", "frontUpr.R", "clavicle.R", "leg_FR_upper"])
	_b_forearm_l = _find_first(["mixamorig_LeftForeArm", "frontLwr.L", "leg_FL_lower"])
	_b_forearm_r = _find_first(["mixamorig_RightForeArm", "frontLwr.R", "leg_FR_lower"])
	_b_upleg_l = _find_first(["mixamorig_LeftUpLeg", "rearUpr.L", "leg_BL_upper"])
	_b_upleg_r = _find_first(["mixamorig_RightUpLeg", "rearUpr.R", "leg_BR_upper"])
	_b_leg_l = _find_first(["mixamorig_LeftLeg", "rearLwr.L", "leg_BL_lower"])
	_b_leg_r = _find_first(["mixamorig_RightLeg", "rearLwr.R", "leg_BR_lower"])
	_b_wing_l = _find_first(["wing_L_inner", "wing_L"])
	_b_wing_r = _find_first(["wing_R_inner", "wing_R"])

func set_cloaked(on: bool) -> void:
	_cloaked = on

func on_clip_changed(clip: String, speed: float) -> void:
	_clip_name = clip
	_clip_speed = maxf(0.25, speed)
	_is_dead = (clip == "death")
	if _anim == null:
		return
	if _is_dead:
		_anim.speed_scale = 1.0
		_restore_visual_clean()
		return
	if style == Style.NATURE_PUPPET:
		_puppet_clip_pos = 0.0
		if _is_puppet_stepped_clip(clip):
			_anim.speed_scale = 0.0
			_anim.seek(0.0, true)
			_puppet_step_cd = 0.0
		else:
			_anim.speed_scale = 1.0
	elif style == Style.CANDLE_SKIP:
		if clip == "walk" or clip == "run":
			var boost: float = 1.30 if kind == KIND_SAPPER else (1.18 if kind <= KIND_MEDIC else 1.12)
			_anim.speed_scale = boost
		else:
			_anim.speed_scale = 1.0
	elif style == Style.STONE_HEAVY:
		if clip == "walk" or clip == "run":
			var weight_spd: float = 0.94 if kind == KIND_SLAYER else (0.88 if kind <= KIND_MYSTIC else 0.84)
			_anim.speed_scale = weight_spd
		else:
			_anim.speed_scale = 1.0

func _is_puppet_stepped_clip(clip: String) -> bool:
	if clip == "death":
		return false
	if clip.begins_with("attack_"):
		return false
	return true

func _restore_visual_clean() -> void:
	if _visual != null and is_instance_valid(_visual):
		_visual.position = _base_vis_pos
		_visual.rotation = Vector3.ZERO
		_visual.scale = _base_vis_scale
	last_hop_y = 0.0
	last_stomp_imp = 0.0

func _apply_bone_rot(idx: int, delta_q: Quaternion) -> void:
	if idx < 0 or _skeleton == null:
		return
	var cur: Quaternion = _skeleton.get_bone_pose_rotation(idx)
	var base: Quaternion = cur
	if _last_applied_rot.has(idx):
		var prev_app: Quaternion = _last_applied_rot[idx] as Quaternion
		if cur.is_equal_approx(prev_app):
			base = _last_base_rot[idx] as Quaternion
		else:
			_last_base_rot[idx] = cur
	else:
		_last_base_rot[idx] = cur
	var out: Quaternion = (base * delta_q).normalized()
	_skeleton.set_bone_pose_rotation(idx, out)
	_last_applied_rot[idx] = out

func _apply_bone_pos_offset(idx: int, offset: Vector3) -> void:
	if idx < 0 or _skeleton == null:
		return
	var cur: Vector3 = _skeleton.get_bone_pose_position(idx)
	var base: Vector3 = cur
	if _last_applied_pos.has(idx):
		var prev_app: Vector3 = _last_applied_pos[idx] as Vector3
		if cur.is_equal_approx(prev_app):
			base = _last_base_pos[idx] as Vector3
		else:
			_last_base_pos[idx] = cur
	else:
		_last_base_pos[idx] = cur
	var out: Vector3 = base + offset
	_skeleton.set_bone_pose_position(idx, out)
	_last_applied_pos[idx] = out

func update(delta: float, body: CharacterBody3D, floor_y: float, is_dead_state: bool, is_attacking_ai: bool) -> void:
	if _visual == null or not is_instance_valid(_visual) or body == null:
		return
	var dt: float = clampf(delta, 0.001, 0.08)
	_idle_t += dt
	if _dust_cd > 0.0:
		_dust_cd = maxf(0.0, _dust_cd - dt)

	if _is_dead or is_dead_state:
		if _anim != null and _anim.speed_scale < 0.5:
			_anim.speed_scale = 1.0
		_visual.position = _visual.position.lerp(_base_vis_pos, clampf(dt * 12.0, 0.0, 1.0))
		_visual.rotation = _visual.rotation.lerp(Vector3.ZERO, clampf(dt * 12.0, 0.0, 1.0))
		_visual.scale = _visual.scale.lerp(_base_vis_scale, clampf(dt * 12.0, 0.0, 1.0))
		last_hop_y = 0.0
		last_stomp_imp = 0.0
		return

	# Estimate horizontal speed cleanly on BOTH server/solo AND replicated co-op clients
	var vel_h: float = Vector2(body.velocity.x, body.velocity.z).length()
	var pos_h: float = 0.0
	if _has_prev_world:
		var dpos: Vector3 = body.global_position - _prev_world_pos
		pos_h = Vector2(dpos.x, dpos.z).length() / dt
	_prev_world_pos = body.global_position
	_has_prev_world = true
	var raw_hspd: float = maxf(vel_h, pos_h if pos_h < 28.0 else 0.0)
	_smoothed_hspd = lerpf(_smoothed_hspd, raw_hspd, 1.0 - exp(-14.0 * dt))

	var is_loco_clip: bool = (_clip_name == "walk" or _clip_name == "run" or _clip_name == "fly")
	var is_attacking: bool = _clip_name.begins_with("attack_") or is_attacking_ai
	var target_move: float = clampf((_smoothed_hspd - 0.35) / (_move_speed * 0.55), 0.0, 1.0) if (is_loco_clip or _smoothed_hspd > 0.75) else 0.0
	if is_attacking:
		target_move *= 0.20
	_move_blend = lerpf(_move_blend, target_move, 1.0 - exp(-11.0 * dt))

	match style:
		Style.CANDLE_SKIP:
			_update_candle_skip(dt, is_attacking)
		Style.STONE_HEAVY:
			_update_stone_heavy(dt, body, floor_y, is_attacking)
		Style.NATURE_PUPPET:
			_update_nature_puppet(dt, body, is_attacking)

# --------------------------------------------------------------------------------------------
# 1. MOUNTAIN 1 — CANDLE MEN: GOOFY HOPPING / SKIPPING RUN
# --------------------------------------------------------------------------------------------
func _update_candle_skip(dt: float, is_attacking: bool) -> void:
	# Per-kind comedic skip parameters
	var hop_h: float = 0.31
	var freq: float = 2.40
	var roll_deg: float = 14.5
	var arm_flail: float = 0.58
	var knee_kick: float = 0.72
	var squash_amp: float = 0.095
	match kind:
		KIND_SAPPER:
			hop_h = 0.42
			freq = 3.10
			roll_deg = 18.0
			arm_flail = 0.95
			knee_kick = 0.88
			squash_amp = 0.125
		KIND_MEDIC:
			hop_h = 0.27
			freq = 2.30
			roll_deg = 13.0
			arm_flail = 0.44
			knee_kick = 0.62
			squash_amp = 0.085
		KIND_BRUTE:
			hop_h = 0.19
			freq = 1.85
			roll_deg = 11.5
			arm_flail = 0.38
			knee_kick = 0.48
			squash_amp = 0.080
		KIND_WEAVER:
			hop_h = 0.24
			freq = 2.15
			roll_deg = 10.0
			arm_flail = 0.40
			knee_kick = 0.48
			squash_amp = 0.075

	var spd_ratio: float = clampf(_smoothed_hspd / _move_speed, 0.55, 1.45)
	_gait_phase = fposmod(_gait_phase + dt * freq * spd_ratio * maxf(0.25, _move_blend), 1.0)

	# Asymmetric 2-beat skip: [0..0.5) = Left foot skip-hop, [0.5..1.0) = Right foot skip-hop
	var side_sign: float = 1.0 if _gait_phase < 0.5 else -1.0
	var s: float = fposmod(_gait_phase * 2.0, 1.0)

	var hop_arc: float = 0.0
	var squash: float = 0.0 # <0 = crouch squash, >0 = joyful airborne stretch
	if s < 0.22:
		# Quick skip push-off crouch dip
		var t_dip: float = sin((s / 0.22) * PI)
		hop_arc = 0.0
		squash = -t_dip
	elif s < 0.82:
		# Jaunty asymmetric skip-hop with floaty apex hang-time
		var t_air: float = (s - 0.22) / 0.60
		hop_arc = pow(sin(t_air * PI), 0.76)
		squash = hop_arc * 0.92
	else:
		# Bouncy landing wax-squash
		var t_land: float = sin(((s - 0.82) / 0.18) * PI)
		hop_arc = 0.0
		squash = -t_land * 0.85

	var w: float = _move_blend
	var idle_wobble: float = (1.0 - w) * (0.0 if is_attacking else 1.0)
	var hop_y: float = hop_arc * hop_h * w
	last_hop_y = hop_y

	# Wax squash-and-stretch (volume-preserving, feet stay cleanly on/above floor!)
	var sy: float = 1.0 + squash * squash_amp * w + sin(_idle_t * 3.4) * 0.02 * idle_wobble
	var sxz: float = 1.0 / sqrt(maxf(0.75, sy))
	_visual.scale = Vector3(_base_vis_scale.x * sxz, _base_vis_scale.y * sy, _base_vis_scale.z * sxz)
	_visual.position = Vector3(_base_vis_pos.x, _base_vis_pos.y + hop_y, _base_vis_pos.z)

	# Cheeky waddle roll + proud chest-out hop tilt (negative X leans forward in Godot -Z)
	var r_scale: float = clampf(0.55 / maxf(0.45, _body_radius), 0.22, 1.0)
	var skip_roll: float = (side_sign * deg_to_rad(roll_deg) * sin(s * PI) * w + sin(_idle_t * 2.6) * deg_to_rad(3.2) * idle_wobble) * r_scale
	var skip_pitch: float = ((lerpf(-0.14, 0.10, hop_arc) * w) + sin(_idle_t * 3.2) * 0.025 * idle_wobble) * r_scale
	var skip_yaw: float = -side_sign * deg_to_rad(8.5) * sin(s * PI) * w
	_visual.rotation = Vector3(skip_pitch, skip_yaw, skip_roll)

	# Skeleton bone overlays for goofy skip silhouette
	if _skeleton != null and not is_attacking:
		var head_tilt: float = -side_sign * deg_to_rad(18.0) * sin(s * PI) * w + sin(_idle_t * 2.8) * deg_to_rad(7.0) * idle_wobble
		var head_nod: float = (0.18 * hop_arc - 0.10) * w
		_apply_bone_rot(_b_head, Quaternion.from_euler(Vector3(head_nod, 0.0, head_tilt)))
		_apply_bone_rot(_b_neck, Quaternion.from_euler(Vector3(head_nod * 0.45, 0.0, head_tilt * 0.5)))

		if kind != KIND_WEAVER:
			# High-knee alternating skip kick + bouncy flailing arms!
			var l_kick: float = (1.0 if side_sign > 0.0 else -0.35) * hop_arc * knee_kick * w
			var r_kick: float = (1.0 if side_sign < 0.0 else -0.35) * hop_arc * knee_kick * w
			_apply_bone_rot(_b_upleg_l, Quaternion.from_euler(Vector3(-l_kick, 0.0, 0.08 * w)))
			_apply_bone_rot(_b_upleg_r, Quaternion.from_euler(Vector3(-r_kick, 0.0, -0.08 * w)))
			_apply_bone_rot(_b_leg_l, Quaternion.from_euler(Vector3(maxf(0.0, l_kick) * 1.15, 0.0, 0.0)))
			_apply_bone_rot(_b_leg_r, Quaternion.from_euler(Vector3(maxf(0.0, r_kick) * 1.15, 0.0, 0.0)))

			# Flailing upbeat arms swinging opposite the kicking leg
			var arm_up_l: float = (0.28 + 0.65 * hop_arc * (1.0 if side_sign < 0.0 else 0.45)) * arm_flail * w
			var arm_up_r: float = (0.28 + 0.65 * hop_arc * (1.0 if side_sign > 0.0 else 0.45)) * arm_flail * w
			_apply_bone_rot(_b_arm_l, Quaternion.from_euler(Vector3(-arm_up_l * 0.7, 0.0, -arm_up_l)))
			_apply_bone_rot(_b_arm_r, Quaternion.from_euler(Vector3(-arm_up_r * 0.7, 0.0, arm_up_r)))
			_apply_bone_rot(_b_forearm_l, Quaternion.from_euler(Vector3(-0.35 * arm_flail * w, 0.0, -0.25 * hop_arc * w)))
			_apply_bone_rot(_b_forearm_r, Quaternion.from_euler(Vector3(-0.35 * arm_flail * w, 0.0, 0.25 * hop_arc * w)))
			_apply_bone_rot(_b_spine1, Quaternion.from_euler(Vector3(0.08 * hop_arc * w, side_sign * 0.14 * sin(s * PI) * w, side_sign * 0.12 * w)))
		else:
			# Candle-Weaver playful arachnid hop-skitter
			_apply_bone_rot(_b_spine1, Quaternion.from_euler(Vector3(0.16 * hop_arc * w, 0.0, side_sign * 0.15 * sin(s * PI) * w)))
			_apply_bone_rot(_b_arm_l, Quaternion.from_euler(Vector3(-0.32 * hop_arc * w, 0.0, -0.24 * hop_arc * w)))
			_apply_bone_rot(_b_arm_r, Quaternion.from_euler(Vector3(-0.32 * hop_arc * w, 0.0, 0.24 * hop_arc * w)))

# --------------------------------------------------------------------------------------------
# 2. MOUNTAIN 3 — STONE ENEMIES: HEAVY WEIGHT-DRAGGING YET QUICK
# --------------------------------------------------------------------------------------------
func _update_stone_heavy(dt: float, body: CharacterBody3D, floor_y: float, is_attacking: bool) -> void:
	var freq: float = 1.55
	var hunch_deg: float = 11.0
	var roll_deg: float = 11.0
	var drag_z: float = 0.09
	var stomp_squash: float = 0.085
	var dust_scale: float = 0.80
	match kind:
		KIND_SENTRY:
			freq = 1.65
			hunch_deg = 10.0
			roll_deg = 10.0
			drag_z = 0.08
			stomp_squash = 0.075
			dust_scale = 0.65
		KIND_MYSTIC:
			freq = 1.48
			hunch_deg = 12.5
			roll_deg = 11.0
			drag_z = 0.095
			stomp_squash = 0.080
			dust_scale = 0.75
		KIND_SLAYER:
			# Fast predatory stone haul — high cadence, heavy low drag & slam!
			freq = 2.15
			hunch_deg = 15.0
			roll_deg = 12.5
			drag_z = 0.115
			stomp_squash = 0.090
			dust_scale = 0.85
		KIND_GOLIATH:
			freq = 1.25
			hunch_deg = 14.5
			roll_deg = 14.0
			drag_z = 0.145
			stomp_squash = 0.105
			dust_scale = 1.20
		KIND_ARCHDEMON:
			freq = 1.05
			hunch_deg = 11.5
			roll_deg = 11.5
			drag_z = 0.18
			stomp_squash = 0.095
			dust_scale = 1.55

	var spd_ratio: float = clampf(_smoothed_hspd / _move_speed, 0.60, 1.35)
	_gait_phase = fposmod(_gait_phase + dt * freq * spd_ratio * _move_blend, 1.0)
	var side_sign: float = 1.0 if _gait_phase < 0.5 else -1.0
	var s: float = fposmod(_gait_phase * 2.0, 1.0)

	# Detect crushing stomp impact at s = 0.76 (after heavy 0..0.76 haul-and-drop!)
	var w: float = _move_blend
	if w > 0.35 and _prev_step_half < 0.76 and s >= 0.76:
		_stomp_imp = 1.0
		_stomp_side = side_sign
		if body.is_on_floor() and _dust_cd <= 0.0 and body.get_parent() != null and not is_attacking:
			_dust_cd = 0.28 if kind == KIND_SLAYER else 0.36
			var foot_off: Vector3 = body.global_transform.basis.x * (side_sign * _body_radius * 0.55)
			var foot_pos: Vector3 = Vector3(body.global_position.x + foot_off.x, floor_y + 0.08, body.global_position.z + foot_off.z)
			VfxManager.spawn_smoke_plume(
				body.get_parent(),
				foot_pos,
				Color(0.56, 0.54, 0.48),
				2,
				0.35 * dust_scale,
				0.95 * dust_scale,
				0.38,
				Color(0.82, 0.76, 0.58, 0.28)
			)
	_prev_step_half = s

	# Fast heavy granite impact decay
	_stomp_imp = maxf(0.0, _stomp_imp - dt * 5.8)
	var imp: float = _stomp_imp * _stomp_imp * w
	last_stomp_imp = imp

	# Drag-heave-lurch curve: lags back (+Z) during slow heavy haul, surges forward (-Z) into stomp!
	var heave_t: float = clampf(s / 0.76, 0.0, 1.0)
	var drag_lurch_z: float = lerpf(drag_z, -drag_z * 0.72, heave_t * heave_t) * w
	# Minimal heavy torso lift during heave (never floaty!), then hard compression on stomp
	var heave_lift_y: float = sin(heave_t * PI) * 0.045 * w
	var shudder_x: float = sin(_idle_t * 92.0) * 0.025 * imp

	# Heavy forward granite hunch + massive shoulder weight-transfer roll (scaled safely on giant bosses)
	var r_scale: float = clampf(0.65 / maxf(0.55, _body_radius), 0.20, 1.0)
	var heavy_pitch: float = (-deg_to_rad(hunch_deg) * w - 0.08 * imp) * r_scale
	var heavy_roll: float = (side_sign * deg_to_rad(roll_deg) * sin(heave_t * PI) * w + _stomp_side * 0.06 * imp) * r_scale
	var heavy_yaw: float = -side_sign * deg_to_rad(11.0) * (heave_t - 0.5) * w
	var foot_clear_y: float = (absf(sin(heavy_roll)) + absf(sin(heavy_pitch))) * _body_radius * 0.35
	_visual.position = Vector3(_base_vis_pos.x + shudder_x, _base_vis_pos.y + heave_lift_y + foot_clear_y, _base_vis_pos.z + drag_lurch_z)
	_visual.rotation = Vector3(heavy_pitch, heavy_yaw, heavy_roll)

	# Hard granite compression squash on stomp (keeps base anchored at floor!)
	var sy: float = 1.0 - stomp_squash * imp
	var sxz: float = 1.0 + stomp_squash * 0.55 * imp
	_visual.scale = Vector3(_base_vis_scale.x * sxz, _base_vis_scale.y * sy, _base_vis_scale.z * sxz)

	# Bone-level stone weight: hunched spine, lagging heavy arms, knee crunch on stomp
	if _skeleton != null and not is_attacking:
		var lag_phase: float = fposmod(_gait_phase - 0.14, 1.0)
		var lag_swing: float = sin(lag_phase * TAU) * w
		var torso_twist: float = side_sign * 0.22 * (heave_t - 0.45) * w
		_apply_bone_rot(_b_spine1, Quaternion.from_euler(Vector3(0.24 * w + 0.14 * imp, torso_twist, side_sign * 0.12 * w)))
		_apply_bone_rot(_b_spine2, Quaternion.from_euler(Vector3(0.18 * w + 0.10 * imp, torso_twist * 0.75, 0.0)))
		_apply_bone_rot(_b_head, Quaternion.from_euler(Vector3(-0.20 * w + 0.08 * imp, -torso_twist * 0.6, -side_sign * 0.08 * w)))

		if kind == KIND_SENTRY:
			# Hydraulic stone piston crunch + weighted stone wing sag
			_apply_bone_pos_offset(_b_hips, Vector3(0.0, -0.08 * imp, 0.0))
			_apply_bone_rot(_b_wing_l, Quaternion.from_euler(Vector3(0.12 * imp, 0.0, 0.18 * w + 0.14 * imp)))
			_apply_bone_rot(_b_wing_r, Quaternion.from_euler(Vector3(0.12 * imp, 0.0, -0.18 * w - 0.14 * imp)))
		else:
			# Dragging low-slung heavy arms lagging behind the stone torso heave
			_apply_bone_rot(_b_arm_l, Quaternion.from_euler(Vector3(0.32 * w + lag_swing * 0.36, 0.0, 0.16 * w)))
			_apply_bone_rot(_b_arm_r, Quaternion.from_euler(Vector3(0.32 * w - lag_swing * 0.36, 0.0, -0.16 * w)))
			_apply_bone_rot(_b_forearm_l, Quaternion.from_euler(Vector3(0.24 * w + 0.14 * imp, 0.0, 0.0)))
			_apply_bone_rot(_b_forearm_r, Quaternion.from_euler(Vector3(0.24 * w + 0.14 * imp, 0.0, 0.0)))
			# Hips sink into knee brace on stomp impact (keeps feet firmly planted!)
			_apply_bone_pos_offset(_b_hips, Vector3(0.0, -0.06 * imp, 0.0))
			_apply_bone_rot(_b_leg_l, Quaternion.from_euler(Vector3(0.18 * imp, 0.0, 0.0)))
			_apply_bone_rot(_b_leg_r, Quaternion.from_euler(Vector3(0.18 * imp, 0.0, 0.0)))

# --------------------------------------------------------------------------------------------
# 3. MOUNTAIN 2 — NATURE CREATURES: GLITCHY SCARY-MOVIE PUPPET / POSSESSED MARIONETTE
# --------------------------------------------------------------------------------------------
func _update_nature_puppet(dt: float, body: CharacterBody3D, is_attacking: bool) -> void:
	var stepped_anim: bool = _is_puppet_stepped_clip(_clip_name) and not is_attacking

	# 3a. Stepped Stop-Motion Animation Playback (7.5 - 11.5 FPS + eerie micro-freeze hangs!)
	if _anim != null and _anim.has_animation(_clip_name):
		if stepped_anim:
			_anim.speed_scale = 0.0
			var clip_res: Animation = _anim.get_animation(_clip_name)
			var clip_len: float = maxf(0.1, clip_res.length) if clip_res != null else 1.0
			var advance_rate: float = _clip_speed * (1.12 if _move_blend > 0.3 else 0.85)
			_puppet_clip_pos += dt * advance_rate
			if clip_res != null and clip_res.loop_mode != Animation.LOOP_NONE:
				_puppet_clip_pos = fposmod(_puppet_clip_pos, clip_len)
			else:
				_puppet_clip_pos = minf(_puppet_clip_pos, clip_len)

			_puppet_step_cd -= dt
			if _puppet_step_cd <= 0.0:
				_puppet_step_count += 1
				last_puppet_step_ticks = _puppet_step_count
				# Every 6th-8th step, hold an unsettling horror micro-freeze then snap-jump forward!
				var is_freeze: bool = (_puppet_step_count % 7 == 0)
				if is_freeze:
					_puppet_step_cd = _rng.randf_range(0.16, 0.24)
				else:
					_puppet_step_cd = _rng.randf_range(0.082, 0.132)
				_anim.seek(_puppet_clip_pos, true)

				# On each puppet tick: snap visual anchor + marionette wire yank + stiff limb pose!
				_puppet_anchor_world = body.global_position
				_puppet_has_anchor = true
				var yank_chance: float = 0.72 if _move_blend > 0.25 else 0.28
				if _rng.randf() < yank_chance:
					var max_yank: float = 0.14 if kind != KIND_FABRICATOR else 0.10
					_puppet_yank_y = _rng.randf_range(0.03, max_yank) * (0.35 + 0.65 * _move_blend)
				else:
					_puppet_yank_y = 0.0
				_puppet_body_roll = _rng.randf_range(-0.18, 0.18) * (0.25 + 0.75 * _move_blend)
				_puppet_body_pitch = _rng.randf_range(-0.12, 0.12) * (0.25 + 0.75 * _move_blend)
				_puppet_limb_l = _rng.randf_range(-0.44, 0.44) * (0.30 + 0.70 * _move_blend)
				_puppet_limb_r = _rng.randf_range(-0.44, 0.44) * (0.30 + 0.70 * _move_blend)
		else:
			_anim.speed_scale = 1.0
			_puppet_anchor_world = body.global_position
			_puppet_has_anchor = true
			_puppet_yank_y = 0.0

	# 3b. Instantaneous Crooked Horror Head Snaps (zero smoothing!)
	_puppet_head_cd -= dt
	if _puppet_head_cd <= 0.0:
		_puppet_head_cd = _rng.randf_range(0.24, 0.78)
		var roll_max: float = deg_to_rad(42.0 if (kind == KIND_STAG or kind == KIND_LYNX) else 34.0)
		var yaw_max: float = deg_to_rad(30.0)
		var pitch_max: float = deg_to_rad(16.0)
		# Bias toward unsettling extreme crooked angles instead of neutral 0
		var sgn_r: float = -1.0 if _puppet_head_roll >= 0.0 else 1.0
		_puppet_head_roll = sgn_r * _rng.randf_range(roll_max * 0.45, roll_max)
		_puppet_head_yaw = _rng.randf_range(-yaw_max, yaw_max)
		_puppet_head_pitch = _rng.randf_range(-pitch_max, pitch_max)
		last_puppet_head_snap_deg = absf(rad_to_deg(_puppet_head_roll))

	# 3c. Periodic Horror Micro-Spasm Bursts (brief violent 32Hz marionette string shudder!)
	var spasm_jolt: float = 0.0
	if _puppet_spasm_left > 0.0:
		_puppet_spasm_left = maxf(0.0, _puppet_spasm_left - dt)
		spasm_jolt = sin(_idle_t * 205.0) * 1.0
	else:
		_puppet_spasm_cd -= dt
		if _puppet_spasm_cd <= 0.0:
			_puppet_spasm_left = _rng.randf_range(0.14, 0.22)
			_puppet_spasm_cd = _rng.randf_range(1.25, 2.75)

	# 3d. Stepped visual lag-snap offset (keeps hitbox 100% crisp while looking eerily choppy!)
	var lag_local: Vector3 = Vector3.ZERO
	if stepped_anim and _puppet_has_anchor:
		var world_lag: Vector3 = _puppet_anchor_world - body.global_position
		world_lag.y = 0.0
		var max_lag: float = 0.28
		if world_lag.length() > max_lag:
			world_lag = world_lag.normalized() * max_lag
		lag_local = body.global_transform.basis.inverse() * world_lag

	# Apply choppy puppet-yanked root transform (radius-scaled tilt + upward clearance so zero floor clipping!)
	var r_scale: float = clampf(0.55 / maxf(0.45, _body_radius), 0.12, 1.0)
	var root_pitch: float = (_puppet_body_pitch + spasm_jolt * 0.05) * r_scale * _move_blend
	var root_roll: float = (_puppet_body_roll + spasm_jolt * 0.07) * r_scale * _move_blend
	var foot_clear_y: float = (absf(sin(root_roll)) + absf(sin(root_pitch))) * _body_radius * 0.55
	var yank_y: float = maxf(0.0, _puppet_yank_y * _move_blend + absf(spasm_jolt) * 0.025) + foot_clear_y
	last_hop_y = yank_y
	_visual.position = Vector3(
		_base_vis_pos.x + lag_local.x + spasm_jolt * 0.022,
		_base_vis_pos.y + yank_y,
		_base_vis_pos.z + lag_local.z
	)
	_visual.rotation = Vector3(root_pitch, spasm_jolt * 0.05, root_roll)
	# Subtle wooden-puppet string tension stretch on yank (never shrinks below base!)
	var p_sy: float = 1.0 + clampf(yank_y * 0.30, 0.0, 0.04)
	_visual.scale = Vector3(_base_vis_scale.x, _base_vis_scale.y * p_sy, _base_vis_scale.z)

	# 3e. Possessed Marionette Skeleton Bone Snaps (instant crooked poses, zero smoothing!)
	if _skeleton != null:
		var head_q: Quaternion = Quaternion.from_euler(Vector3(
			_puppet_head_pitch + spasm_jolt * 0.14,
			_puppet_head_yaw + spasm_jolt * 0.16,
			_puppet_head_roll + spasm_jolt * 0.22
		))
		_apply_bone_rot(_b_head, head_q)
		_apply_bone_rot(_b_neck, Quaternion.from_euler(Vector3(
			_puppet_head_pitch * 0.45,
			_puppet_head_yaw * 0.45,
			_puppet_head_roll * 0.55
		)))
		if not is_attacking:
			_apply_bone_rot(_b_spine1, Quaternion.from_euler(Vector3(
				_puppet_body_pitch * 0.85 + spasm_jolt * 0.09,
				_puppet_limb_l * 0.28,
				_puppet_body_roll * 1.15 + spasm_jolt * 0.11
			)))
			_apply_bone_rot(_b_spine2, Quaternion.from_euler(Vector3(
				-_puppet_body_pitch * 0.55,
				_puppet_limb_r * 0.28,
				-_puppet_body_roll * 0.75
			)))
			if kind == KIND_HAWK:
				# Puppet-on-wires jerky wing snaps
				_apply_bone_rot(_b_wing_l, Quaternion.from_euler(Vector3(0.0, 0.0, _puppet_limb_l * 0.95 + spasm_jolt * 0.18)))
				_apply_bone_rot(_b_wing_r, Quaternion.from_euler(Vector3(0.0, 0.0, _puppet_limb_r * 0.95 - spasm_jolt * 0.18)))
			else:
				# Stiff jagged marionette limb snaps
				_apply_bone_rot(_b_arm_l, Quaternion.from_euler(Vector3(_puppet_limb_l, 0.0, _puppet_limb_l * 0.35 + spasm_jolt * 0.12)))
				_apply_bone_rot(_b_arm_r, Quaternion.from_euler(Vector3(_puppet_limb_r, 0.0, -_puppet_limb_r * 0.35 - spasm_jolt * 0.12)))
				_apply_bone_rot(_b_upleg_l, Quaternion.from_euler(Vector3(-_puppet_limb_r * 0.65, 0.0, 0.0)))
				_apply_bone_rot(_b_upleg_r, Quaternion.from_euler(Vector3(-_puppet_limb_l * 0.65, 0.0, 0.0)))
