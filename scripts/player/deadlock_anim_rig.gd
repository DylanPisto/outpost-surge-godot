class_name DeadlockAnimRig
extends RefCounted
## Deadlock (Abrams / Haze / Ivy-Vindicta) AnimGraph2-inspired procedural upper/lower body rig layer.
## Runs around AnimationPlayer.advance() each frame with full-skeleton Quaternion Inertialization:
##  1. Restores raw AnimationPlayer bone poses before stepping so overlays/inertialization never drift.
##  2. Upper-body combat arm stance lock (`aim_ready`, animated over time + weapon sway & stride rhythm).
##  3. Upper-body combat action overlays (`melee`, `parry`, `heavy_block`, `cast`, `tempest`) over moving legs.
##  4. Running-land additive compression (pelvis/knees/spine impact absorb without interrupting run flow).
##  5. Per-shot damped weapon recoil impulses (alternating L/R for Phantom, heavy shotgun kick for Vanguard).
##  6. Crosshair spine/head/shoulder aim + Deadlock slide torso counter-rotation (up to +/-80 deg).
##  7. Critically-damped secondary cloth/cloak/tabard/coat/hose follow-through driven by velocity & turns.
##  8. Full-skeleton Quaternion Inertialization across ALL bones so state transitions never pop.

const UPPER_ARM_BONES: Array[String] = [
	"clavicle_L", "upperarm_L", "lowerarm_L", "hand_L",
	"clavicle_R", "upperarm_R", "lowerarm_R", "hand_R",
]
const UPPER_ACTION_BONES: Array[String] = [
	"spine_01", "spine_02",
	"clavicle_L", "upperarm_L", "lowerarm_L", "hand_L",
	"clavicle_R", "upperarm_R", "lowerarm_R", "hand_R",
]

var _skeleton: Skeleton3D = null
var _anim_player: AnimationPlayer = null
var _hero_id: int = 0
var _bone_count: int = 0

# Core bone indices
var _b_pelvis: int = -1
var _b_spine_01: int = -1
var _b_spine_02: int = -1
var _b_neck: int = -1
var _b_head: int = -1
var _b_uarm_l: int = -1
var _b_larm_l: int = -1
var _b_hand_l: int = -1
var _b_uarm_r: int = -1
var _b_larm_r: int = -1
var _b_hand_r: int = -1
var _b_thigh_l: int = -1
var _b_calf_l: int = -1
var _b_thigh_r: int = -1
var _b_calf_r: int = -1

# Secondary cloth/follow-through chains
var _cloak_bones: Array[int] = []
var _tabard_back: int = -1
var _tabard_front: int = -1
var _coat_back: int = -1
var _coat_front: int = -1
var _coat_l: int = -1
var _coat_r: int = -1
var _hose_bones: Array[int] = []

# Full-skeleton pre-overlay pose cache (restored before AnimationPlayer.advance so overlays never accumulate)
var _tracked_bones: Array[int] = []
var _base_rots: Array[Quaternion] = []
var _base_pelvis_pos: Vector3 = Vector3.ZERO
var _has_base_pose: bool = false

# Full-skeleton Quaternion Inertialization state (2nd-order critically damped: zero snap on EVERY transition)
var _prev_final_rots: Array[Quaternion] = []
var _prev_final_pelvis_pos: Vector3 = Vector3.ZERO
var _has_prev_final: bool = false
var _inert_rot_offsets: Array[Quaternion] = []
var _inert_pelvis_offset: Vector3 = Vector3.ZERO
var _inert_active: bool = false
var _inert_t: float = 0.0
var _inert_rate: float = 28.0
var _pending_transition: bool = false
var _pending_half_life: float = 0.065

# Cached clip track mappings for upper-body sampling: clip_name -> Array[{bone: int, anim: Animation, track: int}]
var _clip_tracks: Dictionary = {}

# Runtime state
var _aim_time: float = 0.0
var _aim_ready_blend: float = 0.0
var _block_blend: float = 0.0
var _block_t: float = 0.0
var _parry_blend: float = 0.0
var _parry_t: float = 0.0
var _was_parrying: bool = false
var _tempest_blend: float = 0.0

var _melee_active: bool = false
var _melee_t: float = 0.0
var _melee_dur: float = 0.46
var _cast_active: bool = false
var _cast_t: float = 0.0
var _cast_dur: float = 0.40

var _recoil_l: float = 0.0
var _recoil_r: float = 0.0
var _recoil_chest: float = 0.0
var _recent_fire_t: float = 0.0

var _land_comp: float = 0.0
var _land_comp_v: float = 0.0
var _stride_bob_phase: float = 0.0
var _weapon_sway_yaw: float = 0.0
var _weapon_sway_pitch: float = 0.0
var _prev_cam_pitch: float = 0.0

var _smoothed_aim_yaw: float = 0.0
var _smoothed_aim_pitch: float = 0.0
var _wall_kick_roll: float = 0.0

# Turn-in-place hip lag (radians relative to player root facing)
var _idle_hip_lag: float = 0.0
var _prev_root_yaw: float = 0.0
var _has_prev_yaw: bool = false

# Cloth spring state
var _cloth_pitch: float = 0.0
var _cloth_pitch_v: float = 0.0
var _cloth_roll: float = 0.0
var _cloth_roll_v: float = 0.0

func bind(skeleton: Skeleton3D, anim_player: AnimationPlayer, hero_id: int) -> void:
	_skeleton = skeleton
	_anim_player = anim_player
	_hero_id = hero_id
	_tracked_bones.clear()
	_base_rots.clear()
	_prev_final_rots.clear()
	_inert_rot_offsets.clear()
	_clip_tracks.clear()
	_cloak_bones.clear()
	_hose_bones.clear()
	_reset_state()

	if _skeleton == null:
		_bone_count = 0
		return

	_bone_count = _skeleton.get_bone_count()
	_b_pelvis = _skeleton.find_bone("pelvis")
	_b_spine_01 = _skeleton.find_bone("spine_01")
	_b_spine_02 = _skeleton.find_bone("spine_02")
	_b_neck = _skeleton.find_bone("neck")
	_b_head = _skeleton.find_bone("head")
	_b_uarm_l = _skeleton.find_bone("upperarm_L")
	_b_larm_l = _skeleton.find_bone("lowerarm_L")
	_b_hand_l = _skeleton.find_bone("hand_L")
	_b_uarm_r = _skeleton.find_bone("upperarm_R")
	_b_larm_r = _skeleton.find_bone("lowerarm_R")
	_b_hand_r = _skeleton.find_bone("hand_R")
	_b_thigh_l = _skeleton.find_bone("thigh_L")
	_b_calf_l = _skeleton.find_bone("calf_L")
	_b_thigh_r = _skeleton.find_bone("thigh_R")
	_b_calf_r = _skeleton.find_bone("calf_R")

	for cn: String in ["cloak_01", "cloak_02", "cloak_03"]:
		var ci: int = _skeleton.find_bone(cn)
		if ci >= 0:
			_cloak_bones.append(ci)
	_tabard_back = _skeleton.find_bone("tabard_back")
	_tabard_front = _skeleton.find_bone("tabard_front")
	_coat_back = _skeleton.find_bone("coat_back")
	_coat_front = _skeleton.find_bone("coat_front")
	_coat_l = _skeleton.find_bone("coat_L")
	_coat_r = _skeleton.find_bone("coat_R")
	for hn: String in ["hose_lower_L", "hose_lower_R", "hose_upper_L", "hose_upper_R"]:
		var hi: int = _skeleton.find_bone(hn)
		if hi >= 0:
			_hose_bones.append(hi)

	# Track ALL skeleton bones so inertialization and restore are 100% complete & drift-free
	for i: int in range(_bone_count):
		_tracked_bones.append(i)
		var q: Quaternion = _skeleton.get_bone_pose_rotation(i).normalized()
		_base_rots.append(q)
		_prev_final_rots.append(q)
		_inert_rot_offsets.append(Quaternion.IDENTITY)
	if _b_pelvis >= 0:
		_base_pelvis_pos = _skeleton.get_bone_pose_position(_b_pelvis)
		_prev_final_pelvis_pos = _base_pelvis_pos

	if _anim_player != null:
		_cache_clip("aim_ready", UPPER_ARM_BONES)
		_cache_clip("heavy_block", UPPER_ARM_BONES)
		_cache_clip("parry", UPPER_ACTION_BONES)
		_cache_clip("melee", UPPER_ACTION_BONES)
		_cache_clip("cast", UPPER_ACTION_BONES)
		_cache_clip("tempest", UPPER_ARM_BONES)
		if _anim_player.has_animation("melee"):
			_melee_dur = maxf(0.25, _anim_player.get_animation("melee").length)
		if _anim_player.has_animation("cast"):
			_cast_dur = maxf(0.25, _anim_player.get_animation("cast").length)

func _reset_state() -> void:
	_has_base_pose = false
	_has_prev_final = false
	_inert_pelvis_offset = Vector3.ZERO
	_inert_active = false
	_inert_t = 0.0
	_inert_rate = 28.0
	_pending_transition = false
	_pending_half_life = 0.065
	_aim_time = 0.0
	_aim_ready_blend = 0.0
	_block_blend = 0.0
	_block_t = 0.0
	_parry_blend = 0.0
	_parry_t = 0.0
	_was_parrying = false
	_tempest_blend = 0.0
	_melee_active = false
	_melee_t = 0.0
	_cast_active = false
	_cast_t = 0.0
	_recoil_l = 0.0
	_recoil_r = 0.0
	_recoil_chest = 0.0
	_recent_fire_t = 0.0
	_land_comp = 0.0
	_land_comp_v = 0.0
	_stride_bob_phase = 0.0
	_weapon_sway_yaw = 0.0
	_weapon_sway_pitch = 0.0
	_prev_cam_pitch = 0.0
	_smoothed_aim_yaw = 0.0
	_smoothed_aim_pitch = 0.0
	_wall_kick_roll = 0.0
	_idle_hip_lag = 0.0
	_has_prev_yaw = false
	_cloth_pitch = 0.0
	_cloth_pitch_v = 0.0
	_cloth_roll = 0.0
	_cloth_roll_v = 0.0

func _cache_clip(clip_name: String, allowed_bones: Array[String]) -> void:
	if _anim_player == null or _skeleton == null or not _anim_player.has_animation(clip_name):
		return
	var anim: Animation = _anim_player.get_animation(clip_name)
	if anim == null:
		return
	var entries: Array[Dictionary] = []
	for t_idx: int in range(anim.get_track_count()):
		if anim.track_get_type(t_idx) != Animation.TYPE_ROTATION_3D or anim.track_get_key_count(t_idx) < 1:
			continue
		var bone_name: String = String(anim.track_get_path(t_idx).get_concatenated_subnames())
		if bone_name in allowed_bones:
			var b_idx: int = _skeleton.find_bone(bone_name)
			if b_idx >= 0:
				entries.append({"bone": b_idx, "anim": anim, "track": t_idx})
	if not entries.is_empty():
		_clip_tracks[clip_name] = entries

func notify_transition(half_life_sec: float = 0.065) -> void:
	if not _has_prev_final:
		return
	_pending_transition = true
	_pending_half_life = clampf(half_life_sec, 0.025, 0.14)

func trigger_recoil(use_left_hand: bool) -> void:
	_recent_fire_t = 0.55
	if _hero_id == 0:
		# Abrams heavy shotgun: big right-arm + chest kick
		_recoil_r = minf(1.35, _recoil_r + 1.0)
		_recoil_chest = minf(1.0, _recoil_chest + 0.85)
	elif _hero_id == 1:
		# Haze dual crossbows: crisp alternating L / R snap
		if use_left_hand:
			_recoil_l = minf(1.15, _recoil_l + 0.95)
		else:
			_recoil_r = minf(1.15, _recoil_r + 0.95)
		_recoil_chest = minf(0.45, _recoil_chest + 0.20)
	else:
		_recoil_r = minf(1.0, _recoil_r + 0.65)
		_recoil_chest = minf(0.35, _recoil_chest + 0.14)

func trigger_melee() -> void:
	_melee_active = true
	_melee_t = 0.0
	notify_transition(0.04)

func trigger_cast() -> void:
	_cast_active = true
	_cast_t = 0.0
	notify_transition(0.045)

func trigger_wall_kick(side_sign: float) -> void:
	_wall_kick_roll = clampf(side_sign, -1.0, 1.0) * 0.24
	notify_transition(0.045)

func trigger_land_impact(impact_vy: float, weight_mult: float) -> void:
	# Additive knee/pelvis/spine compression when landing while running (no run interruption!)
	var strength: float = clampf(absf(impact_vy) / 14.0, 0.15, 1.0) * clampf(weight_mult, 0.0, 1.8)
	_land_comp = maxf(_land_comp, clampf(strength, 0.0, 1.25))
	_land_comp_v = 0.0

func get_wall_kick_roll() -> float:
	return _wall_kick_roll

func compute_idle_hip_lag(root_yaw: float, delta: float, is_idle: bool, lock_now: bool) -> float:
	if not _has_prev_yaw:
		_prev_root_yaw = root_yaw
		_has_prev_yaw = true
		return 0.0
	var dyaw: float = wrapf(root_yaw - _prev_root_yaw, -PI, PI)
	_prev_root_yaw = root_yaw
	if not is_idle or lock_now or _recent_fire_t > 0.0 or _melee_active:
		_idle_hip_lag = lerpf(_idle_hip_lag, 0.0, 1.0 - exp(-15.0 * delta))
		return _idle_hip_lag
	# Hips hold planted while upper body turns first; catch up smoothly past +/-46 deg
	_idle_hip_lag = wrapf(_idle_hip_lag - dyaw, -PI, PI)
	var max_lag: float = deg_to_rad(46.0)
	if absf(_idle_hip_lag) > max_lag:
		var catch_rate: float = 9.0 if _hero_id == 0 else 13.5
		_idle_hip_lag = lerpf(_idle_hip_lag, clampf(_idle_hip_lag, -max_lag * 0.35, max_lag * 0.35), 1.0 - exp(-catch_rate * delta))
	else:
		_idle_hip_lag = lerpf(_idle_hip_lag, 0.0, 1.0 - exp(-2.2 * delta))
	return _idle_hip_lag

func restore_pre_overlay() -> void:
	if _skeleton == null or not is_instance_valid(_skeleton) or not _has_base_pose:
		return
	for i: int in range(_bone_count):
		_skeleton.set_bone_pose_rotation(i, _base_rots[i])
	if _b_pelvis >= 0:
		_skeleton.set_bone_pose_position(_b_pelvis, _base_pelvis_pos)

func capture_base_poses() -> void:
	if _skeleton == null or not is_instance_valid(_skeleton):
		return
	for i: int in range(_bone_count):
		_base_rots[i] = _skeleton.get_bone_pose_rotation(i).normalized()
	if _b_pelvis >= 0:
		_base_pelvis_pos = _skeleton.get_bone_pose_position(_b_pelvis)
	_has_base_pose = true

func apply_overlays(
	delta: float,
	player_basis: Basis,
	visual_yaw: float,
	cam_pitch: float,
	mouse_turn: float,
	local_vel: Vector3,
	vertical_vel: float,
	active_anim: String,
	is_sliding: bool,
	is_mantling: bool,
	is_dashing: bool,
	is_blocking: bool,
	is_parrying: bool,
	is_charging: bool,
	is_slamming: bool,
	is_tempest: bool
) -> void:
	var dt: float = minf(delta, 0.05)
	_aim_time += dt
	_recent_fire_t = maxf(0.0, _recent_fire_t - dt)
	_wall_kick_roll = lerpf(_wall_kick_roll, 0.0, 1.0 - exp(-10.0 * dt))
	var rec_decay: float = 12.0 if _hero_id == 0 else (24.0 if _hero_id == 1 else 20.0)
	_recoil_l = lerpf(_recoil_l, 0.0, 1.0 - exp(-rec_decay * dt))
	_recoil_r = lerpf(_recoil_r, 0.0, 1.0 - exp(-rec_decay * dt))
	_recoil_chest = lerpf(_recoil_chest, 0.0, 1.0 - exp(-14.0 * dt))

	# Running-land compression spring
	if _land_comp > 0.001 or absf(_land_comp_v) > 0.001:
		var k_land: float = 85.0 if _hero_id == 1 else 58.0
		var d_land: float = 15.0 if _hero_id == 1 else 11.5
		_land_comp_v += (0.0 - _land_comp) * k_land * dt
		_land_comp_v *= exp(-d_land * dt)
		_land_comp = maxf(0.0, _land_comp + _land_comp_v * dt)

	# Weapon sway inertia from mouse turns & pitch changes
	var dpitch: float = (cam_pitch - _prev_cam_pitch) / maxf(dt, 0.004)
	_prev_cam_pitch = cam_pitch
	var target_sway_yaw: float = clampf(-mouse_turn * 0.12, -0.14, 0.14)
	var target_sway_pitch: float = clampf(-dpitch * 0.015, -0.10, 0.10)
	_weapon_sway_yaw = lerpf(_weapon_sway_yaw, target_sway_yaw, 1.0 - exp(-16.0 * dt))
	_weapon_sway_pitch = lerpf(_weapon_sway_pitch, target_sway_pitch, 1.0 - exp(-16.0 * dt))

	var horiz_spd: float = Vector2(local_vel.x, local_vel.z).length()
	if horiz_spd > 0.8 and not is_sliding:
		_stride_bob_phase += dt * clampf(horiz_spd * 1.15, 6.0, 14.0)

	if _melee_active:
		_melee_t += dt
		if _melee_t >= _melee_dur:
			_melee_active = false
			_melee_t = 0.0
			notify_transition(0.06)
	if _cast_active:
		_cast_t += dt
		if _cast_t >= _cast_dur:
			_cast_active = false
			_cast_t = 0.0
			notify_transition(0.06)

	if _skeleton == null or not is_instance_valid(_skeleton):
		return

	# 1. Combat-ready arm stance lock (animated over time so breathing stays alive!)
	var suppress_aim_arms: bool = is_mantling or is_charging or is_slamming or is_tempest or is_blocking or is_parrying or _melee_active
	var target_aim_arms: float = 0.0
	if not suppress_aim_arms:
		if _recent_fire_t > 0.0 or is_sliding:
			target_aim_arms = 1.0
		elif is_dashing:
			target_aim_arms = 0.35
		elif active_anim == "fly":
			target_aim_arms = 0.45
		else:
			target_aim_arms = 0.88 if _hero_id == 1 else (0.82 if _hero_id == 0 else 0.72)
	_aim_ready_blend = lerpf(_aim_ready_blend, target_aim_arms, 1.0 - exp(-18.0 * dt))
	if _aim_ready_blend > 0.01 and _clip_tracks.has("aim_ready"):
		_sample_clip_overlay("aim_ready", _aim_time, _aim_ready_blend, true)

	# 2. Upper-body Heavy Block (Vanguard), Parry (all heroes), Bullet Tempest (Phantom)
	var target_block: float = 1.0 if (_hero_id == 0 and is_blocking and active_anim != "heavy_block") else 0.0
	if target_block > 0.5:
		_block_t = minf(_block_t + dt, 0.25)
	else:
		_block_t = 0.0
	_block_blend = lerpf(_block_blend, target_block, 1.0 - exp(-18.0 * dt))
	if _block_blend > 0.01 and _clip_tracks.has("heavy_block"):
		_sample_clip_overlay("heavy_block", _block_t, _block_blend, false)

	if is_parrying and not _was_parrying:
		_parry_t = 0.0
		notify_transition(0.055)
	elif not is_parrying and _was_parrying:
		notify_transition(0.065)
	_was_parrying = is_parrying
	if is_parrying:
		_parry_t = minf(_parry_t + dt, 0.22)
	var target_parry: float = 1.0 if is_parrying else 0.0
	_parry_blend = lerpf(_parry_blend, target_parry, 1.0 - exp(-(18.0 if is_parrying else 14.0) * dt))
	if _parry_blend > 0.01 and _clip_tracks.has("parry"):
		_sample_clip_overlay("parry", _parry_t, _parry_blend, false)

	var target_tempest: float = 1.0 if (_hero_id == 1 and is_tempest) else 0.0
	_tempest_blend = lerpf(_tempest_blend, target_tempest, 1.0 - exp(-18.0 * dt))
	if _tempest_blend > 0.01 and _clip_tracks.has("tempest"):
		_sample_clip_overlay("tempest", _aim_time, _tempest_blend, true)

	# 3. One-shot upper-body Melee & Cast overlays (never freeze moving legs!)
	if _melee_active and _clip_tracks.has("melee"):
		var mw: float = _envelope(_melee_t, _melee_dur, 0.04, 0.10)
		_sample_clip_overlay("melee", _melee_t, mw, false)
	elif _cast_active and _clip_tracks.has("cast"):
		var cw: float = _envelope(_cast_t, _cast_dur, 0.04, 0.10)
		_sample_clip_overlay("cast", _cast_t, cw, false)

	# Compute skeleton-space basis aligned to the player's camera axes
	var player_to_skel: Basis = (_skeleton.global_transform.basis.inverse() * player_basis).orthonormalized()
	var skel_up: Vector3 = (player_to_skel * Vector3.UP).normalized()
	var skel_right: Vector3 = (player_to_skel * Vector3.RIGHT).normalized()
	var skel_fwd: Vector3 = (player_to_skel * Vector3.FORWARD).normalized()

	# 4. Additive Running-Land Compression (heavy Abrams thud, agile Haze absorb, feather Aegis)
	if _land_comp > 0.005 and not is_sliding and not is_mantling:
		var lc: float = _land_comp
		if _b_pelvis >= 0:
			var ppos: Vector3 = _skeleton.get_bone_pose_position(_b_pelvis)
			_skeleton.set_bone_pose_position(_b_pelvis, ppos - skel_up * (0.11 * lc))
		_rotate_bone(_b_spine_01, Basis(skel_right, -0.14 * lc))
		_rotate_bone(_b_thigh_l, Basis(skel_right, 0.20 * lc))
		_rotate_bone(_b_thigh_r, Basis(skel_right, 0.20 * lc))
		_rotate_bone(_b_calf_l, Basis(skel_right, -0.32 * lc))
		_rotate_bone(_b_calf_r, Basis(skel_right, -0.32 * lc))

	# 5. Crosshair spine/head aim + Deadlock slide torso counter-rotation
	var pitch_scale: float = 0.78 if is_sliding else (0.25 if is_mantling else (0.22 if (is_charging or is_slamming) else 1.0))
	var yaw_counter_weight: float = 0.0
	if is_mantling or is_charging or is_slamming or is_tempest:
		yaw_counter_weight = 0.0
	elif is_sliding:
		yaw_counter_weight = 0.98
	elif active_anim == "fly":
		yaw_counter_weight = 0.85
	else:
		yaw_counter_weight = 0.95

	var max_yaw: float = deg_to_rad(84.0 if is_sliding else 74.0)
	var target_aim_yaw: float = clampf(-visual_yaw * yaw_counter_weight + mouse_turn * 0.14, -max_yaw, max_yaw)
	var target_aim_pitch: float = clampf(cam_pitch * pitch_scale, deg_to_rad(-54.0), deg_to_rad(54.0))

	var aim_alpha: float = 1.0 - exp(-24.0 * dt)
	_smoothed_aim_yaw = lerpf(_smoothed_aim_yaw, target_aim_yaw, aim_alpha)
	_smoothed_aim_pitch = lerpf(_smoothed_aim_pitch, target_aim_pitch, aim_alpha)

	var chest_kick: float = _recoil_chest * (0.14 if _hero_id == 0 else 0.05)
	_rotate_bone(_b_spine_01, Basis(skel_right, _smoothed_aim_pitch * 0.22 + chest_kick * 0.35) * Basis(skel_up, _smoothed_aim_yaw * 0.26))
	_rotate_bone(_b_spine_02, Basis(skel_right, _smoothed_aim_pitch * 0.34 + chest_kick * 0.65) * Basis(skel_up, _smoothed_aim_yaw * 0.38))
	_rotate_bone(_b_neck, Basis(skel_right, _smoothed_aim_pitch * 0.18) * Basis(skel_up, _smoothed_aim_yaw * 0.16))
	var head_roll: float = clampf(-mouse_turn * 0.075, -0.09, 0.09)
	_rotate_bone(_b_head, Basis(skel_fwd, head_roll) * Basis(skel_right, _smoothed_aim_pitch * 0.26) * Basis(skel_up, _smoothed_aim_yaw * 0.20))

	# Live weapon-arm pitch tracking + mouse-flick weapon sway + subtle stride rhythm
	if not suppress_aim_arms:
		var bob_amp: float = (0.022 if _hero_id == 0 else (0.016 if _hero_id == 1 else 0.010)) * clampf(horiz_spd / 8.0, 0.0, 1.0)
		var stride_bob: float = sin(_stride_bob_phase) * bob_amp
		var arm_pitch: float = _smoothed_aim_pitch * 0.34 + _weapon_sway_pitch + stride_bob
		var arm_yaw: float = _weapon_sway_yaw
		_rotate_bone(_b_uarm_r, Basis(skel_right, arm_pitch) * Basis(skel_up, arm_yaw))
		if _hero_id == 1:
			_rotate_bone(_b_uarm_l, Basis(skel_right, arm_pitch - stride_bob * 1.4) * Basis(skel_up, arm_yaw))

	# 6. Per-shot weapon recoil impulses on arms/hands
	if _recoil_r > 0.005:
		var rk: float = _recoil_r * (0.34 if _hero_id == 0 else 0.22)
		_rotate_bone(_b_uarm_r, Basis(skel_right, rk * 0.55) * Basis(skel_up, -rk * 0.18))
		_rotate_bone(_b_larm_r, Basis(skel_right, rk * 0.75))
		_rotate_bone(_b_hand_r, Basis(skel_right, rk * 0.45))
	if _recoil_l > 0.005:
		var lk: float = _recoil_l * 0.22
		_rotate_bone(_b_uarm_l, Basis(skel_right, lk * 0.55) * Basis(skel_up, lk * 0.18))
		_rotate_bone(_b_larm_l, Basis(skel_right, lk * 0.75))
		_rotate_bone(_b_hand_l, Basis(skel_right, lk * 0.45))

	# 7. Secondary cloth / cloak / tabard / coat spring follow-through
	_update_cloth_springs(dt, local_vel, vertical_vel, mouse_turn, skel_right, skel_fwd, is_sliding, is_tempest)

	# 8. Full-Skeleton Quaternion Inertialization (AnimGraph2 zero-pop guarantee across ALL transitions!)
	_apply_inertialization(dt)

func _apply_inertialization(dt: float) -> void:
	if _bone_count <= 0:
		return
	if _pending_transition and _has_prev_final:
		_pending_transition = false
		_inert_active = true
		_inert_t = 0.0
		# For (1 + k*t)*exp(-k*t), half-life occurs at k*t ~= 1.6783
		_inert_rate = 1.6783 / maxf(_pending_half_life, 0.03)
		for i: int in range(_bone_count):
			var target_q: Quaternion = _skeleton.get_bone_pose_rotation(i).normalized()
			var prev_q: Quaternion = _prev_final_rots[i]
			if prev_q.dot(target_q) < 0.0:
				prev_q = -prev_q
			var off_q: Quaternion = (prev_q * target_q.inverse()).normalized()
			if off_q.w < 0.0:
				off_q = -off_q
			_inert_rot_offsets[i] = off_q
		if _b_pelvis >= 0:
			var target_p: Vector3 = _skeleton.get_bone_pose_position(_b_pelvis)
			_inert_pelvis_offset = _prev_final_pelvis_pos - target_p

	if _inert_active:
		_inert_t += dt
		var kt: float = _inert_rate * _inert_t
		var w: float = (1.0 + kt) * exp(-kt)
		if w < 0.004:
			_inert_active = false
			_inert_pelvis_offset = Vector3.ZERO
			for i: int in range(_bone_count):
				_inert_rot_offsets[i] = Quaternion.IDENTITY
				_prev_final_rots[i] = _skeleton.get_bone_pose_rotation(i).normalized()
			if _b_pelvis >= 0:
				_prev_final_pelvis_pos = _skeleton.get_bone_pose_position(_b_pelvis)
		else:
			for i: int in range(_bone_count):
				var off_q: Quaternion = _inert_rot_offsets[i]
				var target_q: Quaternion = _skeleton.get_bone_pose_rotation(i).normalized()
				if absf(off_q.w) < 0.99999:
					var scaled_off: Quaternion = Quaternion.IDENTITY.slerp(off_q, w).normalized()
					var final_q: Quaternion = (scaled_off * target_q).normalized()
					_skeleton.set_bone_pose_rotation(i, final_q)
					_prev_final_rots[i] = final_q
				else:
					_prev_final_rots[i] = target_q
			if _b_pelvis >= 0:
				var target_p: Vector3 = _skeleton.get_bone_pose_position(_b_pelvis)
				var final_p: Vector3 = target_p + _inert_pelvis_offset * w
				_skeleton.set_bone_pose_position(_b_pelvis, final_p)
				_prev_final_pelvis_pos = final_p
	else:
		for i: int in range(_bone_count):
			_prev_final_rots[i] = _skeleton.get_bone_pose_rotation(i).normalized()
		if _b_pelvis >= 0:
			_prev_final_pelvis_pos = _skeleton.get_bone_pose_position(_b_pelvis)
	_has_prev_final = true

func _update_cloth_springs(dt: float, local_vel: Vector3, vertical_vel: float, mouse_turn: float, skel_right: Vector3, skel_fwd: Vector3, is_sliding: bool, is_tempest: bool) -> void:
	var fwd_spd: float = -local_vel.z
	var right_spd: float = local_vel.x
	var fall_lift: float = clampf(-vertical_vel * 0.055, -0.18, 0.55)
	var target_pitch: float = clampf(fwd_spd * 0.048 + fall_lift + (0.28 if is_sliding else 0.0) + (0.45 if is_tempest else 0.0), -0.35, 0.95)
	var target_roll: float = clampf(-right_spd * 0.045 - mouse_turn * 0.22 + (0.35 if is_tempest else 0.0), -0.65, 0.65)

	_cloth_pitch_v += (target_pitch - _cloth_pitch) * 42.0 * dt
	_cloth_pitch_v *= exp(-9.0 * dt)
	_cloth_pitch += _cloth_pitch_v * dt

	_cloth_roll_v += (target_roll - _cloth_roll) * 42.0 * dt
	_cloth_roll_v *= exp(-9.0 * dt)
	_cloth_roll += _cloth_roll_v * dt

	for i: int in range(_cloak_bones.size()):
		var amp: float = 0.55 + float(i) * 0.35
		_rotate_bone(_cloak_bones[i], Basis(skel_right, _cloth_pitch * amp) * Basis(skel_fwd, _cloth_roll * amp))

	if _tabard_back >= 0:
		_rotate_bone(_tabard_back, Basis(skel_right, _cloth_pitch * 0.55) * Basis(skel_fwd, _cloth_roll * 0.40))
	if _tabard_front >= 0:
		_rotate_bone(_tabard_front, Basis(skel_right, clampf(_cloth_pitch * 0.25, -0.25, 0.30)) * Basis(skel_fwd, _cloth_roll * 0.25))

	if _coat_back >= 0:
		_rotate_bone(_coat_back, Basis(skel_right, _cloth_pitch * 0.72) * Basis(skel_fwd, _cloth_roll * 0.55))
	if _coat_front >= 0:
		_rotate_bone(_coat_front, Basis(skel_right, clampf(_cloth_pitch * 0.30, -0.22, 0.35)))
	if _coat_l >= 0:
		_rotate_bone(_coat_l, Basis(skel_fwd, _cloth_roll * 0.55 + absf(_cloth_pitch) * 0.22))
	if _coat_r >= 0:
		_rotate_bone(_coat_r, Basis(skel_fwd, _cloth_roll * 0.55 - absf(_cloth_pitch) * 0.22))
	for hb: int in _hose_bones:
		_rotate_bone(hb, Basis(skel_right, _cloth_pitch * 0.25) * Basis(skel_fwd, _cloth_roll * 0.25))

func _sample_clip_overlay(clip_name: String, time_sec: float, weight: float, loop: bool) -> void:
	if weight <= 0.001 or not _clip_tracks.has(clip_name):
		return
	var entries: Array = _clip_tracks[clip_name] as Array
	for item_v: Variant in entries:
		var item: Dictionary = item_v as Dictionary
		var b_idx: int = int(item["bone"])
		var anim: Animation = item["anim"] as Animation
		var t_idx: int = int(item["track"])
		var sample_t: float = fposmod(time_sec, maxf(anim.length, 0.01)) if loop else clampf(time_sec, 0.0, anim.length)
		var q_clip: Quaternion = (anim.rotation_track_interpolate(t_idx, sample_t) as Quaternion).normalized()
		var q_cur: Quaternion = _skeleton.get_bone_pose_rotation(b_idx).normalized()
		if q_cur.dot(q_clip) < 0.0:
			q_clip = -q_clip
		_skeleton.set_bone_pose_rotation(b_idx, q_cur.slerp(q_clip, clampf(weight, 0.0, 1.0)).normalized())

func _envelope(t: float, dur: float, fade_in: float, fade_out: float) -> float:
	if t <= 0.0 or t >= dur:
		return 0.0
	var w_in: float = clampf(t / maxf(0.005, fade_in), 0.0, 1.0)
	var w_out: float = clampf((dur - t) / maxf(0.005, fade_out), 0.0, 1.0)
	return minf(w_in, w_out)

func _rotate_bone(bone_idx: int, rot_skel: Basis) -> void:
	if bone_idx < 0:
		return
	var cur_local: Basis = Basis(_skeleton.get_bone_pose_rotation(bone_idx)).orthonormalized()
	var cur_global: Basis = _skeleton.get_bone_global_pose(bone_idx).basis.orthonormalized()
	var delta_local: Basis = cur_global.inverse() * rot_skel * cur_global
	var new_local: Basis = (cur_local * delta_local).orthonormalized()
	_skeleton.set_bone_pose_rotation(bone_idx, new_local.get_rotation_quaternion().normalized())
