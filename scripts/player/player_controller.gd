class_name PlayerController
extends CharacterBody3D

enum State { NORMAL, SLIDING, MANTLING }

const ANIM_GROUNDED: int = 1
const ANIM_CROUCH_HELD: int = 2
const ANIM_DASHING: int = 4
const ANIM_DASH_PHASE: int = 8
const ANIM_FLOATING: int = 16
const ANIM_MOVE_INPUT: int = 32
const MELEE_SPEED_REFERENCE: float = 9.6
const BASE_RUN_CYCLE_RATE: float = 0.75
# Key times within each existing jump clip, in hero roster order.
const JUMP_MARKS: Array[Vector3] = [Vector3(0.24, 0.48, 0.80), Vector3(0.24, 0.48, 0.80), Vector3(0.24, 0.48, 0.80)]

@export_group("Sync State")
@export var state: int = State.NORMAL
@export var hero_id: int = 1 # 0=Vanguard (Tank), 1=Phantom (DPS), 2=Aegis (Healer)
@export var is_blocking: bool = false
@export var overshield: float = 0.0
@export var hp: float = 105.0
@export var is_enraged: bool = false
@export var is_smoke_mode: bool = false
@export var is_wraith_smoke: bool = false
@export var snare_speed_mult: float = 0.45
var snare_time: float = 0.0
var silence_time: float = 0.0
@export var is_bullet_tempest: bool = false
@export var is_overdrive: bool = false
@export var kinetic_stacks: int = 0
# Presentation only: measured horizontal speed, vertical speed, and ground/crouch flags.
@export var hero_motion_sample: Vector3 = Vector3(0.0, 0.0, float(ANIM_GROUNDED))
@export var smoke_meter: float = 3.0

@export_group("Core Movement")
@export var run_speed: float = 7.2
@export var dash_speed: float = 14.5
@export var dash_duration: float = 0.20
@export var ground_accel: float = 15.5
@export var ground_decel: float = 13.0
@export var counter_strafe_accel_mult: float = 2.25
@export var overspeed_decay: float = 4.2
@export var air_accel: float = 14.0
@export var jump_velocity: float = 8.8
@export var double_jump_velocity: float = 8.2
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12
@export var max_step_height: float = 0.58
@export var mouse_sensitivity: float = 0.0022

@export_group("3-Bar Stamina (Deadlock)")
@export var max_stamina_bars: float = 3.0
@export var stamina_regen_delay: float = 0.6
@export var stamina_regen_rate: float = 0.62
@export var dash_stamina_cost: float = 1.0
@export var double_jump_stamina_cost: float = 1.0
@export var allow_wall_jump: bool = true
@export var allow_wall_mantle: bool = true

@export_group("Slide & Slide-Jump")
@export var slide_min_speed: float = 3.8
@export var slide_exit_speed: float = 3.0
@export var slide_burst_speed: float = 12.2
@export var slide_cooldown: float = 0.55
@export var slide_friction: float = 2.6
@export var slide_slope_accel: float = 20.0
@export var slide_steer_accel: float = 10.0
@export var slide_max_speed: float = 18.0
@export var slide_jump_boost: float = 1.15
@export var slide_entry_blend_time: float = 0.11
@export var air_slide_landing_bonus: float = 0.18

@export_group("Controlled Wall-Jump")
@export var wall_jump_up_velocity: float = 8.6
@export var wall_min_push_off: float = 3.4
@export var wall_jump_steer_speed: float = 8.0
@export var wall_jump_damp: float = 0.85
@export var wall_jump_max_speed: float = 8.0
@export var wall_coyote_time: float = 0.16
@export var wall_jump_keep_momentum: float = 0.7
@export var wall_jump_same_wall_lockout: float = 0.35
@export var wall_jump_weight_influence: float = 0.5
@export var wall_jump_fov_pulse: float = 4.0
@export var wall_jump_stamina_cost: float = 0.0

@export_group("Two-Phase Mantle")
@export var mantle_lift_time: float = 0.22
@export var mantle_pull_time: float = 0.18
@export var mantle_min_height: float = 0.20
@export var mantle_max_height: float = 2.40
@export var mantle_forward_offset: float = 0.22
@export var mantle_exit_speed: float = 4.6

@export_group("Combat & Defense (Step 1)")
@export var melee_cd: float = 1.8
@export var melee_lunge_distance: float = 3.5
@export var melee_range: float = 3.0
@export var melee_arc_deg: float = 60.0
@export var melee_dmg: float = 48.0
@export var parry_window: float = 0.45
@export var parry_stagger_sec: float = 0.8
@export var parry_success_cd: float = 0.10
@export var parry_whiff_cd: float = 3.5

@export_group("Tank Shield & Bash")
@export var shield_meter_max: float = 500.0
@export var block_arc_deg: float = 120.0
@export var shield_regen_rate: float = 60.0
@export var shield_regen_delay: float = 2.0
@export var shield_break_lockout: float = 4.0
@export var bash_min_radius: float = 2.5
@export var bash_max_radius: float = 8.0
@export var bash_min_dmg: float = 40.0
@export var bash_max_dmg: float = 110.0

@export_group("Tank Passive & Abilities")
@export var kinetic_threat_gain: float = 25.0
@export var kinetic_speed_per_stack: float = 0.05
@export var kinetic_max_stacks: int = 10
@export var kinetic_hold_time: float = 4.0
@export var kinetic_decay_interval: float = 1.0
@export var bulldozer_cd: float = 10.0
@export var bulldozer_speed_mult: float = 1.8
@export var bulldozer_duration: float = 1.5
@export var bulldozer_steer_rate: float = 1.8
@export var bulldozer_carry_dist: float = 2.0
@export var shield_slam_cd: float = 12.0
@export var shield_slam_windup: float = 0.3
@export var shield_slam_hop_vel: float = 4.6
@export var shield_slam_range: float = 8.5
@export var shield_slam_arc_deg: float = 75.0
@export var shield_slam_dmg: float = 85.0
@export var shield_slam_stun_sec: float = 2.0
@export var enraged_cd: float = 25.0
@export var enraged_duration: float = 8.0
@export var enraged_overshield_pct: float = 0.40
@export var enraged_bash_cd_mult: float = 0.5

@export_group("Healer Stance & Abilities")
@export var ground_dash_cd: float = 0.60
@export var healer_air_dash_burst: float = 8.0
@export var healer_air_dash_stamina_pct: float = 0.35
@export var smoke_meter_max: float = 3.0
@export var smoke_recharge_time: float = 1.5
@export var forest_flight_speed: float = 9.6
@export var smoke_flight_up_accel: float = 18.0
@export var smoke_flight_max_vy: float = 7.5
@export var combat_hover_window: float = 0.8
@export var vine_mend_cd: float = 9.0
@export var vine_mend_radius: float = 5.5
@export var vine_mend_heal_pct: float = 0.15
@export var living_wall_cd: float = 12.0
@export var living_wall_width: float = 6.0
@export var living_wall_height: float = 3.5
@export var living_wall_hp: float = 600.0
@export var living_wall_duration: float = 8.0
@export var updraft_dash_cd: float = 7.0
@export var updraft_velocity_y: float = 15.0
@export var smoke_form_cd: float = 24.0
@export var smoke_form_duration: float = 14.0
@export var smoke_hover_height: float = 0.4
@export var smoke_speed_bonus: float = 0.35
@export var smoke_dash_cd_reduction: float = 0.40
@export var phantom_slice_cd: float = 6.0
@export var phantom_blade_speed: float = 30.0
@export var phantom_blade_range: float = 16.0
@export var phantom_blade_width: float = 2.8
@export var phantom_slice_dmg: float = 55.0
@export var phantom_slice_dot_dps: float = 15.0
@export var phantom_slice_dot_dur: float = 4.0
@export var suffocating_fog_cd: float = 10.0
@export var suffocating_fog_radius: float = 7.0
@export var suffocating_fog_duration: float = 6.0
@export var suffocating_fog_delay: float = 1.5
@export var suffocating_fog_dps: float = 35.0
@export var venom_overdrive_cd: float = 10.0
@export var venom_overdrive_duration: float = 6.0
@export var venom_fire_rate_bonus: float = 0.40
@export var venom_proj_speed_bonus: float = 0.50
@export var venom_dot_dps: float = 10.0
@export var venom_dot_duration: float = 3.0

@export_group("DPS Passive & Abilities")
@export var dual_crossbow_shots_per_sec: float = 10.0
@export var dual_crossbow_proj_speed: float = 55.0
@export var phase_blink_max_charges: int = 3
@export var phase_blink_recharge: float = 4.0
@export var phase_blink_distance: float = 9.0
@export var wraith_smoke_cd: float = 11.0
@export var wraith_smoke_duration: float = 4.5
@export var wraith_smoke_speed_bonus: float = 0.25
@export var corruption_debuff_duration: float = 6.0
@export var momentum_meter_max: float = 100.0
@export var momentum_per_kill: float = 20.0
@export var momentum_per_boss_milestone: float = 15.0
@export var overdrive_duration: float = 8.0
@export var overdrive_speed_bonus: float = 0.30
@export var overdrive_slide_friction_mult: float = 0.50
@export var bullet_tempest_cd: float = 24.0
@export var bullet_tempest_duration: float = 4.5
@export var bullet_tempest_move_mult: float = 0.50
@export var bullet_tempest_range: float = 10.0
@export var bullet_tempest_fire_interval: float = 0.09
@export var bullet_tempest_evasion: float = 0.65
@export var bullet_tempest_corruption_chance: float = 0.25

@export_group("Camera Feel")
@export var base_fov: float = 80.0
@export var fast_fov: float = 91.0

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var visual_root: Node3D = $VisualRoot
@onready var block_barrier: MeshInstance3D = $BlockBarrier
@onready var parry_aura: MeshInstance3D = $ParryAura
@onready var exhaust_flame: MeshInstance3D = $ExhaustFlame
@onready var bulldozer_hitbox: Area3D = $BulldozerHitbox
@onready var wraith_overlap_area: Area3D = $WraithOverlapArea
@onready var head: Node3D = $Head
@onready var camera_arm: SpringArm3D = $Head/CameraArm
@onready var camera: Camera3D = $Head/CameraArm/Camera3D
@onready var waist_ray: RayCast3D = $WaistRay
@onready var wall_ray: RayCast3D = $WallRay
@onready var ledge_ray: RayCast3D = $LedgeRay

@onready var hud: CanvasLayer = $PlayerHud
@onready var parry_flash: ColorRect = $PlayerHud/ParryFlash
@onready var hero_badge: Label = $PlayerHud/TopBar/HBox/HeroBadge
@onready var state_label: Label = $PlayerHud/TopBar/HBox/StateLabel
@onready var speed_label: Label = $PlayerHud/TopBar/HBox/SpeedLabel
@onready var peer_label: Label = $PlayerHud/TopBar/HBox/PeerLabel
@onready var hitmarker: Control = $PlayerHud/ReticleAnchor/Hitmarker
@onready var hitmarker_tl: ColorRect = $PlayerHud/ReticleAnchor/Hitmarker/TL
@onready var hitmarker_tr: ColorRect = $PlayerHud/ReticleAnchor/Hitmarker/TR
@onready var hitmarker_bl: ColorRect = $PlayerHud/ReticleAnchor/Hitmarker/BL
@onready var hitmarker_br: ColorRect = $PlayerHud/ReticleAnchor/Hitmarker/BR
@onready var callout_panel: PanelContainer = $PlayerHud/ReticleAnchor/CalloutPanel
@onready var callout_label: Label = $PlayerHud/ReticleAnchor/CalloutPanel/CalloutLabel
@onready var stamina_bar_1: ProgressBar = $PlayerHud/ReticleAnchor/DeadlockStamina/StaminaRow/Bar1
@onready var stamina_bar_2: ProgressBar = $PlayerHud/ReticleAnchor/DeadlockStamina/StaminaRow/Bar2
@onready var stamina_bar_3: ProgressBar = $PlayerHud/ReticleAnchor/DeadlockStamina/StaminaRow/Bar3
@onready var stamina_hint: Label = $PlayerHud/ReticleAnchor/DeadlockStamina/StaminaHint
@onready var overshield_label: Label = $PlayerHud/BottomLeft/VBox/OvershieldLabel
@onready var overshield_bar: ProgressBar = $PlayerHud/BottomLeft/VBox/OvershieldBar
@onready var hp_label: Label = $PlayerHud/BottomLeft/VBox/HpLabel
@onready var hp_bar: ProgressBar = $PlayerHud/BottomLeft/VBox/HpBar
@onready var kinetic_label: Label = $PlayerHud/BottomLeft/VBox/KineticLabel
@onready var smoke_label: Label = $PlayerHud/BottomLeft/VBox/SmokeLabel
@onready var smoke_bar: ProgressBar = $PlayerHud/BottomLeft/VBox/SmokeBar
@onready var momentum_label: Label = $PlayerHud/BottomLeft/VBox/MomentumLabel
@onready var momentum_bar: ProgressBar = $PlayerHud/BottomLeft/VBox/MomentumBar
@onready var melee_label: Label = $PlayerHud/BottomLeft/VBox/MeleeLabel
@onready var defense_label: Label = $PlayerHud/BottomLeft/VBox/DefenseLabel
@onready var shield_bar: ProgressBar = $PlayerHud/BottomLeft/VBox/ShieldBar
@onready var ab1_label: Label = $PlayerHud/BottomLeft/VBox/AbilityRow/Ab1Label
@onready var ab2_label: Label = $PlayerHud/BottomLeft/VBox/AbilityRow/Ab2Label
@onready var ab3_label: Label = $PlayerHud/BottomLeft/VBox/AbilityRow/Ab3Label
@onready var ult_label: Label = $PlayerHud/BottomLeft/VBox/AbilityRow/UltLabel
@onready var weapon_label: Label = $PlayerHud/BottomRight/VBox/WeaponLabel
@onready var ammo_label: Label = $PlayerHud/BottomRight/VBox/AmmoLabel

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 20.0) as float
var hero: Dictionary = {}
var max_hp: float = 105.0
var ammo: int = 36
var max_ammo: int = 36
var reloading: bool = false
var reload_left: float = 0.0
var shot_cd: float = 0.0

var overshield_time_left: float = 0.0
var overshield_max_display: float = 100.0
var is_shield_slamming: bool = false
var is_bulldozer_charging: bool = false

# Procedural dungeon run boons (reset cleanly on run end / gym reset)
var run_dmg_mult: float = 1.0
var run_speed_mult: float = 1.0
var run_bonus_hp: float = 0.0
var run_bonus_stamina: float = 0.0

var _kinetic_hold_left: float = 0.0
var _kinetic_decay_left: float = 0.0
var _bulldozer_left: float = 0.0
var _bulldozer_dir: Vector3 = Vector3.FORWARD
var _bulldozer_cd_left: float = 0.0
var _server_bulldozer_cd_left: float = 0.0
var _shield_slam_windup_left: float = 0.0
var _shield_slam_cd_left: float = 0.0
var _server_shield_slam_cd_left: float = 0.0
var _enraged_left: float = 0.0
var _enraged_cd_left: float = 0.0
var _server_enraged_cd_left: float = 0.0
var _exhaust_mat: StandardMaterial3D = null

var time_since_last_damage_dealt: float = 10.0
var is_combat_hovering: bool = false
var is_phantom_slicing: bool = false
var venom_overdrive_left: float = 0.0
var _dash_cd_left: float = 0.0
var _smoke_mode_left: float = 0.0
var _smoke_form_cd_left: float = 0.0
var _server_smoke_form_cd_left: float = 0.0
var _vine_mend_cd_left: float = 0.0
var _living_wall_cd_left: float = 0.0
var _updraft_cd_left: float = 0.0
var _phantom_slice_cd_left: float = 0.0
var _suffocating_fog_cd_left: float = 0.0
var _venom_overdrive_cd_left: float = 0.0
var _phantom_left: float = 0.0
var _phantom_dir: Vector3 = Vector3.FORWARD
var _phantom_hit_ids: Dictionary = {}
var _entity_seq: int = 0

var momentum_meter: float = 0.0
var phase_blink_charges: int = 3
var _phase_blink_recharge_left: float = 0.0
var _wraith_smoke_left: float = 0.0
var _wraith_smoke_cd_left: float = 0.0
var _server_wraith_smoke_cd_left: float = 0.0
var _wraith_corrupted_ids: Dictionary = {}
var _overdrive_left: float = 0.0
var _bullet_tempest_left: float = 0.0
var _bullet_tempest_cd_left: float = 0.0
var _server_bullet_tempest_cd_left: float = 0.0
var _tempest_fire_accum: float = 0.0
var _tempest_spin_angle: float = 0.0
var _tempest_target_cursor: int = 0
var _left_crossbow_next: bool = true
var _visual_meshes: Array[MeshInstance3D] = []
var _shown_wraith_transparency: bool = false

var stamina_bars: float = 3.0
var _stamina_delay_timer: float = 0.0
var _stamina_fail_flash: float = 0.0
var _head_pitch: float = -0.10
var _mantle_tween: Tween = null
var _mantle_vault_dip: float = 0.0
var _dash_timer: float = 0.0
var _dash_elapsed: float = 0.0
var _dash_jump_grace: float = 0.0
var _dash_was_ground: bool = false
var _dash_jump_ready: bool = false
var _dash_pose_active: bool = false
var _dash_pose_phase: int = 0
var _shown_dash_phase: int = 0
var _slide_cd_timer: float = 0.0
var _slide_entry_left: float = 0.0
var _slide_burst_goal: float = 0.0
var _slide_dir: Vector3 = Vector3.FORWARD
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _wall_coyote_timer: float = 0.0
var _last_wall_normal: Vector3 = Vector3.ZERO
var _last_wall_jump_normal: Vector3 = Vector3.ZERO
var _wall_jump_lockout_left: float = 0.0
var _double_jump_used: bool = false
var _was_on_floor: bool = false
var _was_on_floor_prev: bool = false
var _prev_air_vy: float = 0.0
var _land_dip: float = 0.0
var _visual_land_offset: float = 0.0
var _step_visual_offset: float = 0.0

var melee_cd_left: float = 0.0
var _server_melee_cd_left: float = 0.0
var parry_window_left: float = 0.0
var _server_parry_left: float = 0.0
var parry_cd_left: float = 0.0
var _server_parry_cd_left: float = 0.0
var shield_meter: float = 500.0
var block_regen_delay_left: float = 0.0
var block_lockout_left: float = 0.0

var _hitstop_left: float = 0.0
var _shake_amt: float = 0.0
var _recoil_pitch: float = 0.0
var _fov_pulse: float = 0.0
var _hitmarker_timer: float = 0.0
var _crit_hitmarker_timer: float = 0.0
var _parry_flash_timer: float = 0.0
var _callout_timer: float = 0.0
var _last_callout: String = ""

var _loaded_hero_id: int = -1
var _anim_player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _tank_gear: TankGear = TankGear.new()
var _bone_spine_01: int = -1
var _bone_spine_02: int = -1
var _bone_neck: int = -1
var _bone_head: int = -1
var _block_overlay_bones: Array[int] = []
var _block_overlay_rots: Array[Quaternion] = []
var _block_upper_blend: float = 0.0
var _pre_aim_bones: Array[int] = []
var _pre_aim_rots: Array[Quaternion] = []
var _local_wish_dir: Vector3 = Vector3.ZERO
var _mouse_turn_impulse: float = 0.0
var _smoothed_mouse_turn: float = 0.0
var _smoothed_aim_yaw: float = 0.0
var _smoothed_aim_pitch: float = -0.10
var _active_anim: String = ""
var _anim_ground_speed: float = 0.0
var _anim_launch_speed: float = 8.8
var _anim_prev_vy: float = 0.0
var _anim_air_frac: float = 0.25
var _anim_backpedaling: bool = false
var _anim_strafe_mode: int = 0 # 0=fwd, 1=strafe_L, 2=strafe_R, 3=run_back
var _cached_local_vel: Vector3 = Vector3.ZERO
var _anim_rig: DeadlockAnimRig = DeadlockAnimRig.new()
var _float_phase: float = 0.0
var _prev_visual_pos: Vector3 = Vector3.ZERO
var _has_prev_visual_pos: bool = false
var _spawn_pos: Vector3 = Vector3(0.0, 0.2, 6.0)
var _bar_styles_full: Array[StyleBoxFlat] = []
var _bar_styles_bg: Array[StyleBoxFlat] = []

func _enter_tree() -> void:
	var peer_id: int = name.to_int()
	if peer_id > 0:
		set_multiplayer_authority(peer_id)

func _ready() -> void:
	add_to_group("player")
	_spawn_pos = position
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.45
	stamina_bars = max_stamina_bars
	camera_arm.add_excluded_object(get_rid())
	_setup_fx_materials()
	select_hero(hero_id)

	if not is_multiplayer_authority():
		camera.current = false
		hud.visible = false
		waist_ray.enabled = false
		wall_ray.enabled = false
		ledge_ray.enabled = false
		return

	camera.current = true
	camera.fov = base_fov
	head.rotation.x = _head_pitch
	hud.visible = true
	waist_ray.enabled = true
	wall_ray.enabled = true
	ledge_ray.enabled = true
	_setup_deadlock_stamina_styles()
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_update_hud()

func _is_server_or_solo() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()

func _setup_fx_materials() -> void:
	var b_mat: StandardMaterial3D = StandardMaterial3D.new()
	b_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	b_mat.albedo_color = Color(0.32, 0.85, 1.0, 0.38)
	b_mat.emission_enabled = true
	b_mat.emission = Color(0.32, 0.85, 1.0)
	b_mat.emission_energy_multiplier = 1.4
	block_barrier.material_override = b_mat

	var p_mat: StandardMaterial3D = StandardMaterial3D.new()
	p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p_mat.albedo_color = Color(1.0, 0.86, 0.25, 0.80)
	p_mat.emission_enabled = true
	p_mat.emission = Color(1.0, 0.86, 0.25)
	p_mat.emission_energy_multiplier = 2.0
	parry_aura.material_override = p_mat

	_exhaust_mat = StandardMaterial3D.new()
	_exhaust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_exhaust_mat.albedo_color = Color(1.0, 0.48, 0.14, 0.88)
	_exhaust_mat.emission_enabled = true
	_exhaust_mat.emission = Color(1.0, 0.48, 0.14)
	_exhaust_mat.emission_energy_multiplier = 2.2
	exhaust_flame.material_override = _exhaust_mat

func _setup_deadlock_stamina_styles() -> void:
	var bars: Array[ProgressBar] = [stamina_bar_1, stamina_bar_2, stamina_bar_3]
	_bar_styles_full.clear()
	_bar_styles_bg.clear()
	for bar: ProgressBar in bars:
		var bg: StyleBoxFlat = StyleBoxFlat.new()
		bg.bg_color = Color(0.08, 0.11, 0.16, 0.85)
		bg.border_color = Color(0.22, 0.32, 0.45, 0.95)
		bg.set_border_width_all(1)
		bg.set_corner_radius_all(3)
		bg.skew = Vector2(0.22, 0.0)

		var fg: StyleBoxFlat = StyleBoxFlat.new()
		fg.bg_color = Color(0.20, 0.88, 1.0, 0.96)
		fg.set_corner_radius_all(3)
		fg.skew = Vector2(0.22, 0.0)

		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fg)
		_bar_styles_bg.append(bg)
		_bar_styles_full.append(fg)

func select_hero(new_id: int) -> void:
	hero_id = clampi(new_id, 0, HeroRoster.HEROES.size() - 1)
	hero = HeroRoster.get_hero(hero_id)
	max_hp = float(hero["hp"]) + run_bonus_hp
	hp = max_hp
	max_ammo = int(hero["mag"])
	ammo = max_ammo
	reloading = false
	reload_left = 0.0
	is_blocking = false
	parry_window_left = 0.0
	_hitstop_left = 0.0
	shield_meter = shield_meter_max
	block_lockout_left = 0.0
	_reset_tank_state()
	_rebuild_hero_model()
	_trigger_callout("HERO: %s [%s]" % [str(hero["name"]), str(hero["role"])])

func _reset_tank_state() -> void:
	kinetic_stacks = 0
	_kinetic_hold_left = 0.0
	_kinetic_decay_left = 0.0
	is_enraged = false
	_enraged_left = 0.0
	is_bulldozer_charging = false
	_bulldozer_left = 0.0
	is_shield_slamming = false
	_shield_slam_windup_left = 0.0
	_bulldozer_cd_left = 0.0
	_server_bulldozer_cd_left = 0.0
	_shield_slam_cd_left = 0.0
	_server_shield_slam_cd_left = 0.0
	_enraged_cd_left = 0.0
	_server_enraged_cd_left = 0.0
	_reset_healer_state()

func _reset_healer_state() -> void:
	smoke_meter = smoke_meter_max
	is_smoke_mode = false
	_smoke_mode_left = 0.0
	_smoke_form_cd_left = 0.0
	_server_smoke_form_cd_left = 0.0
	_vine_mend_cd_left = 0.0
	_living_wall_cd_left = 0.0
	_updraft_cd_left = 0.0
	_phantom_slice_cd_left = 0.0
	_suffocating_fog_cd_left = 0.0
	_venom_overdrive_cd_left = 0.0
	venom_overdrive_left = 0.0
	is_phantom_slicing = false
	_phantom_left = 0.0
	_phantom_hit_ids.clear()
	is_combat_hovering = false
	time_since_last_damage_dealt = 10.0
	_dash_cd_left = 0.0
	collision_layer = 2
	collision_mask = 5
	floor_snap_length = 0.45
	_reset_dps_state()

func _reset_dps_state() -> void:
	phase_blink_charges = phase_blink_max_charges
	_phase_blink_recharge_left = 0.0
	is_wraith_smoke = false
	_wraith_smoke_left = 0.0
	_wraith_smoke_cd_left = 0.0
	_server_wraith_smoke_cd_left = 0.0
	_wraith_corrupted_ids.clear()
	momentum_meter = 0.0
	is_overdrive = false
	_overdrive_left = 0.0
	is_bullet_tempest = false
	_bullet_tempest_left = 0.0
	_bullet_tempest_cd_left = 0.0
	_server_bullet_tempest_cd_left = 0.0
	_tempest_fire_accum = 0.0
	_tempest_spin_angle = 0.0
	_tempest_target_cursor = 0
	_left_crossbow_next = true
	collision_mask = 5
	_apply_wraith_visual_transparency(false)

func _collect_mesh_instances(node: Node, out_list: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out_list.append(node as MeshInstance3D)
	for ch: Node in node.get_children():
		_collect_mesh_instances(ch, out_list)

func _apply_wraith_visual_transparency(active: bool) -> void:
	_shown_wraith_transparency = active
	var alpha_t: float = 0.62 if active else 0.0
	for mi: MeshInstance3D in _visual_meshes:
		if mi != null and is_instance_valid(mi):
			mi.transparency = alpha_t

func _rebuild_hero_model() -> void:
	_loaded_hero_id = hero_id
	_anim_player = null
	_skeleton = null
	_bone_spine_01 = -1
	_bone_spine_02 = -1
	_bone_neck = -1
	_bone_head = -1
	_block_overlay_bones.clear()
	_block_overlay_rots.clear()
	_block_upper_blend = 0.0
	_pre_aim_bones.clear()
	_pre_aim_rots.clear()
	_visual_meshes.clear()
	_shown_wraith_transparency = false
	_active_anim = ""
	_anim_ground_speed = 0.0
	hero = HeroRoster.get_hero(hero_id)
	max_hp = float(hero["hp"])
	for child: Node in visual_root.get_children():
		visual_root.remove_child(child)
		child.queue_free()

	var glb_path: String = str(hero["glb"])
	var model_scale: float = float(hero.get("model_scale", 1.0))
	if ResourceLoader.exists(glb_path):
		var packed: PackedScene = load(glb_path) as PackedScene
		if packed != null:
			var inst: Node3D = packed.instantiate() as Node3D
			if inst != null:
				inst.rotation.y = PI
				inst.scale = Vector3.ONE * model_scale
				visual_root.add_child(inst)
				_collect_mesh_instances(inst, _visual_meshes)
				_skeleton = _find_skeleton(inst)
				if _skeleton != null:
					_bone_spine_01 = _skeleton.find_bone("spine_01")
					_bone_spine_02 = _skeleton.find_bone("spine_02")
					_bone_neck = _skeleton.find_bone("neck")
					_bone_head = _skeleton.find_bone("head")
				_anim_player = _find_animation_player(inst)
				if _anim_player != null:
					_anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
					_sanitize_hero_animations(_anim_player)
					for loop_clip: String in ["idle", "walk", "run", "strafe_L", "strafe_R", "run_back", "aim_ready", "slide", "crouch", "crouch_walk", "fly", "heavy_block", "charge", "tempest"]:
						if _anim_player.has_animation(loop_clip):
							var anim_res: Animation = _anim_player.get_animation(loop_clip)
							if anim_res != null:
								anim_res.loop_mode = Animation.LOOP_LINEAR
					_cache_block_upper_body_pose()
				_anim_rig.bind(_skeleton, _anim_player, hero_id)
				_tank_gear.detach()
				if hero_id == 0 and _skeleton != null:
					_tank_gear.attach(_skeleton, self)
				return

	var mi: MeshInstance3D = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.4
	cap.height = 1.8
	mi.mesh = cap
	mi.position = Vector3(0.0, 0.9, 0.0)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = hero["color"] as Color
	mi.material_override = mat
	visual_root.add_child(mi)
	_visual_meshes.append(mi)

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for ch: Node in node.get_children():
		var found: Skeleton3D = _find_skeleton(ch)
		if found != null:
			return found
	return null

func _cache_block_upper_body_pose() -> void:
	if _skeleton == null or _anim_player == null or not _anim_player.has_animation("heavy_block"):
		return
	var anim: Animation = _anim_player.get_animation("heavy_block")
	if anim == null:
		return
	var arm_names: Array[String] = ["clavicle_L", "upperarm_L", "lowerarm_L", "hand_L", "clavicle_R", "upperarm_R", "lowerarm_R", "hand_R"]
	for t_idx: int in range(anim.get_track_count()):
		if anim.track_get_type(t_idx) != Animation.TYPE_ROTATION_3D or anim.track_get_key_count(t_idx) < 1:
			continue
		var t_path: NodePath = anim.track_get_path(t_idx)
		var bone_name: String = String(t_path.get_concatenated_subnames())
		if bone_name in arm_names:
			var b_idx: int = _skeleton.find_bone(bone_name)
			if b_idx >= 0:
				_block_overlay_bones.append(b_idx)
				_block_overlay_rots.append((anim.track_get_key_value(t_idx, 0) as Quaternion).normalized())

func _sanitize_hero_animations(ap: AnimationPlayer) -> void:
	for anim_name: String in ap.get_animation_list():
		var anim: Animation = ap.get_animation(anim_name)
		if anim == null:
			continue
		for t_idx: int in range(anim.get_track_count()):
			if anim.track_get_type(t_idx) != Animation.TYPE_ROTATION_3D:
				continue
			var k_count: int = anim.track_get_key_count(t_idx)
			if k_count < 2:
				continue
			var prev_q: Quaternion = (anim.track_get_key_value(t_idx, 0) as Quaternion).normalized()
			anim.track_set_key_value(t_idx, 0, prev_q)
			for k: int in range(1, k_count):
				var cur_q: Quaternion = (anim.track_get_key_value(t_idx, k) as Quaternion).normalized()
				if prev_q.dot(cur_q) < 0.0:
					cur_q = -cur_q
				anim.track_set_key_value(t_idx, k, cur_q)
				prev_q = cur_q
	# Fallback: synthesize a breathing idle clip if a future raw Meshy GLB lacks "idle"
	if not ap.has_animation("idle") and ap.has_animation("walk"):
		var walk_anim: Animation = ap.get_animation("walk")
		var lib: AnimationLibrary = ap.get_animation_library("")
		if walk_anim != null and lib != null:
			var synth: Animation = Animation.new()
			synth.length = 2.2
			synth.loop_mode = Animation.LOOP_LINEAR
			for t_idx: int in range(walk_anim.get_track_count()):
				var t_type: Animation.TrackType = walk_anim.track_get_type(t_idx)
				if t_type != Animation.TYPE_POSITION_3D and t_type != Animation.TYPE_ROTATION_3D:
					continue
				var nt: int = synth.add_track(t_type)
				synth.track_set_path(nt, walk_anim.track_get_path(t_idx))
				var val: Variant = walk_anim.track_get_key_value(t_idx, 0)
				synth.track_insert_key(nt, 0.0, val)
				synth.track_insert_key(nt, synth.length, val)
			lib.add_animation("idle", synth)

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch: Node in node.get_children():
		var found: AnimationPlayer = _find_animation_player(ch)
		if found != null:
			return found
	return null

func _reset_gym_state() -> void:
	if _mantle_tween != null and _mantle_tween.is_running():
		_mantle_tween.kill()
	_mantle_tween = null
	_mantle_vault_dip = 0.0
	if collision_shape != null:
		collision_shape.disabled = false
	position = _spawn_pos
	velocity = Vector3.ZERO
	state = State.NORMAL
	_dash_timer = 0.0
	_dash_elapsed = 0.0
	_dash_jump_grace = 0.0
	_dash_was_ground = false
	_dash_jump_ready = false
	_dash_pose_active = false
	_slide_entry_left = 0.0
	_visual_land_offset = 0.0
	_has_prev_visual_pos = false
	_anim_air_frac = 0.25
	_anim_backpedaling = false
	_local_wish_dir = Vector3.ZERO
	_mouse_turn_impulse = 0.0
	_smoothed_mouse_turn = 0.0
	_smoothed_aim_yaw = 0.0
	_smoothed_aim_pitch = _head_pitch
	_block_upper_blend = 0.0
	hp = max_hp
	overshield = 0.0
	overshield_time_left = 0.0
	stamina_bars = max_stamina_bars
	ammo = max_ammo
	reloading = false
	melee_cd_left = 0.0
	_server_melee_cd_left = 0.0
	parry_window_left = 0.0
	_server_parry_left = 0.0
	parry_cd_left = 0.0
	_server_parry_cd_left = 0.0
	is_blocking = false
	shield_meter = shield_meter_max
	block_lockout_left = 0.0
	_reset_tank_state()
	hero_motion_sample = Vector3(0.0, 0.0, float(ANIM_GROUNDED))
	_active_anim = ""
	_anim_ground_speed = 0.0
	_trigger_callout("GYM RESET")

## Green Resin Snare (Mountain 2): disables jump/dash and slows movement. Server tells the owning peer.
@rpc("any_peer", "call_local", "reliable")
func apply_snare(seconds: float) -> void:
	var sender: int = multiplayer.get_remote_sender_id() if multiplayer.has_multiplayer_peer() else 0
	if sender != 0 and sender != 1:
		return
	snare_time = maxf(snare_time, seconds)

## Null-Belfry Silence (Mountain 3): disables hero abilities & dashes while leaving WASD, jump, primary, melee & parry/block active.
@rpc("any_peer", "call_local", "reliable")
func apply_silence(seconds: float) -> void:
	var sender: int = multiplayer.get_remote_sender_id() if multiplayer.has_multiplayer_peer() else 0
	if sender != 0 and sender != 1:
		return
	if silence_time <= 0.05 and seconds > 0.1:
		_trigger_callout("SILENCED!")
	silence_time = maxf(silence_time, seconds)

func apply_bounce_impulse(impulse: Vector3) -> void:
	if state == State.MANTLING:
		return
	state = State.NORMAL
	_double_jump_used = false
	if absf(impulse.x) > 0.1 or absf(impulse.z) > 0.1:
		velocity = impulse
	else:
		velocity.y = maxf(velocity.y, impulse.y)
	_fov_pulse = maxf(_fov_pulse, 5.0)
	_trigger_callout("BOUNCE PAD!")

func grant_overshield(amount: float, duration: float) -> void:
	if not _is_server_or_solo():
		return
	overshield = maxf(overshield, amount)
	overshield_time_left = maxf(overshield_time_left, duration)
	overshield_max_display = maxf(overshield_max_display, overshield)
	if is_multiplayer_authority():
		_trigger_callout("OVERSHIELD +%d" % roundi(amount))
	elif multiplayer.has_multiplayer_peer() and get_multiplayer_authority() in multiplayer.get_peers():
		_client_callout_rpc.rpc_id(get_multiplayer_authority(), "OVERSHIELD +%d" % roundi(amount))

func apply_percent_heal(pct: float, _healer_peer: int = 0) -> void:
	if not _is_server_or_solo() or pct <= 0.0:
		return
	var heal_amt: float = max_hp * pct
	hp = minf(max_hp, hp + heal_amt)
	var msg: String = "VINE MEND +%d HP (%d%%)" % [roundi(heal_amt), roundi(pct * 100.0)]
	if is_multiplayer_authority():
		_trigger_callout(msg)
	elif multiplayer.has_multiplayer_peer() and get_multiplayer_authority() in multiplayer.get_peers():
		_client_callout_rpc.rpc_id(get_multiplayer_authority(), msg)
	VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), Color(0.24, 0.96, 0.52), 0.25, 1.6, 0.24)

## Procedural dungeon Surge Boon application (server-authoritative, synced to owning peer).
func apply_run_boon(kind: String, label_msg: String) -> void:
	if not _is_server_or_solo():
		return
	if multiplayer.has_multiplayer_peer():
		_client_apply_run_boon_rpc.rpc(kind, label_msg)
	else:
		_client_apply_run_boon_rpc(kind, label_msg)

@rpc("any_peer", "call_local", "reliable")
func _client_apply_run_boon_rpc(kind: String, label_msg: String) -> void:
	var sender: int = multiplayer.get_remote_sender_id() if multiplayer.has_multiplayer_peer() else 0
	if sender != 0 and sender != 1:
		return
	match kind:
		"damage":
			run_dmg_mult += 0.20
		"speed_stamina":
			run_speed_mult += 0.12
			run_bonus_stamina += 1.0
			max_stamina_bars = 3.0 + run_bonus_stamina
			stamina_bars = max_stamina_bars
		"plating":
			run_bonus_hp += 40.0
			max_hp = float(hero.get("hp", 105.0)) + run_bonus_hp
			hp = minf(max_hp, hp + 40.0)
		"coolant":
			hp = minf(max_hp, hp + max_hp * 0.65)
			overshield = maxf(overshield, 60.0)
			overshield_time_left = maxf(overshield_time_left, 35.0)
			overshield_max_display = maxf(overshield_max_display, overshield)
		"overcharge":
			run_dmg_mult += 0.15
			run_speed_mult += 0.08
	if is_multiplayer_authority():
		_trigger_callout("SURGE BOON: " + label_msg)
	VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, 1.1, 0.0), Color(0.16, 0.94, 1.0), 0.32, 2.0, 0.28)

func reset_run_boons() -> void:
	if multiplayer.has_multiplayer_peer() and _is_server_or_solo():
		_client_reset_run_boons_rpc.rpc()
	else:
		_client_reset_run_boons_rpc()

@rpc("any_peer", "call_local", "reliable")
func _client_reset_run_boons_rpc() -> void:
	var sender: int = multiplayer.get_remote_sender_id() if multiplayer.has_multiplayer_peer() else 0
	if sender != 0 and sender != 1:
		return
	run_dmg_mult = 1.0
	run_speed_mult = 1.0
	run_bonus_hp = 0.0
	run_bonus_stamina = 0.0
	max_stamina_bars = 3.0
	stamina_bars = minf(stamina_bars, max_stamina_bars)
	max_hp = float(hero.get("hp", 105.0))
	hp = minf(hp, max_hp)
	overshield = 0.0
	overshield_time_left = 0.0
	overshield_max_display = 0.0

func teleport_to_dungeon_point(target_pos: Vector3, face_yaw: float = 0.0) -> void:
	if not _is_server_or_solo():
		return
	if multiplayer.has_multiplayer_peer() and not is_multiplayer_authority():
		var peer: int = get_multiplayer_authority()
		if peer in multiplayer.get_peers():
			_client_teleport_dungeon_rpc.rpc_id(peer, target_pos, face_yaw)
	_client_teleport_dungeon_rpc(target_pos, face_yaw)

@rpc("any_peer", "call_local", "reliable")
func _client_teleport_dungeon_rpc(target_pos: Vector3, face_yaw: float) -> void:
	var sender: int = multiplayer.get_remote_sender_id() if multiplayer.has_multiplayer_peer() else 0
	if sender != 0 and sender != 1:
		return
	if _mantle_tween != null and _mantle_tween.is_running():
		_mantle_tween.kill()
	_mantle_tween = null
	_mantle_vault_dip = 0.0
	if collision_shape != null:
		collision_shape.disabled = false
	global_position = target_pos
	velocity = Vector3.ZERO
	state = State.NORMAL
	_dash_timer = 0.0
	_dash_elapsed = 0.0
	_dash_jump_grace = 0.0
	_dash_was_ground = false
	_dash_jump_ready = false
	rotation.y = face_yaw
	_has_prev_visual_pos = false

func notify_damage_dealt() -> void:
	time_since_last_damage_dealt = 0.0
	if _is_server_or_solo() and not is_multiplayer_authority() and multiplayer.has_multiplayer_peer() and get_multiplayer_authority() in multiplayer.get_peers():
		_client_notify_damage_dealt_rpc.rpc_id(get_multiplayer_authority())

@rpc("authority", "call_remote", "unreliable")
func _client_notify_damage_dealt_rpc() -> void:
	time_since_last_damage_dealt = 0.0

func grant_momentum(amount: float) -> void:
	if not _is_server_or_solo() or hero_id != 1 or amount <= 0.0:
		return
	var prev: float = momentum_meter
	momentum_meter = clampf(momentum_meter + amount, 0.0, momentum_meter_max)
	if is_multiplayer_authority():
		if prev < momentum_meter_max - 0.01 and momentum_meter >= momentum_meter_max - 0.01:
			_trigger_callout("KILLSTREAK OVERDRIVE READY! [PRESS E]")
	elif multiplayer.has_multiplayer_peer() and get_multiplayer_authority() in multiplayer.get_peers():
		_client_sync_momentum_rpc.rpc_id(get_multiplayer_authority(), momentum_meter)

@rpc("any_peer", "call_remote", "reliable")
func _client_sync_momentum_rpc(new_meter: float) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	var prev: float = momentum_meter
	momentum_meter = clampf(new_meter, 0.0, momentum_meter_max)
	if prev < momentum_meter_max - 0.01 and momentum_meter >= momentum_meter_max - 0.01:
		_trigger_callout("KILLSTREAK OVERDRIVE READY! [PRESS E]")

func on_server_enemy_killed(_enemy: Node) -> void:
	if hero_id == 1:
		grant_momentum(momentum_per_kill)

func on_server_boss_milestone(_enemy: Node) -> void:
	if hero_id == 1:
		grant_momentum(momentum_per_boss_milestone)

func _get_hero_gravity() -> float:
	return gravity * float(hero.get("gravity_mult", 1.0))

func _get_hero_jump_velocity() -> float:
	return jump_velocity * float(hero.get("jump_mult", 1.0))

func _process(delta: float) -> void:
	if _loaded_hero_id != hero_id:
		_rebuild_hero_model()

	var wraith_active: bool = (hero_id == 1 and is_wraith_smoke)
	if wraith_active != _shown_wraith_transparency:
		_apply_wraith_visual_transparency(wraith_active)
	var desired_mask: int = 1 if wraith_active else 5
	if collision_mask != desired_mask:
		collision_mask = desired_mask

	_update_visual_rig(delta)

	block_barrier.visible = (is_blocking or is_bulldozer_charging) and not _tank_gear.is_attached()
	parry_aura.visible = parry_window_left > 0.0
	if parry_aura.visible:
		parry_aura.rotate_z(delta * 10.0)

	var dps_aura: bool = (hero_id == 1 and (is_wraith_smoke or is_overdrive or is_bullet_tempest))
	var show_exhaust: bool = (hero_id == 0 and (kinetic_stacks > 0 or is_enraged or is_bulldozer_charging)) or (hero_id == 2 and (is_smoke_mode or is_combat_hovering)) or dps_aura
	exhaust_flame.visible = show_exhaust
	if show_exhaust:
		var pulse: float = 1.0 + 0.14 * sin(float(Time.get_ticks_msec()) * 0.024)
		var stack_scale: float = (0.45 + 0.11 * float(kinetic_stacks)) * (1.25 if is_enraged else 1.0)
		if hero_id == 2:
			stack_scale = 0.95 if is_smoke_mode else 0.58
		elif hero_id == 1:
			stack_scale = 1.15 if (is_wraith_smoke or is_bullet_tempest) else 0.82
		exhaust_flame.scale = Vector3(stack_scale, stack_scale, stack_scale * 1.6) * pulse
		if _exhaust_mat != null:
			var flame_col: Color = Color(1.0, 0.85, 0.22, 0.94) if is_enraged else Color(1.0, 0.44, 0.12, 0.88)
			if hero_id == 2:
				flame_col = Color(0.55, 0.22, 0.88, 0.86) if is_smoke_mode else Color(0.24, 0.92, 0.55, 0.84)
			elif hero_id == 1:
				flame_col = Color(0.66, 0.28, 0.98, 0.84) if is_wraith_smoke else Color(0.18, 0.92, 1.0, 0.90)
			_exhaust_mat.albedo_color = flame_col
			_exhaust_mat.emission = flame_col
			_exhaust_mat.emission_energy_multiplier = 3.2 if (is_enraged or is_bullet_tempest) else 2.2

	_update_hero_animation(delta)
	if hero_id == 0 and _tank_gear.is_attached():
		_tank_gear.update_gear(delta, is_blocking, is_bulldozer_charging, shield_meter / maxf(1.0, shield_meter_max))

func _update_visual_rig(delta: float) -> void:
	_smoothed_mouse_turn = lerpf(_smoothed_mouse_turn, _mouse_turn_impulse, 1.0 - exp(-18.0 * delta))
	_mouse_turn_impulse = lerpf(_mouse_turn_impulse, 0.0, 1.0 - exp(-14.0 * delta))

	var horiz_world_vel: Vector3 = Vector3.ZERO
	if is_multiplayer_authority():
		horiz_world_vel = Vector3(velocity.x, 0.0, velocity.z)
	else:
		if _has_prev_visual_pos and delta > 0.0001:
			var diff: Vector3 = global_position - _prev_visual_pos
			horiz_world_vel = Vector3(diff.x / delta, 0.0, diff.z / delta)
		_prev_visual_pos = global_position
		_has_prev_visual_pos = true

	var dir_world_vel: Vector3 = horiz_world_vel
	if is_multiplayer_authority() and _local_wish_dir != Vector3.ZERO and state == State.NORMAL:
		dir_world_vel = horiz_world_vel + _local_wish_dir * (run_speed * 0.45)

	var basis_inv: Basis = global_transform.basis.inverse()
	var local_v: Vector3 = basis_inv * horiz_world_vel
	_cached_local_vel = local_v
	var fwd_spd: float = -local_v.z
	var right_spd: float = local_v.x
	var horiz_spd: float = horiz_world_vel.length()

	var local_dir: Vector3 = basis_inv * dir_world_vel
	var dir_fwd: float = -local_dir.z
	var dir_right: float = local_dir.x
	var dir_spd: float = Vector2(dir_right, dir_fwd).length()

	var turn_rate: float = float(hero.get("turn_yaw_speed", 14.0))
	var lean_max: float = float(hero.get("lean_pitch_max", 0.10))
	var bank_max: float = float(hero.get("bank_roll_max", 0.08))
	var bob_amp: float = float(hero.get("float_bob_amp", 0.0))
	var bob_freq: float = float(hero.get("float_bob_freq", 0.0))
	var has_dir_clips: bool = _anim_player != null and _anim_player.has_animation("strafe_L") and _anim_player.has_animation("strafe_R") and _anim_player.has_animation("run_back")

	if hero_id == 1 and is_bullet_tempest:
		_anim_backpedaling = false
		_anim_strafe_mode = 0
		_anim_rig.compute_idle_hip_lag(rotation.y, delta, false, true)
		_tempest_spin_angle = wrapf(_tempest_spin_angle + delta * TAU * 3.2, -PI, PI)
		visual_root.rotation.y = _tempest_spin_angle
	else:
		var target_yaw: float = 0.0
		var flags_rig: int = roundi(hero_motion_sample.z)
		var is_dashing_rig: bool = (flags_rig & ANIM_DASHING) != 0 and state == State.NORMAL
		if state == State.SLIDING and horiz_spd > 0.5:
			_anim_backpedaling = false
			_anim_strafe_mode = 0
			_anim_rig.compute_idle_hip_lag(rotation.y, delta, false, true)
			# Deadlock slide: legs follow momentum vector (clamped to +/-82 deg so chest/guns stay locked dead-on crosshair)
			var raw_slide_yaw: float = atan2(-right_spd, fwd_spd)
			target_yaw = clampf(raw_slide_yaw, deg_to_rad(-82.0), deg_to_rad(82.0))
		elif is_dashing_rig or is_bulldozer_charging or is_shield_slamming:
			_anim_backpedaling = false
			_anim_strafe_mode = 0
			_anim_rig.compute_idle_hip_lag(rotation.y, delta, false, true)
			# Directional dash clips (dash_L, dash_R, dash_back, dash) keep hips aligned to target!
			target_yaw = 0.0
		elif dir_spd > 0.28:
			_anim_rig.compute_idle_hip_lag(rotation.y, delta, false, true)
			if has_dir_clips:
				# Deadlock directional locomotion: keep hips planted closer to camera and drive true strafe/backpedal clips
				if dir_fwd < -0.45 * dir_spd and absf(dir_right) < absf(dir_fwd) * 1.15:
					_anim_strafe_mode = 3
					_anim_backpedaling = false
					target_yaw = clampf(atan2(dir_right, maxf(0.15, -dir_fwd)), deg_to_rad(-22.0), deg_to_rad(22.0))
				elif absf(dir_right) > 0.52 * dir_spd and absf(dir_right) >= absf(dir_fwd) * 1.15:
					_anim_strafe_mode = 1 if dir_right < 0.0 else 2
					_anim_backpedaling = false
					target_yaw = clampf(-dir_right / maxf(dir_spd, 0.1) * deg_to_rad(18.0), deg_to_rad(-20.0), deg_to_rad(20.0))
				else:
					_anim_strafe_mode = 0
					_anim_backpedaling = false
					var max_fwd_yaw: float = deg_to_rad(24.0) if is_blocking else deg_to_rad(34.0)
					target_yaw = clampf(atan2(-dir_right, maxf(0.15, dir_fwd)), -max_fwd_yaw, max_fwd_yaw)
			else:
				_anim_strafe_mode = 0
				if dir_fwd < -0.38 * dir_spd:
					_anim_backpedaling = true
				elif dir_fwd > -0.12 * dir_spd:
					_anim_backpedaling = false
				var max_strafe_yaw: float = deg_to_rad(32.0) if is_blocking else deg_to_rad(64.0)
				var max_back_yaw: float = deg_to_rad(28.0) if is_blocking else deg_to_rad(42.0)
				if not _anim_backpedaling:
					target_yaw = clampf(atan2(-dir_right, maxf(0.12, dir_fwd)), -max_strafe_yaw, max_strafe_yaw)
				else:
					target_yaw = clampf(atan2(dir_right, maxf(0.12, -dir_fwd)), -max_back_yaw, max_back_yaw)
		else:
			_anim_backpedaling = false
			_anim_strafe_mode = 0
			target_yaw = _anim_rig.compute_idle_hip_lag(rotation.y, delta, true, is_blocking or parry_window_left > 0.0)

		var yaw_alpha: float = 1.0 - exp(-turn_rate * delta)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, yaw_alpha)

	var fallback_slide: bool = state == State.SLIDING and (_anim_player == null or not _anim_player.has_animation("slide"))
	var target_scale_y: float = 0.65 if fallback_slide else 1.0
	var ref_run: float = maxf(run_speed, 1.0)
	var eff_fwd: float = lerpf(fwd_spd, dir_fwd, 0.35)
	var eff_right: float = lerpf(right_spd, dir_right, 0.35)
	# Godot +X rotation tilts -Z UP (backward); NEGATIVE X tilts the hero's head & torso FORWARD along -Z!
	var target_pitch: float = -clampf(eff_fwd / ref_run, -0.6, 1.35) * lean_max
	if fallback_slide:
		target_pitch = 0.45
	elif state == State.MANTLING:
		target_pitch = -0.10 if (_anim_player != null and _anim_player.has_animation("mantle")) else -0.22
	elif is_bulldozer_charging:
		# Abrams shoulder-charge forward bull lean
		target_pitch = -0.26
	elif is_phantom_slicing:
		target_pitch = -0.22
	elif state == State.SLIDING:
		target_pitch = 0.06
	elif hero_id == 2 and (is_smoke_mode or _active_anim == "fly"):
		target_pitch = -clampf(eff_fwd / ref_run, -0.45, 1.35) * (lean_max * 1.45) - 0.08
	target_pitch += _anim_rig.get_air_dash_pitch()

	var target_roll: float = clampf(-eff_right / ref_run, -1.2, 1.2) * bank_max + clampf(_smoothed_mouse_turn * 0.045, -0.055, 0.055) + _anim_rig.get_wall_kick_roll()
	if state == State.SLIDING:
		target_roll *= 1.35
	elif (roundi(hero_motion_sample.z) & ANIM_DASHING) != 0:
		target_roll *= 1.55
	elif hero_id == 2 and (is_smoke_mode or _active_anim == "fly"):
		target_roll *= 1.45

	var tilt_alpha: float = 1.0 - exp(-15.0 * delta)
	visual_root.scale.y = lerpf(visual_root.scale.y, target_scale_y, tilt_alpha)
	visual_root.rotation.x = lerpf(visual_root.rotation.x, target_pitch, tilt_alpha)
	visual_root.rotation.z = lerpf(visual_root.rotation.z, target_roll, tilt_alpha)

	_visual_land_offset = lerpf(_visual_land_offset, 0.0, 1.0 - exp(-12.0 * delta))
	var float_y: float = 0.0
	if bob_amp > 0.0 and state != State.SLIDING:
		_float_phase += delta * bob_freq * TAU
		var flags: int = roundi(hero_motion_sample.z)
		var airborne_or_floating: bool = ((flags & ANIM_FLOATING) != 0) or ((flags & ANIM_GROUNDED) == 0)
		if airborne_or_floating:
			float_y = bob_amp * sin(_float_phase) + 0.032
		else:
			float_y = bob_amp * 0.18 * sin(_float_phase)
	visual_root.position.y = lerpf(visual_root.position.y, float_y - _visual_land_offset, 1.0 - exp(-14.0 * delta))

func _update_hero_animation(delta: float) -> void:
	_anim_rig.restore_pre_overlay()
	if _anim_player != null and is_instance_valid(_anim_player):
		_step_hero_animation_clip(delta)
	_anim_rig.capture_base_poses()
	var raw_pitch: float = _head_pitch if is_multiplayer_authority() else head.rotation.x
	var flags: int = roundi(hero_motion_sample.z)
	_anim_rig.apply_overlays(
		delta,
		global_transform.basis,
		visual_root.rotation.y,
		raw_pitch,
		_smoothed_mouse_turn,
		_cached_local_vel,
		hero_motion_sample.y,
		_active_anim,
		state == State.SLIDING,
		state == State.MANTLING,
		(flags & ANIM_DASHING) != 0,
		is_blocking,
		parry_window_left > 0.0,
		is_bulldozer_charging,
		is_shield_slamming,
		is_bullet_tempest
	)

func _step_hero_animation_clip(delta: float) -> void:
	var flags: int = roundi(hero_motion_sample.z)
	var grounded: bool = (flags & ANIM_GROUNDED) != 0 and state != State.MANTLING and not (hero_id == 2 and is_smoke_mode)
	var crouch_held: bool = (flags & ANIM_CROUCH_HELD) != 0
	var floating: bool = (flags & ANIM_FLOATING) != 0
	var move_intent: bool = (flags & ANIM_MOVE_INPUT) != 0
	var vertical_speed: float = hero_motion_sample.y
	_anim_ground_speed = lerpf(_anim_ground_speed, hero_motion_sample.x, 1.0 - exp(-18.0 * delta))

	# Mantle vault-up clip
	if state == State.MANTLING and _anim_player.has_animation("mantle"):
		if _active_anim != "mantle":
			_anim_rig.notify_transition(0.068)
			_active_anim = "mantle"
			_anim_player.speed_scale = 1.0
			_anim_player.play("mantle", 0.0)
			_anim_player.advance(0.0)
		else:
			_anim_player.advance(delta)
		_anim_prev_vy = vertical_speed
		return

	# Hero signature full-body action clips (Abrams Shoulder Charge / Seismic Slam)
	if hero_id == 0 and is_bulldozer_charging and _anim_player.has_animation("charge"):
		if _active_anim != "charge" or not _anim_player.is_playing():
			_anim_rig.notify_transition(0.055)
			_active_anim = "charge"
			_anim_player.speed_scale = 1.25
			_anim_player.play("charge", 0.0)
			_anim_player.advance(delta)
		else:
			_anim_player.advance(delta)
		_anim_prev_vy = vertical_speed
		return

	if hero_id == 0 and is_shield_slamming and _anim_player.has_animation("slam"):
		if _active_anim != "slam":
			_anim_rig.notify_transition(0.055)
			_active_anim = "slam"
			_anim_player.speed_scale = 1.0
			_anim_player.play("slam", 0.0)
			_anim_player.advance(0.0)
		else:
			_anim_player.advance(delta)
		_anim_prev_vy = vertical_speed
		return

	if (flags & ANIM_DASHING) != 0 and state == State.NORMAL and _anim_player.has_animation("dash"):
		var phase: int = flags & ANIM_DASH_PHASE
		var dash_clip: String = "dash"
		var l_fwd: float = -_cached_local_vel.z
		var l_right: float = _cached_local_vel.x
		if l_fwd < -2.0 and absf(l_fwd) >= absf(l_right) and _anim_player.has_animation("dash_back"):
			dash_clip = "dash_back"
		elif l_right < -2.0 and absf(l_right) > absf(l_fwd) and _anim_player.has_animation("dash_L"):
			dash_clip = "dash_L"
		elif l_right > 2.0 and absf(l_right) > absf(l_fwd) and _anim_player.has_animation("dash_R"):
			dash_clip = "dash_R"
		if not _active_anim.begins_with("dash"):
			_anim_rig.notify_transition(0.058)
			_anim_player.speed_scale = 1.0
			var dash_rate: float = maxf(0.5, (_anim_player.get_animation(dash_clip).length - 0.02) / maxf(dash_duration, 0.01))
			_anim_player.play(dash_clip, 0.0, dash_rate)
			_anim_player.advance(0.0)
			_active_anim = dash_clip
		elif phase != _shown_dash_phase:
			_anim_rig.notify_transition(0.058)
			var dash_rate2: float = maxf(0.5, (_anim_player.get_animation(dash_clip).length - 0.02) / maxf(dash_duration, 0.01))
			_anim_player.play(dash_clip, 0.0, dash_rate2)
			_anim_player.seek(0.0, true)
			_anim_player.advance(0.0)
			_active_anim = dash_clip
		else:
			_anim_player.advance(delta)
		_shown_dash_phase = phase
		_anim_prev_vy = vertical_speed
		return

	# Aegis weightless flying / hovering / SmokeForm glide
	if hero_id == 2 and (floating or (not grounded and state != State.SLIDING and vertical_speed <= 2.5)) and _anim_player.has_animation("fly"):
		var fly_rate: float = lerpf(0.92, 1.25, clampf(_anim_ground_speed / 10.0, 0.0, 1.0))
		if _active_anim != "fly" or not _anim_player.is_playing():
			_anim_rig.notify_transition(0.085)
			_active_anim = "fly"
			_anim_player.speed_scale = fly_rate
			_anim_player.play("fly", 0.0)
			_anim_player.advance(delta)
		else:
			_anim_player.speed_scale = lerpf(_anim_player.speed_scale, fly_rate, 1.0 - exp(-10.0 * delta))
			_anim_player.advance(delta)
		_anim_prev_vy = vertical_speed
		return

	if not grounded and state != State.SLIDING and _anim_player.has_animation("jump"):
		var eff_jump: float = _get_hero_jump_velocity()
		if _active_anim != "jump_air" or vertical_speed > _anim_prev_vy + 1.5:
			_anim_launch_speed = maxf(eff_jump, vertical_speed)
		var marks: Vector3 = JUMP_MARKS[clampi(hero_id, 0, JUMP_MARKS.size() - 1)]
		var target_frac: float = lerpf(marks.y, marks.x, clampf(vertical_speed / maxf(0.1, _anim_launch_speed), 0.0, 1.0))
		if vertical_speed < 0.0:
			target_frac = lerpf(marks.y, marks.z - 0.012, clampf(-vertical_speed / maxf(0.1, _anim_launch_speed), 0.0, 1.0))
		if _active_anim != "jump_air":
			_anim_rig.notify_transition(0.055)
			_anim_air_frac = target_frac
			_anim_player.speed_scale = 1.0
			_anim_player.play("jump", 0.0, 0.0)
			_active_anim = "jump_air"
		else:
			_anim_air_frac = lerpf(_anim_air_frac, target_frac, 1.0 - exp(-16.0 * delta))
		_anim_player.seek(_anim_air_frac * _anim_player.get_animation("jump").length, true)
		_anim_player.advance(0.0)
		_anim_prev_vy = vertical_speed
		return
	_anim_prev_vy = vertical_speed

	# Skip jump_land skating completely when moving, holding WASD, sliding, blocking, or for weightless Aegis
	var allow_land_clip: bool = hero_id != 2 and not move_intent and _anim_ground_speed <= 0.45 and state == State.NORMAL and not crouch_held and not is_blocking
	if grounded and _active_anim == "jump_air" and allow_land_clip and _anim_player.has_animation("jump"):
		_anim_rig.notify_transition(0.045)
		_anim_player.speed_scale = 1.0
		_anim_player.play("jump", 0.0, 1.0)
		var contact: float = JUMP_MARKS[clampi(hero_id, 0, JUMP_MARKS.size() - 1)].z
		_anim_player.seek(contact * _anim_player.get_animation("jump").length, true)
		_anim_player.advance(0.0)
		_active_anim = "jump_land"
		return
	if _active_anim == "jump_land" and _anim_player.is_playing() and allow_land_clip:
		_anim_player.advance(delta)
		return

	var desired: String = ""
	var pace: float = 1.0
	var hero_speed: float = float(hero.get("speed_mult", 1.0))
	var run_ref: float = maxf(run_speed * hero_speed, 0.01)
	var hero_run_rate: float = float(hero.get("run_cycle_rate", BASE_RUN_CYCLE_RATE))
	var loco_clips: Array[String] = ["run", "strafe_L", "strafe_R", "run_back"]
	var was_loco: bool = _active_anim in loco_clips
	var moving: bool = move_intent or _anim_ground_speed > (0.22 if was_loco else 0.34)

	# Standard grounded locomotion is ALWAYS running whenever moving (never walk or crouch_walk).
	if state == State.SLIDING and _anim_player.has_animation("slide"):
		desired = "slide"
		pace = clampf(_anim_ground_speed / 11.0, 0.78, 1.35)
	elif moving:
		var intent_floor: float = (0.48 if is_blocking else 0.72) * run_ref if move_intent else 0.0
		var eff_spd: float = maxf(_anim_ground_speed, intent_floor)
		var raw_pace: float = clampf(hero_run_rate * eff_spd / run_ref, 0.70, 1.50)
		if _anim_strafe_mode == 3 and _anim_player.has_animation("run_back"):
			desired = "run_back"
			pace = raw_pace
		elif _anim_strafe_mode == 1 and _anim_player.has_animation("strafe_L"):
			desired = "strafe_L"
			pace = raw_pace
		elif _anim_strafe_mode == 2 and _anim_player.has_animation("strafe_R"):
			desired = "strafe_R"
			pace = raw_pace
		elif _anim_player.has_animation("run"):
			desired = "run"
			pace = -raw_pace if _anim_backpedaling else raw_pace
		elif _anim_player.has_animation("walk"):
			desired = "walk"
			pace = clampf(_anim_ground_speed / run_ref, 0.60, 1.30)
	elif is_blocking and _anim_player.has_animation("heavy_block"):
		desired = "heavy_block"
	elif grounded and crouch_held and _anim_player.has_animation("crouch"):
		desired = "crouch"

	if desired.is_empty():
		if _anim_player.has_animation("idle"):
			desired = "idle"
			pace = 1.0
		else:
			if _active_anim != "idle":
				_anim_rig.notify_transition(0.09)
				_active_anim = "idle"
				_anim_player.speed_scale = 1.0
				if _anim_player.has_animation("walk"):
					_anim_player.play("walk", 0.0)
					_anim_player.seek(0.0, true)
					_anim_player.pause()
					_anim_player.advance(0.0)
			return

	if _active_anim != desired or not _anim_player.is_playing():
		# Capture normalized gait phase when transitioning between grounded locomotion clips!
		var sync_phase: float = -1.0
		if was_loco and (desired in loco_clips) and _anim_player.has_animation(_active_anim):
			var old_len: float = maxf(0.01, _anim_player.get_animation(_active_anim).length)
			sync_phase = fposmod(_anim_player.current_animation_position / old_len, 1.0)

		var leaving_fast: bool = _active_anim.begins_with("dash") or _active_anim == "charge" or _active_anim == "slam" or _active_anim == "mantle"
		var half_life: float = 0.065
		if leaving_fast:
			half_life = 0.045
		elif desired == "slide":
			half_life = 0.042 if hero_id == 1 else (0.052 if hero_id == 2 else 0.060)
		elif desired in loco_clips:
			half_life = 0.055 if was_loco else 0.065
		elif desired == "heavy_block":
			half_life = 0.050
		elif desired == "crouch":
			half_life = 0.075
		elif desired == "idle":
			half_life = 0.090
		_anim_rig.notify_transition(half_life)

		_active_anim = desired
		_anim_player.speed_scale = pace
		_anim_player.play(desired, 0.0, 1.0, pace < 0.0)
		if sync_phase >= 0.0:
			var new_len: float = _anim_player.get_animation(desired).length
			_anim_player.seek(sync_phase * new_len, true)
			_anim_player.advance(0.0)
		else:
			_anim_player.advance(delta)
	else:
		_anim_player.speed_scale = lerpf(_anim_player.speed_scale, pace, 1.0 - exp(-15.0 * delta))
		_anim_player.advance(delta)

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return

	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.keycode == KEY_ESCAPE:
				if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
					Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
				else:
					Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			elif key_ev.keycode == KEY_F1:
				select_hero(0)
			elif key_ev.keycode == KEY_F2:
				select_hero(1)
			elif key_ev.keycode == KEY_F3:
				select_hero(2)
			elif key_ev.keycode == KEY_B:
				_reset_gym_state()

	if event is InputEventMouseButton:
		var mb_ev: InputEventMouseButton = event as InputEventMouseButton
		if mb_ev.pressed and mb_ev.button_index == MOUSE_BUTTON_LEFT:
			if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		var yaw_delta: float = -motion.relative.x * mouse_sensitivity
		rotate_y(yaw_delta)
		_mouse_turn_impulse = clampf(_mouse_turn_impulse + yaw_delta * 14.0, -1.25, 1.25)
		_head_pitch = clampf(_head_pitch - motion.relative.y * mouse_sensitivity, deg_to_rad(-82.0), deg_to_rad(82.0))
		head.rotation.x = _head_pitch

func _physics_process(delta: float) -> void:
	# Server ticks authoritative Overshield, ShieldMeter regen, & Parry/Melee timers for ALL players
	if _is_server_or_solo():
		_tick_server_combat_timers(delta)

	if not is_multiplayer_authority():
		return

	if _hitstop_left > 0.0:
		_local_wish_dir = Vector3.ZERO
		_hitstop_left = maxf(0.0, _hitstop_left - delta)
		_update_camera_feel(delta)
		_update_hud()
		return

	_tick_local_timers(delta)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	if snare_time > 0.0:
		# Green Resin snare: no jumping or dashing, heavily slowed
		snare_time = maxf(0.0, snare_time - delta)
		_jump_buffer_timer = 0.0
	if silence_time > 0.0:
		silence_time = maxf(0.0, silence_time - delta)

	_was_on_floor_prev = _was_on_floor
	if is_on_floor():
		_coyote_timer = coyote_time
		_double_jump_used = false
		_wall_coyote_timer = 0.0
		if not _was_on_floor:
			var dip_mult: float = float(hero.get("land_dip_mult", 1.0))
			var impact_vy: float = maxf(absf(velocity.y), _prev_air_vy)
			_land_dip = clampf(impact_vy * 0.014 * dip_mult, 0.0, 0.24)
			_visual_land_offset = clampf(impact_vy * 0.011 * dip_mult, 0.0, 0.16)
			_anim_rig.trigger_land_impact(impact_vy, dip_mult)
	else:
		_prev_air_vy = maxf(0.0, -velocity.y)
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		_wall_coyote_timer = maxf(0.0, _wall_coyote_timer - delta)
		_wall_jump_lockout_left = maxf(0.0, _wall_jump_lockout_left - delta)
		if is_on_wall():
			_wall_coyote_timer = wall_coyote_time
			_last_wall_normal = get_wall_normal()
	_was_on_floor = is_on_floor()

	var input_active: bool = (Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless")
	if state == State.MANTLING:
		_local_wish_dir = Vector3.ZERO
		hero_motion_sample = Vector3.ZERO
		_update_camera_feel(delta)
		_update_hud()
		return

	if input_active:
		_handle_combat_inputs()

	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back") if input_active else Vector2.ZERO
	var wish_dir: Vector3 = (global_transform.basis * Vector3(input_vec.x, 0.0, input_vec.y))
	wish_dir.y = 0.0
	if wish_dir.length_squared() > 0.001:
		wish_dir = wish_dir.normalized()
	else:
		wish_dir = Vector3.ZERO
	_local_wish_dir = wish_dir

	var motion_start: Vector3 = global_position
	if is_bulldozer_charging:
		_process_bulldozer_charge(delta, wish_dir)
		move_and_slide()
		_post_bulldozer_physics_step()
	elif is_shield_slamming:
		_process_shield_slam(delta, wish_dir)
		move_and_slide()
		_post_shield_slam_physics_step()
	elif hero_id == 2 and is_smoke_mode:
		is_combat_hovering = false
		floor_snap_length = 0.0
		if input_active and Input.is_action_just_pressed("dash"):
			_try_dash(wish_dir)
		_process_smoke_hover(delta, wish_dir)
		move_and_slide()
	else:
		floor_snap_length = 0.45
		if hero_id == 2 and is_on_floor():
			is_combat_hovering = false
			smoke_meter = minf(smoke_meter_max, smoke_meter + (smoke_meter_max / maxf(0.1, smoke_recharge_time)) * delta)

		# Aegis uses the same Shift binding for Forest flight while airborne, and cannot dash unless in Smoke Form.
		var healer_dash_blocked: bool = (hero_id == 2 and not is_smoke_mode)
		if input_active and Input.is_action_just_pressed("dash") and state != State.MANTLING and not healer_dash_blocked:
			_try_dash(wish_dir)

		match state:
			State.NORMAL:
				_process_normal_state(delta, wish_dir, input_active)
			State.SLIDING:
				_process_sliding_state(delta, wish_dir, input_active)

		if is_on_floor():
			_prev_air_vy = 0.0

		var was_grounded: bool = is_on_floor() or _coyote_timer > 0.0
		var pre_pos: Vector3 = global_position
		var pre_vel: Vector3 = velocity
		move_and_slide()
		_try_step_up(pre_pos, pre_vel, was_grounded, delta)

	var displacement: Vector3 = global_position - motion_start
	var visual_flags: int = ANIM_GROUNDED if is_on_floor() else 0
	if input_active and Input.is_action_pressed("crouch"):
		visual_flags |= ANIM_CROUCH_HELD
	if wish_dir != Vector3.ZERO:
		visual_flags |= ANIM_MOVE_INPUT
	if _dash_timer > 0.0 and _dash_pose_active and not is_bulldozer_charging and not is_shield_slamming:
		visual_flags |= ANIM_DASHING | _dash_pose_phase
	var aegis_flying: bool = (hero_id == 2 and not is_on_floor() and input_active and Input.is_action_pressed("dash") and smoke_meter > 0.001)
	if hero_id == 2 and (is_smoke_mode or is_combat_hovering or aegis_flying):
		visual_flags |= ANIM_FLOATING
	hero_motion_sample = Vector3(Vector2(displacement.x, displacement.z).length() / maxf(delta, 0.001), velocity.y, float(visual_flags))

	if not is_on_floor() and is_on_wall():
		_wall_coyote_timer = wall_coyote_time
		_last_wall_normal = get_wall_normal()

	_update_camera_feel(delta)
	_update_hud()

func _tick_server_combat_timers(delta: float) -> void:
	if overshield_time_left > 0.0:
		overshield_time_left = maxf(0.0, overshield_time_left - delta)
		if overshield_time_left <= 0.0:
			overshield = 0.0
	if _server_melee_cd_left > 0.0:
		_server_melee_cd_left = maxf(0.0, _server_melee_cd_left - delta)
	if _server_parry_cd_left > 0.0:
		_server_parry_cd_left = maxf(0.0, _server_parry_cd_left - delta)
	if _server_parry_left > 0.0:
		_server_parry_left = maxf(0.0, _server_parry_left - delta)
		if _server_parry_left <= 0.0:
			_server_parry_cd_left = parry_whiff_cd
	if _server_bulldozer_cd_left > 0.0:
		_server_bulldozer_cd_left = maxf(0.0, _server_bulldozer_cd_left - delta)
	if _server_shield_slam_cd_left > 0.0:
		_server_shield_slam_cd_left = maxf(0.0, _server_shield_slam_cd_left - delta)
	if _server_enraged_cd_left > 0.0:
		_server_enraged_cd_left = maxf(0.0, _server_enraged_cd_left - delta)
	if _server_smoke_form_cd_left > 0.0:
		_server_smoke_form_cd_left = maxf(0.0, _server_smoke_form_cd_left - delta)
	if _server_wraith_smoke_cd_left > 0.0:
		_server_wraith_smoke_cd_left = maxf(0.0, _server_wraith_smoke_cd_left - delta)
	if _server_bullet_tempest_cd_left > 0.0:
		_server_bullet_tempest_cd_left = maxf(0.0, _server_bullet_tempest_cd_left - delta)

	if is_smoke_mode:
		_smoke_mode_left = maxf(0.0, _smoke_mode_left - delta)
		if _smoke_mode_left <= 0.0:
			is_smoke_mode = false
			venom_overdrive_left = 0.0
			floor_snap_length = 0.45

	if hero_id == 1 and is_wraith_smoke:
		_apply_wraith_smoke_overlaps_server(global_position)
		_wraith_smoke_left = maxf(0.0, _wraith_smoke_left - delta)
		if _wraith_smoke_left <= 0.0:
			is_wraith_smoke = false
			collision_mask = 5
			_wraith_corrupted_ids.clear()

	if hero_id == 1 and is_overdrive:
		_overdrive_left = maxf(0.0, _overdrive_left - delta)
		if _overdrive_left <= 0.0:
			is_overdrive = false

	if hero_id == 1 and is_bullet_tempest:
		_bullet_tempest_left = maxf(0.0, _bullet_tempest_left - delta)
		_tempest_fire_accum += delta
		var interval: float = maxf(0.04, bullet_tempest_fire_interval)
		while _tempest_fire_accum >= interval and _bullet_tempest_left > 0.0:
			_tempest_fire_accum -= interval
			_fire_bullet_tempest_volley_server()
		if _bullet_tempest_left <= 0.0:
			is_bullet_tempest = false
			_tempest_fire_accum = 0.0

	if is_enraged:
		kinetic_stacks = kinetic_max_stacks
		_kinetic_hold_left = kinetic_hold_time
		_enraged_left = maxf(0.0, _enraged_left - delta)
		if _enraged_left <= 0.0:
			is_enraged = false
	elif hero_id == 0 and kinetic_stacks > 0:
		if _kinetic_hold_left > 0.0:
			_kinetic_hold_left = maxf(0.0, _kinetic_hold_left - delta)
			_kinetic_decay_left = kinetic_decay_interval
		else:
			_kinetic_decay_left -= delta
			while _kinetic_decay_left <= 0.0 and kinetic_stacks > 0:
				kinetic_stacks -= 1
				_kinetic_decay_left += kinetic_decay_interval

	if block_lockout_left > 0.0:
		block_lockout_left = maxf(0.0, block_lockout_left - delta)
	elif not is_blocking and shield_meter < shield_meter_max:
		if block_regen_delay_left > 0.0:
			block_regen_delay_left = maxf(0.0, block_regen_delay_left - delta)
		else:
			shield_meter = minf(shield_meter_max, shield_meter + shield_regen_rate * delta)

func _try_step_up(pre_pos: Vector3, pre_vel: Vector3, was_grounded: bool, delta: float) -> void:
	if state == State.MANTLING or max_step_height <= 0.01:
		return
	if not was_grounded and pre_vel.y > 3.5:
		return
	var pre_horiz: Vector3 = Vector3(pre_vel.x, 0.0, pre_vel.z)
	if pre_horiz.length_squared() < 0.04:
		return

	var expected_h: Vector3 = pre_horiz * delta
	var actual_h: Vector3 = Vector3(global_position.x - pre_pos.x, 0.0, global_position.z - pre_pos.z)
	var actual_len: float = actual_h.length()
	if not is_on_wall() and actual_len >= expected_h.length() * 0.72:
		return

	var up_xf: Transform3D = Transform3D(global_transform.basis, pre_pos)
	var col_up: KinematicCollision3D = KinematicCollision3D.new()
	var up_dist: float = max_step_height
	if test_move(up_xf, Vector3(0.0, max_step_height, 0.0), col_up):
		up_dist = col_up.get_travel().y
	if up_dist < 0.08:
		return

	var lifted_pos: Vector3 = pre_pos + Vector3(0.0, up_dist, 0.0)
	var lifted_xf: Transform3D = Transform3D(global_transform.basis, lifted_pos)
	var probe_dist: float = maxf(expected_h.length(), 0.16)
	var step_move: Vector3 = pre_horiz.normalized() * probe_dist
	var col_fwd: KinematicCollision3D = KinematicCollision3D.new()
	var fwd_travel: Vector3 = step_move
	if test_move(lifted_xf, step_move, col_fwd):
		fwd_travel = col_fwd.get_travel()
	fwd_travel.y = 0.0
	if fwd_travel.length() <= actual_len + 0.015:
		return

	var fwd_pos: Vector3 = lifted_pos + fwd_travel
	var fwd_xf: Transform3D = Transform3D(global_transform.basis, fwd_pos)
	var col_down: KinematicCollision3D = KinematicCollision3D.new()
	if not test_move(fwd_xf, Vector3(0.0, -(up_dist + 0.08), 0.0), col_down):
		return
	if col_down.get_normal().y < cos(floor_max_angle):
		return

	var landed: Vector3 = fwd_pos + col_down.get_travel()
	var climbed_h: float = landed.y - pre_pos.y
	if climbed_h <= 0.005 or climbed_h > max_step_height + 0.04:
		return

	var prev_y: float = global_position.y
	global_position = landed
	velocity.x = pre_vel.x
	velocity.z = pre_vel.z
	velocity.y = maxf(0.0, pre_vel.y)
	_step_visual_offset = clampf(_step_visual_offset - (landed.y - prev_y), -max_step_height, max_step_height)

func consume_stamina(cost: float) -> bool:
	if stamina_bars < cost:
		_stamina_fail_flash = 0.28
		return false
	stamina_bars = maxf(0.0, stamina_bars - cost)
	_stamina_delay_timer = stamina_regen_delay
	return true

func consume_ammo(amount: int = 1) -> bool:
	if state == State.SLIDING:
		return true
	if ammo < amount:
		return false
	ammo -= amount
	return true

func _get_effective_speed_mult() -> float:
	var mult: float = float(hero.get("speed_mult", 1.0))
	if snare_time > 0.0:
		mult *= snare_speed_mult
	if hero_id == 0 and kinetic_stacks > 0:
		mult *= 1.0 + float(kinetic_stacks) * kinetic_speed_per_stack
	elif hero_id == 1:
		if is_wraith_smoke:
			mult *= 1.0 + wraith_smoke_speed_bonus
		if is_overdrive:
			mult *= 1.0 + overdrive_speed_bonus
		if is_bullet_tempest:
			mult *= bullet_tempest_move_mult
	elif hero_id == 2 and is_smoke_mode:
		mult *= 1.0 + smoke_speed_bonus
	return mult * run_speed_mult

func _tick_local_timers(delta: float) -> void:
	time_since_last_damage_dealt += delta
	if _stamina_delay_timer > 0.0:
		_stamina_delay_timer = maxf(0.0, _stamina_delay_timer - delta)
	elif stamina_bars < max_stamina_bars:
		stamina_bars = minf(max_stamina_bars, stamina_bars + stamina_regen_rate * delta)

	var was_dashing: bool = _dash_timer > 0.0
	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
		_dash_elapsed += delta
		if _dash_timer <= 0.0 and was_dashing and _dash_was_ground:
			_dash_jump_grace = 0.09
	elif _dash_jump_grace > 0.0:
		_dash_jump_grace = maxf(0.0, _dash_jump_grace - delta)
		if _dash_jump_grace <= 0.0:
			_dash_was_ground = false
	_dash_jump_ready = _dash_was_ground and ((_dash_timer > 0.0 and _dash_elapsed >= 0.09) or _dash_jump_grace > 0.0)
	_dash_cd_left = maxf(0.0, _dash_cd_left - delta)
	_slide_cd_timer = maxf(0.0, _slide_cd_timer - delta)
	_stamina_fail_flash = maxf(0.0, _stamina_fail_flash - delta)
	if _bulldozer_cd_left > 0.0:
		_bulldozer_cd_left = maxf(0.0, _bulldozer_cd_left - delta)
	if _shield_slam_cd_left > 0.0:
		_shield_slam_cd_left = maxf(0.0, _shield_slam_cd_left - delta)
	if _enraged_cd_left > 0.0:
		_enraged_cd_left = maxf(0.0, _enraged_cd_left - delta)
	if _smoke_form_cd_left > 0.0:
		_smoke_form_cd_left = maxf(0.0, _smoke_form_cd_left - delta)
	if _vine_mend_cd_left > 0.0:
		_vine_mend_cd_left = maxf(0.0, _vine_mend_cd_left - delta)
	if _living_wall_cd_left > 0.0:
		_living_wall_cd_left = maxf(0.0, _living_wall_cd_left - delta)
	if _updraft_cd_left > 0.0:
		_updraft_cd_left = maxf(0.0, _updraft_cd_left - delta)
	if _phantom_slice_cd_left > 0.0:
		_phantom_slice_cd_left = maxf(0.0, _phantom_slice_cd_left - delta)
	if _suffocating_fog_cd_left > 0.0:
		_suffocating_fog_cd_left = maxf(0.0, _suffocating_fog_cd_left - delta)
	if _venom_overdrive_cd_left > 0.0:
		_venom_overdrive_cd_left = maxf(0.0, _venom_overdrive_cd_left - delta)
	if venom_overdrive_left > 0.0:
		venom_overdrive_left = maxf(0.0, venom_overdrive_left - delta)

	if hero_id == 1:
		if phase_blink_charges < phase_blink_max_charges:
			_phase_blink_recharge_left -= delta
			while _phase_blink_recharge_left <= 0.0 and phase_blink_charges < phase_blink_max_charges:
				phase_blink_charges += 1
				if phase_blink_charges < phase_blink_max_charges:
					_phase_blink_recharge_left += phase_blink_recharge
				else:
					_phase_blink_recharge_left = 0.0
		else:
			_phase_blink_recharge_left = 0.0
		if _wraith_smoke_cd_left > 0.0:
			_wraith_smoke_cd_left = maxf(0.0, _wraith_smoke_cd_left - delta)
		if _bullet_tempest_cd_left > 0.0:
			_bullet_tempest_cd_left = maxf(0.0, _bullet_tempest_cd_left - delta)
		if not _is_server_or_solo():
			if is_wraith_smoke:
				if multiplayer.has_multiplayer_peer():
					_server_wraith_overlap_probe_rpc.rpc_id(1, global_position)
				_wraith_smoke_left = maxf(0.0, _wraith_smoke_left - delta)
				if _wraith_smoke_left <= 0.0:
					is_wraith_smoke = false
					collision_mask = 5
			if is_overdrive:
				_overdrive_left = maxf(0.0, _overdrive_left - delta)
				if _overdrive_left <= 0.0:
					is_overdrive = false
			if is_bullet_tempest:
				_bullet_tempest_left = maxf(0.0, _bullet_tempest_left - delta)
				if _bullet_tempest_left <= 0.0:
					is_bullet_tempest = false

	if not _is_server_or_solo() and is_smoke_mode:
		_smoke_mode_left = maxf(0.0, _smoke_mode_left - delta)
		if _smoke_mode_left <= 0.0:
			is_smoke_mode = false
			venom_overdrive_left = 0.0
			floor_snap_length = 0.45

	if melee_cd_left > 0.0:
		melee_cd_left = maxf(0.0, melee_cd_left - delta)
	if parry_cd_left > 0.0:
		parry_cd_left = maxf(0.0, parry_cd_left - delta)
	if parry_window_left > 0.0:
		parry_window_left -= delta
		if parry_window_left <= 0.0:
			parry_window_left = 0.0
			parry_cd_left = parry_whiff_cd
			_trigger_callout("PARRY WHIFF (%.1fs CD)" % parry_whiff_cd)
			VfxManager.spawn_popup(get_parent(), global_position + Vector3(0.0, 2.2, 0.0), "PARRY WHIFF", Color(0.58, 0.64, 0.72))

	if reloading:
		reload_left -= delta
		if reload_left <= 0.0:
			reloading = false
			ammo = max_ammo
	if shot_cd > 0.0:
		shot_cd = maxf(0.0, shot_cd - delta)
	if _callout_timer > 0.0:
		_callout_timer = maxf(0.0, _callout_timer - delta)
	if _hitmarker_timer > 0.0:
		_hitmarker_timer = maxf(0.0, _hitmarker_timer - delta)
	if _crit_hitmarker_timer > 0.0:
		_crit_hitmarker_timer = maxf(0.0, _crit_hitmarker_timer - delta)
	if _parry_flash_timer > 0.0:
		_parry_flash_timer = maxf(0.0, _parry_flash_timer - delta)

func _is_secondary_pressed() -> bool:
	return Input.is_action_pressed("secondary_fire") or Input.is_action_pressed("defense")

func _is_secondary_just_pressed() -> bool:
	return Input.is_action_just_pressed("secondary_fire") or Input.is_action_just_pressed("defense")

func _handle_combat_inputs() -> void:
	if silence_time <= 0.0:
		if hero_id == 0:
			if Input.is_action_just_pressed("ability_2") and _shield_slam_cd_left <= 0.01 and not is_shield_slamming:
				start_shield_slam()
				return
			if Input.is_action_just_pressed("ability_1") and _bulldozer_cd_left <= 0.01 and not is_bulldozer_charging and not is_shield_slamming:
				start_bulldozer_charge()
			if Input.is_action_just_pressed("ultimate") and _enraged_cd_left <= 0.01:
				activate_enraged_aegis()
		elif hero_id == 1:
			if Input.is_action_just_pressed("ability_1") and phase_blink_charges > 0 and not is_bullet_tempest:
				cast_phase_blink()
			if Input.is_action_just_pressed("ability_2") and _wraith_smoke_cd_left <= 0.01 and not is_wraith_smoke and not is_bullet_tempest:
				activate_wraith_smoke()
			if Input.is_action_just_pressed("ability_3") and not is_overdrive and momentum_meter >= momentum_meter_max - 0.01:
				activate_killstreak_overdrive()
			if Input.is_action_just_pressed("ultimate") and _bullet_tempest_cd_left <= 0.01 and not is_bullet_tempest:
				activate_bullet_tempest()
		elif hero_id == 2:
			if Input.is_action_just_pressed("ultimate") and _smoke_form_cd_left <= 0.01 and not is_smoke_mode:
				activate_smoke_form()
			if is_smoke_mode:
				if Input.is_action_just_pressed("ability_1") and _phantom_slice_cd_left <= 0.01:
					cast_smoke_blade()
				if Input.is_action_just_pressed("ability_2") and _suffocating_fog_cd_left <= 0.01:
					cast_suffocating_fog()
				if Input.is_action_just_pressed("ability_3") and _venom_overdrive_cd_left <= 0.01:
					activate_venom_overdrive()
			else:
				if Input.is_action_just_pressed("ability_1") and _vine_mend_cd_left <= 0.01:
					cast_vine_mend()
				if Input.is_action_just_pressed("ability_2") and _living_wall_cd_left <= 0.01:
					cast_living_wall()
				if Input.is_action_just_pressed("ability_3") and _updraft_cd_left <= 0.01:
					cast_updraft_dash()

	if Input.is_action_just_pressed("melee") and melee_cd_left <= 0.01 and not is_bulldozer_charging and not is_phantom_slicing and not is_bullet_tempest:
		_perform_melee()

	var busy_tank_act: bool = is_bulldozer_charging or is_shield_slamming or is_phantom_slicing
	var def_type: String = str(hero.get("defense", "parry"))
	if def_type == "block":
		var wants_block: bool = not busy_tank_act and _is_secondary_pressed() and block_lockout_left <= 0.01 and shield_meter > 0.5 and state != State.SLIDING
		if is_blocking and not wants_block:
			block_regen_delay_left = shield_regen_delay
		is_blocking = wants_block
		if is_blocking:
			block_regen_delay_left = shield_regen_delay
	else:
		is_blocking = false
		if _is_secondary_just_pressed() and parry_cd_left <= 0.01 and parry_window_left <= 0.01:
			parry_window_left = parry_window
			if multiplayer.has_multiplayer_peer():
				_server_start_parry_rpc.rpc_id(1)
			else:
				_server_start_parry_rpc()
			VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), Color(0.36, 0.95, 1.0), 0.25, 1.5, 0.18)

	if busy_tank_act or is_bullet_tempest:
		return

	if Input.is_action_just_pressed("reload") and not reloading and ammo < max_ammo:
		_start_reload()
	if Input.is_action_pressed("fire"):
		if hero_id == 1 and is_wraith_smoke:
			cancel_wraith_smoke()
			shot_cd = maxf(shot_cd, 0.10)
			return
		if not is_blocking and not reloading and shot_cd <= 0.0:
			_fire_weapon()

func _try_dash(wish_dir: Vector3) -> void:
	if snare_time > 0.0 or silence_time > 0.0:
		return
	if hero_id == 2 and not is_smoke_mode:
		return
	if hero_id == 1 and is_bullet_tempest:
		return
	if _dash_cd_left > 0.01:
		return
	var dash_dir: Vector3 = wish_dir
	if dash_dir == Vector3.ZERO:
		dash_dir = -global_transform.basis.z
		dash_dir.y = 0.0
		dash_dir = dash_dir.normalized()

	if not consume_stamina(dash_stamina_cost):
		return

	var cd_mult: float = (1.0 - smoke_dash_cd_reduction) if (hero_id == 2 and is_smoke_mode) else 1.0
	_dash_cd_left = ground_dash_cd * cd_mult

	var spd_mult: float = _get_effective_speed_mult()
	var grounded_dash: bool = is_on_floor() and not (hero_id == 2 and is_smoke_mode)
	var airborne_dash: bool = not grounded_dash
	var local_dash_dir: Vector3 = (global_transform.basis.inverse() * dash_dir)
	local_dash_dir.y = 0.0
	if local_dash_dir.length_squared() < 0.001:
		local_dash_dir = Vector3.FORWARD
	else:
		local_dash_dir = local_dash_dir.normalized()

	var dash_col: Color = hero.get("color", Color(0.22, 0.88, 1.0)) as Color
	if hero_id == 2 and is_smoke_mode:
		dash_col = Color(0.68, 0.24, 1.0)

	var current_h: float = Vector2(velocity.x, velocity.z).length()
	var target_h: float = maxf(current_h, dash_speed * spd_mult)
	velocity.x = dash_dir.x * target_h
	velocity.z = dash_dir.z * target_h
	if not is_on_floor() and not is_smoke_mode:
		velocity.y = maxf(velocity.y, 1.8)
	_dash_timer = dash_duration
	_dash_elapsed = 0.0
	_dash_jump_grace = 0.0
	_dash_was_ground = grounded_dash
	_dash_jump_ready = false
	if airborne_dash:
		_anim_rig.trigger_air_dash(local_dash_dir, dash_duration + 0.08)
		VfxManager.spawn_air_dash_fx(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), dash_dir, dash_col)
		if multiplayer.has_multiplayer_peer():
			_client_remote_air_dash_rpc.rpc(local_dash_dir, dash_dir, dash_col, dash_duration + 0.08)
	_dash_pose_active = true
	_dash_pose_phase ^= ANIM_DASH_PHASE
	if state == State.SLIDING:
		state = State.NORMAL

@rpc("authority", "call_remote", "unreliable")
func _client_remote_air_dash_rpc(local_dir: Vector3, world_dir: Vector3, col: Color, dur: float) -> void:
	_anim_rig.trigger_air_dash(local_dir, dur)
	VfxManager.spawn_air_dash_fx(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), world_dir, col)

func _process_normal_state(delta: float, wish_dir: Vector3, input_active: bool) -> void:
	var horiz_vel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var horiz_speed: float = horiz_vel.length()
	var spd_mult: float = _get_effective_speed_mult()
	var air_mult: float = float(hero.get("air_accel_mult", 1.0))
	var eff_grav: float = _get_hero_gravity()
	var eff_jump: float = _get_hero_jump_velocity()
	var eff_g_accel: float = ground_accel * float(hero.get("ground_accel_mult", 1.0))
	var eff_g_decel: float = ground_decel * float(hero.get("ground_decel_mult", 1.0))

	if is_on_floor() and input_active and _slide_cd_timer <= 0.0 and not is_bullet_tempest and Input.is_action_pressed("crouch"):
		var land_boost: float = clampf(_prev_air_vy * air_slide_landing_bonus, 0.0, 2.2) if not _was_on_floor_prev else 0.0
		var on_flat: bool = get_floor_normal().y > 0.96 and land_boost <= 0.1
		var req_slide_spd: float = (run_speed * spd_mult * 0.84) if on_flat else slide_min_speed
		if horiz_speed + land_boost >= req_slide_spd:
			_enter_slide(horiz_vel, wish_dir, land_boost)
			return

	if is_on_floor() or _coyote_timer > 0.0:
		var target_speed: float = run_speed * spd_mult
		if is_blocking:
			target_speed *= 0.60
		if _dash_timer > 0.0:
			target_speed = maxf(target_speed, dash_speed * spd_mult * 0.92)

		if is_on_floor():
			if wish_dir != Vector3.ZERO:
				if not is_blocking and horiz_speed > target_speed and horiz_vel.normalized().dot(wish_dir) > 0.25:
					var decayed_spd: float = maxf(target_speed, horiz_speed - overspeed_decay * delta)
					var steered: Vector3 = horiz_vel.normalized().lerp(wish_dir, clampf(eff_g_accel * delta * 0.4, 0.0, 1.0)).normalized()
					horiz_vel = steered * decayed_spd
				else:
					var align: float = horiz_vel.normalized().dot(wish_dir) if horiz_speed > 0.35 else 1.0
					var turn_boost: float = lerpf(counter_strafe_accel_mult, 1.0, clampf((align + 1.0) * 0.5, 0.0, 1.0))
					horiz_vel = horiz_vel.lerp(wish_dir * target_speed, clampf(eff_g_accel * turn_boost * delta, 0.0, 1.0))
			else:
				horiz_vel = horiz_vel.lerp(Vector3.ZERO, clampf(eff_g_decel * delta, 0.0, 1.0))
			velocity.x = horiz_vel.x
			velocity.z = horiz_vel.z
		else:
			velocity.y -= eff_grav * delta

		if _jump_buffer_timer > 0.0:
			_jump_buffer_timer = 0.0
			_coyote_timer = 0.0
			if _dash_jump_ready:
				# Authentic Deadlock Dash-Jump: stamina-free momentum carry inside the green sweet-spot window!
				_dash_timer = 0.0
				_dash_jump_grace = 0.0
				_dash_was_ground = false
				_dash_jump_ready = false
				_dash_pose_active = false
				var d_dir: Vector3 = horiz_vel.normalized() if horiz_speed > 0.2 else -global_transform.basis.z
				d_dir.y = 0.0
				d_dir = d_dir.normalized()
				var dj_speed: float = maxf(horiz_speed * 1.12, dash_speed * spd_mult * 1.18)
				velocity.x = d_dir.x * dj_speed
				velocity.z = d_dir.z * dj_speed
				velocity.y = eff_jump * 1.06
				_fov_pulse = maxf(_fov_pulse, 6.5)
				_trigger_callout("DASH-JUMP!")
			elif _dash_timer > 0.0:
				# Early jump (< 0.09s) cancels dash cleanly without sweet-spot burst
				_dash_timer = 0.0
				_dash_was_ground = false
				_dash_pose_active = false
				var e_dir: Vector3 = horiz_vel.normalized() if horiz_speed > 0.2 else -global_transform.basis.z
				e_dir.y = 0.0
				e_dir = e_dir.normalized()
				var e_spd: float = minf(horiz_speed, dash_speed * spd_mult * 0.88)
				velocity.x = e_dir.x * e_spd
				velocity.z = e_dir.z * e_spd
				velocity.y = eff_jump * 0.96
			else:
				velocity.y = eff_jump
			return
	else:
		if hero_id == 2 and not is_smoke_mode:
			if _dash_timer > 0.0:
				is_combat_hovering = false
				velocity.y = lerpf(velocity.y, 0.0, minf(1.0, delta * 12.0))
			elif input_active and Input.is_action_pressed("dash") and smoke_meter > 0.001:
				is_combat_hovering = false
				smoke_meter = maxf(0.0, smoke_meter - delta)
				velocity.y = clampf(velocity.y + (eff_grav + smoke_flight_up_accel) * delta, -2.0, smoke_flight_max_vy)
				if wish_dir != Vector3.ZERO:
					var fly_target: Vector3 = wish_dir * (forest_flight_speed * spd_mult)
					horiz_vel = horiz_vel.lerp(fly_target, clampf(air_accel * delta * 0.75, 0.0, 1.0))
					velocity.x = horiz_vel.x
					velocity.z = horiz_vel.z
			elif input_active and Input.is_action_pressed("jump"):
				is_combat_hovering = true
				if velocity.y > 0.0:
					velocity.y = maxf(0.0, velocity.y - eff_grav * delta)
				else:
					velocity.y = 0.0
			elif smoke_meter <= 0.001 and time_since_last_damage_dealt <= combat_hover_window:
				is_combat_hovering = true
				velocity.y = 0.0
			else:
				is_combat_hovering = false
				velocity.y -= eff_grav * delta
		elif _dash_timer <= 0.0:
			velocity.y -= eff_grav * delta
		else:
			velocity.y = lerpf(velocity.y, 0.0, minf(1.0, delta * 10.0))

		if wish_dir != Vector3.ZERO:
			var desired_air: Vector3 = wish_dir * maxf(horiz_speed, run_speed * spd_mult)
			horiz_vel = horiz_vel.lerp(desired_air, clampf(air_accel * air_mult * delta * 0.48, 0.0, 1.0))
			velocity.x = horiz_vel.x
			velocity.z = horiz_vel.z

		if allow_wall_mantle and input_active and _try_start_mantle():
			return

		if allow_wall_jump and _jump_buffer_timer > 0.0 and (is_on_wall() or _wall_coyote_timer > 0.0):
			var wn: Vector3 = get_wall_normal() if is_on_wall() else _last_wall_normal
			var wn_flat: Vector3 = Vector3(wn.x, 0.0, wn.z)
			var same_wall: bool = _wall_jump_lockout_left > 0.0 and wn_flat.length_squared() > 0.0001 and wn_flat.normalized().dot(_last_wall_jump_normal) > 0.5
			if not same_wall and (wall_jump_stamina_cost <= 0.0 or consume_stamina(wall_jump_stamina_cost)):
				_jump_buffer_timer = 0.0
				_double_jump_used = false
				_perform_wall_jump(wish_dir, wn)
				return

		var can_double_jump: bool = (hero_id != 2) or is_smoke_mode
		if can_double_jump and not _double_jump_used and _jump_buffer_timer > 0.0:
			_jump_buffer_timer = 0.0
			if consume_stamina(double_jump_stamina_cost):
				_double_jump_used = true
				velocity.y = double_jump_velocity
				if wish_dir != Vector3.ZERO and horiz_speed < run_speed * spd_mult:
					velocity.x = wish_dir.x * (run_speed * spd_mult)
					velocity.z = wish_dir.z * (run_speed * spd_mult)

func _enter_slide(horiz_vel: Vector3, wish_dir: Vector3, land_boost: float = 0.0) -> void:
	_dash_pose_active = false
	_dash_jump_ready = false
	_dash_jump_grace = 0.0
	state = State.SLIDING
	_slide_cd_timer = slide_cooldown
	var dir: Vector3 = horiz_vel.normalized() if horiz_vel.length_squared() > 0.001 else wish_dir
	if dir == Vector3.ZERO:
		dir = -global_transform.basis.z
		dir.y = 0.0
		dir = dir.normalized()
	_slide_dir = dir
	var burst_mult: float = float(hero.get("slide_burst_mult", 1.0))
	var entry_spd: float = horiz_vel.length() + land_boost
	var target_burst: float = clampf(maxf(entry_spd * 1.24, minf(slide_burst_speed * burst_mult, entry_spd * 1.38)), slide_min_speed, slide_max_speed)
	var start_speed: float = lerpf(horiz_vel.length(), target_burst, 0.78)
	_slide_burst_goal = target_burst
	_slide_entry_left = slide_entry_blend_time
	velocity.x = dir.x * start_speed
	velocity.z = dir.z * start_speed

func _process_sliding_state(delta: float, wish_dir: Vector3, input_active: bool) -> void:
	var horiz_vel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var horiz_speed: float = horiz_vel.length()
	var eff_grav: float = _get_hero_gravity()
	var eff_friction: float = slide_friction * float(hero.get("slide_friction_mult", 1.0))
	if hero_id == 1 and is_overdrive:
		eff_friction *= overdrive_slide_friction_mult
	var eff_steer: float = slide_steer_accel * float(hero.get("slide_steer_mult", 1.0))

	if is_on_floor():
		var floor_n: Vector3 = get_floor_normal()
		if floor_n.y < 0.995:
			var slope_dir: Vector3 = Vector3.DOWN.slide(floor_n)
			slope_dir.y = 0.0
			if slope_dir.length_squared() > 0.0001:
				horiz_vel += slope_dir * slide_slope_accel * delta

		if wish_dir != Vector3.ZERO and horiz_speed > 0.1:
			var steered_dir: Vector3 = horiz_vel.normalized().lerp(wish_dir, clampf(eff_steer * delta * 0.48, 0.0, 1.0)).normalized()
			horiz_vel = steered_dir * horiz_vel.length()
			_slide_dir = steered_dir

		if _slide_entry_left > 0.0:
			_slide_entry_left = maxf(0.0, _slide_entry_left - delta)
			var dir_now: Vector3 = horiz_vel.normalized() if horiz_vel.length_squared() > 0.0001 else _slide_dir
			var eased_spd: float = lerpf(horiz_vel.length(), maxf(horiz_vel.length(), _slide_burst_goal), 1.0 - exp(-22.0 * delta))
			horiz_vel = dir_now * minf(eased_spd, slide_max_speed)
		else:
			var damped_speed: float = maxf(0.0, horiz_vel.length() - eff_friction * delta)
			damped_speed = minf(damped_speed, slide_max_speed)
			if horiz_vel.length_squared() > 0.0001:
				horiz_vel = horiz_vel.normalized() * damped_speed
	else:
		_slide_entry_left = maxf(0.0, _slide_entry_left - delta)
		velocity.y -= eff_grav * delta

	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.z

	if _jump_buffer_timer > 0.0 and (is_on_floor() or _coyote_timer > 0.0):
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_slide_entry_left = 0.0
		var boosted: Vector3 = horiz_vel * slide_jump_boost
		if boosted.length() > slide_max_speed:
			boosted = boosted.normalized() * slide_max_speed
		velocity.x = boosted.x
		velocity.z = boosted.z
		velocity.y = _get_hero_jump_velocity() * 1.05
		state = State.NORMAL
		return

	if not input_active or not Input.is_action_pressed("crouch") or horiz_vel.length() < slide_exit_speed:
		_slide_entry_left = 0.0
		state = State.NORMAL

func _perform_wall_jump(wish_dir: Vector3, raw_wall_normal: Vector3) -> void:
	_wall_coyote_timer = 0.0
	var wall_normal: Vector3 = raw_wall_normal
	wall_normal.y = 0.0
	if wall_normal.length_squared() > 0.0001:
		wall_normal = wall_normal.normalized()
	else:
		wall_normal = -global_transform.basis.z
		wall_normal.y = 0.0
		wall_normal = wall_normal.normalized()

	var current_horiz: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var steer: Vector3 = wish_dir
	if steer == Vector3.ZERO:
		steer = wall_normal

	var launch_horiz: Vector3 = current_horiz * wall_jump_keep_momentum + steer * (wall_jump_steer_speed * 0.55)
	var into_wall: float = minf(0.0, launch_horiz.dot(wall_normal))
	launch_horiz -= wall_normal * into_wall

	var normal_speed: float = launch_horiz.dot(wall_normal)
	if normal_speed < wall_min_push_off:
		launch_horiz += wall_normal * (wall_min_push_off - normal_speed)

	launch_horiz *= wall_jump_damp
	if launch_horiz.length() > wall_jump_max_speed:
		launch_horiz = launch_horiz.normalized() * wall_jump_max_speed

	# Heavier heroes (higher gravity_mult) get slightly less lift, lighter ones slightly more.
	var weight: float = clampf(float(hero.get("gravity_mult", 1.0)), 0.5, 2.0)
	var lift: float = wall_jump_up_velocity * lerpf(1.0, 1.0 / sqrt(weight), wall_jump_weight_influence)

	velocity.x = launch_horiz.x
	velocity.z = launch_horiz.z
	velocity.y = lift
	_last_wall_jump_normal = wall_normal
	_wall_jump_lockout_left = wall_jump_same_wall_lockout
	_fov_pulse = maxf(_fov_pulse, wall_jump_fov_pulse)
	_shake_amt = maxf(_shake_amt, 0.06)
	var wall_side: float = global_transform.basis.x.dot(wall_normal)
	_anim_rig.trigger_wall_kick(-1.0 if wall_side > 0.0 else 1.0)
	_broadcast_action_anim(2 if wall_side > 0.0 else 3)

func _try_start_mantle() -> bool:
	if not Input.is_action_pressed("jump"):
		return false
	waist_ray.force_raycast_update()
	wall_ray.force_raycast_update()
	ledge_ray.force_raycast_update()

	var facing_wall: bool = wall_ray.is_colliding() or waist_ray.is_colliding()
	if not facing_wall or not ledge_ray.is_colliding():
		return false

	var ledge_normal: Vector3 = ledge_ray.get_collision_normal()
	if ledge_normal.y < 0.70:
		return false

	var ledge_point: Vector3 = ledge_ray.get_collision_point()
	var height_diff: float = ledge_point.y - global_position.y
	if height_diff < mantle_min_height or height_diff > mantle_max_height:
		return false

	_start_mantle_tween(ledge_point)
	return true

func _start_mantle_tween(ledge_point: Vector3) -> void:
	state = State.MANTLING
	_jump_buffer_timer = 0.0
	_double_jump_used = false
	velocity = Vector3.ZERO
	collision_shape.disabled = true

	if _mantle_tween != null and _mantle_tween.is_running():
		_mantle_tween.kill()

	var fwd: Vector3 = -global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() > 0.001:
		fwd = fwd.normalized()
	else:
		fwd = Vector3.FORWARD

	var lift_pos: Vector3 = Vector3(global_position.x, ledge_point.y + 0.04, global_position.z) + fwd * 0.14
	var pull_pos: Vector3 = Vector3(ledge_point.x, ledge_point.y + 0.02, ledge_point.z) + fwd * mantle_forward_offset

	_mantle_tween = create_tween()
	_mantle_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_mantle_tween.set_trans(Tween.TRANS_SINE)
	_mantle_tween.set_ease(Tween.EASE_IN_OUT)
	_mantle_tween.tween_property(self, "global_position", lift_pos, mantle_lift_time)
	_mantle_tween.parallel().tween_property(self, "_mantle_vault_dip", -0.18, mantle_lift_time * 0.75)
	_mantle_tween.tween_property(self, "global_position", pull_pos, mantle_pull_time).set_ease(Tween.EASE_OUT)
	_mantle_tween.parallel().tween_property(self, "_mantle_vault_dip", 0.0, mantle_pull_time)
	_mantle_tween.tween_callback(_finish_mantle)

func _finish_mantle() -> void:
	collision_shape.disabled = false
	_mantle_vault_dip = 0.0
	state = State.NORMAL
	_mantle_tween = null
	if Input.is_action_pressed("move_forward"):
		var fwd: Vector3 = -global_transform.basis.z
		fwd.y = 0.0
		if fwd.length_squared() > 0.001:
			fwd = fwd.normalized()
			velocity.x = fwd.x * mantle_exit_speed
			velocity.z = fwd.z * mantle_exit_speed

func _perform_melee() -> void:
	if is_shield_slamming or is_bullet_tempest or is_bulldozer_charging:
		return
	reloading = false
	var fwd: Vector3 = -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD

	# Client-predicted [3.5m] forward lunge
	var cur_h: float = Vector2(velocity.x, velocity.z).length()
	var lunge_speed: float = maxf(cur_h, melee_lunge_distance * 3.8)
	velocity.x = fwd.x * lunge_speed
	velocity.z = fwd.z * lunge_speed
	_fov_pulse = maxf(_fov_pulse, 3.5)
	_anim_rig.trigger_melee()
	_broadcast_action_anim(0)

	var is_bash: bool = (hero_id == 0) and (is_blocking or _dash_timer > 0.0 or state == State.SLIDING)
	var cd_mult: float = enraged_bash_cd_mult if (is_bash and is_enraged) else 1.0
	melee_cd_left = melee_cd * cd_mult
	var speed_ratio: float = clampf(cur_h / MELEE_SPEED_REFERENCE, 0.0, 1.5)
	var cone_r: float = lerpf(bash_min_radius, bash_max_radius, speed_ratio) if is_bash else melee_range
	var hero_col: Color = hero.get("color", Color.WHITE) as Color
	VfxManager.spawn_cone_arc(get_parent(), global_position + Vector3(0.0, 1.05, 0.0), fwd, cone_r, melee_arc_deg, Color(1.0, 0.68, 0.20) if is_bash else hero_col, 0.22)

	if multiplayer.has_multiplayer_peer():
		_server_request_melee_rpc.rpc_id(1, global_position, fwd, cur_h, is_bash)
	else:
		_server_request_melee_rpc(global_position, fwd, cur_h, is_bash)

func _broadcast_action_anim(action_id: int) -> void:
	if multiplayer.has_multiplayer_peer() and is_multiplayer_authority():
		_client_remote_action_anim_rpc.rpc(action_id)

@rpc("authority", "call_remote", "unreliable")
func _client_remote_action_anim_rpc(action_id: int) -> void:
	if action_id == 0:
		_anim_rig.trigger_melee()
	elif action_id == 1:
		_anim_rig.trigger_cast()
	elif action_id == 2:
		_anim_rig.trigger_wall_kick(-1.0)
	elif action_id == 3:
		_anim_rig.trigger_wall_kick(1.0)

@rpc("any_peer", "call_local", "reliable")
func _server_request_melee_rpc(origin: Vector3, fwd: Vector3, cur_h: float, is_bash: bool) -> void:
	if not _is_server_or_solo():
		return
	var sender_id: int = multiplayer.get_remote_sender_id() if multiplayer.has_multiplayer_peer() else 1
	if sender_id == 0:
		sender_id = get_multiplayer_authority()
	if _server_melee_cd_left > 0.05 or is_shield_slamming or is_bullet_tempest or is_bulldozer_charging:
		return
	var cd_mult: float = enraged_bash_cd_mult if (is_bash and is_enraged) else 1.0
	_server_melee_cd_left = melee_cd * cd_mult * 0.9

	var flat_fwd: Vector3 = Vector3(fwd.x, 0.0, fwd.z).normalized()
	if flat_fwd.length_squared() < 0.001:
		flat_fwd = Vector3.FORWARD
	var speed_ratio: float = clampf(cur_h / MELEE_SPEED_REFERENCE, 0.0, 1.5)
	var cone_r: float = lerpf(bash_min_radius, bash_max_radius, speed_ratio) if is_bash else melee_range
	var dmg: float = lerpf(bash_min_dmg, bash_max_dmg, speed_ratio) if is_bash else melee_dmg
	var min_dot: float = cos(deg_to_rad(melee_arc_deg * 0.5))
	if is_bash:
		min_dot *= 0.65

	# Server-authoritative PhysicsDirectSpaceState3D shape query
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var shape_q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = cone_r + 0.5
	shape_q.shape = sphere
	shape_q.transform = Transform3D(Basis.IDENTITY, origin + Vector3(0.0, 1.0, 0.0))
	shape_q.exclude = [get_rid()]
	var results: Array[Dictionary] = space.intersect_shape(shape_q, 32)

	var hit_ids: Dictionary = {}
	var hits: int = 0
	for res: Dictionary in results:
		var col: Object = res.get("collider")
		if col == null or not (col is Node3D) or not col.has_method("take_damage"):
			continue
		var iid: int = col.get_instance_id()
		if hit_ids.has(iid):
			continue
		var dpos: Vector3 = (col as Node3D).global_position
		var to_d: Vector3 = Vector3(dpos.x - origin.x, 0.0, dpos.z - origin.z)
		var dist: float = to_d.length()
		if dist > cone_r + 0.6 or absf(dpos.y - origin.y) > 2.8:
			continue
		var dot: float = to_d.normalized().dot(flat_fwd) if dist > 0.05 else 1.0
		if dist > 1.1 and dot < min_dot:
			continue
		hit_ids[iid] = true
		var kb_dir: Vector3 = to_d.normalized() if dist > 0.05 else flat_fwd
		var kb_spd: float = (14.5 + 8.0 * speed_ratio) if is_bash else 12.0
		col.call("take_damage", dmg, kb_dir * kb_spd + Vector3(0.0, 3.2, 0.0), false, 1.2 if is_bash else 0.35, dpos + Vector3(0.0, 1.1, 0.0), sender_id)
		hits += 1

	if hits > 0:
		notify_damage_dealt()

	if multiplayer.has_multiplayer_peer():
		_client_melee_confirm_rpc.rpc_id(sender_id, hits, is_bash, cone_r, dmg)
	else:
		_client_melee_confirm_rpc(hits, is_bash, cone_r, dmg)

@rpc("authority", "call_local", "reliable")
func _client_melee_confirm_rpc(hits: int, is_bash: bool, cone_r: float, dmg: float) -> void:
	if is_bash:
		_trigger_callout("SHIELD BASH (%.1fm · %d DMG)" % [cone_r, roundi(dmg)])
	elif hits > 0:
		_trigger_callout("MELEE HIT x%d!" % hits)
	if hits > 0:
		_hitstop_left = 0.045
		_shake_amt = maxf(_shake_amt, 0.28)
		_hitmarker_timer = 0.14

func _start_reload() -> void:
	reloading = true
	reload_left = float(hero["reload"])

func get_weapon_muzzle_pos(use_left: bool) -> Vector3:
	if hero_id == 0 and not use_left and _tank_gear.is_attached():
		var tip: Vector3 = _tank_gear.get_muzzle_world_pos()
		if tip != Vector3.ZERO:
			return tip
	if _skeleton != null and is_instance_valid(_skeleton):
		var w_name: String = "weapon_L" if use_left else "weapon_R"
		var h_name: String = "hand_L" if use_left else "hand_R"
		var w_idx: int = _skeleton.find_bone(w_name)
		var h_idx: int = _skeleton.find_bone(h_name)
		if w_idx >= 0:
			var w_world: Vector3 = (_skeleton.global_transform * _skeleton.get_bone_global_pose(w_idx)).origin
			var barrel_dir: Vector3 = -global_transform.basis.z
			if h_idx >= 0:
				var h_world: Vector3 = (_skeleton.global_transform * _skeleton.get_bone_global_pose(h_idx)).origin
				var diff: Vector3 = w_world - h_world
				if diff.length_squared() > 0.0004:
					barrel_dir = diff.normalized()
			var tip_len: float = 0.28 if hero_id == 1 else (0.42 if hero_id == 2 else 0.45)
			return w_world + barrel_dir * tip_len
	var right_flat: Vector3 = global_transform.basis.x
	right_flat.y = 0.0
	right_flat = right_flat.normalized()
	var side: float = -1.0 if use_left else 1.0
	return global_position + Vector3(0.0, 0.72 if state == State.SLIDING else 1.22, 0.0) + right_flat * (0.28 * side) - global_transform.basis.z * 0.45

func _fire_weapon() -> void:
	if not consume_ammo(1):
		_start_reload()
		return
	var ult_or_venom_gas: bool = (hero_id == 2 and (is_smoke_mode or venom_overdrive_left > 0.0))
	var venom_active: bool = (hero_id == 2 and venom_overdrive_left > 0.0)
	var rate_mult: float = (1.0 + venom_fire_rate_bonus) if venom_active else (1.18 if ult_or_venom_gas else 1.0)
	shot_cd = float(hero["fire_interval"]) / rate_mult
	var kick_pitch: float = 0.048 if hero_id == 0 else (0.015 if hero_id == 2 else 0.009)
	_recoil_pitch = minf(0.14, _recoil_pitch + kick_pitch)
	_shake_amt = maxf(_shake_amt, 0.20 if hero_id == 0 else (0.068 if hero_id == 2 else 0.042))
	if hero_id == 0:
		_fov_pulse = maxf(_fov_pulse, 3.2)

	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var cam_from: Vector3 = camera.global_position
	var cam_dir: Vector3 = -camera.global_transform.basis.z
	var cam_q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(cam_from, cam_from + cam_dir * 85.0)
	cam_q.collision_mask = 1 | 4
	cam_q.exclude = [get_rid()]
	var cam_hit: Dictionary = space.intersect_ray(cam_q)
	var aim_pt: Vector3 = (cam_hit["position"] as Vector3) if not cam_hit.is_empty() else (cam_from + cam_dir * 60.0)

	var right_flat: Vector3 = global_transform.basis.x
	right_flat.y = 0.0
	right_flat = right_flat.normalized()
	var muzzle: Vector3 = get_weapon_muzzle_pos(false)
	var base_dir: Vector3 = (aim_pt - muzzle).normalized()

	var pellets: int = int(hero["pellets"])
	var half_rad: float = deg_to_rad(float(hero["spread_deg"]) * (0.75 if state == State.SLIDING else 1.0) * 0.5)
	var hero_col: Color = hero["color"] as Color
	var dirs: PackedVector3Array = PackedVector3Array()
	for _i: int in range(pellets):
		var spread_dir: Vector3 = base_dir.rotated(Vector3.UP, randf_range(-half_rad, half_rad)).rotated(right_flat, randf_range(-half_rad, half_rad)).normalized()
		dirs.append(spread_dir)
		if hero_id == 0:
			var end_pt: Vector3 = muzzle + spread_dir * 45.0
			var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(muzzle, muzzle + spread_dir * 65.0)
			q.collision_mask = 1 | 4
			q.exclude = [get_rid()]
			var hit: Dictionary = space.intersect_ray(q)
			if not hit.is_empty():
				end_pt = hit["position"] as Vector3
				VfxManager.spawn_burst(get_parent(), end_pt, hero_col, 0.10, 0.42, 0.11)
			VfxManager.spawn_tracer(get_parent(), muzzle, end_pt, hero_col, 0.056, 0.095)

	if hero_id == 1:
		# Dual crossbows: alternate exact weapon_L / weapon_R bone muzzles, physical 55 m/s energy darts + dart tracers
		var use_left: bool = _left_crossbow_next
		_left_crossbow_next = not _left_crossbow_next
		var dps_muzzle: Vector3 = get_weapon_muzzle_pos(use_left)
		var dps_dir: Vector3 = (aim_pt - dps_muzzle).normalized()
		_anim_rig.trigger_recoil(use_left)
		VfxManager.spawn_muzzle_flash(get_parent(), dps_muzzle, dps_dir, hero_col, 0.85)
		var dps_spd: float = float(hero.get("proj_speed", 55.0))
		var dps_peer: int = get_multiplayer_authority()
		if not multiplayer.has_multiplayer_peer():
			_spawn_combat_projectile(dps_muzzle, dps_dir, dps_spd, float(hero["dmg"]) * run_dmg_mult, hero_col, dps_peer, false, 0.0, "dart")
		else:
			if not multiplayer.is_server():
				_spawn_combat_projectile(dps_muzzle, dps_dir, dps_spd, float(hero["dmg"]) * run_dmg_mult, hero_col, dps_peer, false, 0.0, "dart")
			_server_fire_projectile_rpc.rpc_id(1, dps_muzzle, dps_dir, dps_spd, hero_id, false, "dart")
	elif hero_id == 2:
		# Healer Heavy LMG: fires from exact weapon_R barrel; shoots toxic purple gas bullets during Ult (Smoke Form) or Venom Overdrive!
		var lmg_muzzle: Vector3 = get_weapon_muzzle_pos(false)
		var lmg_dir: Vector3 = (aim_pt - lmg_muzzle).normalized()
		lmg_dir = lmg_dir.rotated(Vector3.UP, randf_range(-half_rad, half_rad)).rotated(right_flat, randf_range(-half_rad, half_rad)).normalized()
		_anim_rig.trigger_recoil(false)
		var proj_spd: float = float(hero.get("proj_speed", 48.0)) * ((1.0 + venom_proj_speed_bonus) if venom_active else (1.15 if ult_or_venom_gas else 1.0))
		var p_style: String = "purple_gas" if ult_or_venom_gas else "lmg_needle"
		var p_col: Color = Color(0.66, 0.22, 1.0) if ult_or_venom_gas else hero_col
		if ult_or_venom_gas:
			VfxManager.spawn_purple_gas_puff(get_parent(), lmg_muzzle, lmg_dir * 2.4 + Vector3(0.0, 0.45, 0.0), 0.14, 0.56, 0.24)
			VfxManager.spawn_muzzle_flash(get_parent(), lmg_muzzle, lmg_dir, p_col, 1.05)
		else:
			VfxManager.spawn_muzzle_flash(get_parent(), lmg_muzzle, lmg_dir, p_col, 0.95)
		var my_peer: int = get_multiplayer_authority()
		if not multiplayer.has_multiplayer_peer():
			_spawn_combat_projectile(lmg_muzzle, lmg_dir, proj_spd, float(hero["dmg"]) * run_dmg_mult, p_col, my_peer, ult_or_venom_gas, 0.0, p_style)
		else:
			if not multiplayer.is_server():
				_spawn_combat_projectile(lmg_muzzle, lmg_dir, proj_spd, float(hero["dmg"]) * run_dmg_mult, p_col, my_peer, ult_or_venom_gas, 0.0, p_style)
			_server_fire_projectile_rpc.rpc_id(1, lmg_muzzle, lmg_dir, proj_spd, hero_id, ult_or_venom_gas, p_style)
	else:
		# Vanguard Axe-Shotgun: concussive twin-bore blast + pump-action rack!
		_anim_rig.trigger_recoil(false)
		_tank_gear.trigger_shot_pump()
		VfxManager.spawn_shotgun_blast_fx(get_parent(), muzzle, base_dir, hero_col)
		if multiplayer.has_multiplayer_peer():
			_server_fire_weapon_rpc.rpc_id(1, muzzle, dirs, hero_id)
		else:
			_server_fire_weapon_rpc(muzzle, dirs, hero_id)

	if ammo <= 0 and state != State.SLIDING:
		_start_reload()

func _spawn_combat_projectile(muzzle: Vector3, dir: Vector3, p_speed: float, p_dmg: float, p_col: Color, p_peer: int, venom_active: bool, p_corr_chance: float = 0.0, p_style: String = "lmg_needle") -> CombatProjectile:
	var proj: CombatProjectile = CombatProjectile.new()
	var p_dps: float = venom_dot_dps if venom_active else 0.0
	var p_dur: float = venom_dot_duration if venom_active else 0.0
	proj.setup(muzzle, dir, p_speed, p_dmg, p_col, self, p_peer, p_dps, p_dur, p_corr_chance, corruption_debuff_duration, p_style)
	get_parent().add_child(proj)
	return proj

@rpc("any_peer", "call_local", "reliable")
func _server_fire_projectile_rpc(muzzle: Vector3, dir: Vector3, p_speed: float, fired_hero_id: int, venom_active: bool, p_style: String = "lmg_needle") -> void:
	if not _is_server_or_solo():
		return
	var sender_id: int = multiplayer.get_remote_sender_id() if multiplayer.has_multiplayer_peer() else 1
	if sender_id == 0:
		sender_id = get_multiplayer_authority()
	var fired_hero: Dictionary = HeroRoster.get_hero(fired_hero_id)
	var p_dmg: float = float(fired_hero["dmg"]) * run_dmg_mult
	var p_col: Color = Color(0.66, 0.22, 1.0) if (p_style == "purple_gas" or venom_active) else (fired_hero["color"] as Color)
	_spawn_combat_projectile(muzzle, dir, p_speed, p_dmg, p_col, sender_id, venom_active, 0.0, p_style)
	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		_client_remote_projectile_rpc.rpc(muzzle, dir, p_speed, p_col, sender_id, p_style)

@rpc("any_peer", "call_remote", "unreliable")
func _client_remote_projectile_rpc(muzzle: Vector3, dir: Vector3, p_speed: float, p_col: Color, shooter_id: int, p_style: String = "lmg_needle") -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	if multiplayer.get_unique_id() == shooter_id or multiplayer.is_server():
		return
	_left_crossbow_next = not _left_crossbow_next
	_anim_rig.trigger_recoil(_left_crossbow_next if hero_id == 1 else false)
	VfxManager.spawn_muzzle_flash(get_parent(), muzzle, dir, p_col, 0.9)
	if p_style == "purple_gas":
		VfxManager.spawn_purple_gas_puff(get_parent(), muzzle, dir * 2.2 + Vector3(0.0, 0.4, 0.0), 0.14, 0.56, 0.24)
	_spawn_combat_projectile(muzzle, dir, p_speed, 0.0, p_col, shooter_id, false, 0.0, p_style)

func _server_notify_projectile_hit(attacker_peer: int, is_crit: bool) -> void:
	if not _is_server_or_solo():
		return
	notify_damage_dealt()
	if multiplayer.has_multiplayer_peer() and attacker_peer in multiplayer.get_peers():
		_client_hit_confirm_rpc.rpc_id(attacker_peer, is_crit)
	elif attacker_peer == (multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1):
		_client_hit_confirm_rpc(is_crit)

@rpc("any_peer", "call_local", "reliable")
func _server_fire_weapon_rpc(muzzle: Vector3, dirs: PackedVector3Array, fired_hero_id: int) -> void:
	if not _is_server_or_solo():
		return
	var sender_id: int = multiplayer.get_remote_sender_id() if multiplayer.has_multiplayer_peer() else 1
	if sender_id == 0:
		sender_id = get_multiplayer_authority()
	var fired_hero: Dictionary = HeroRoster.get_hero(fired_hero_id)
	var dmg: float = float(fired_hero["dmg"]) * run_dmg_mult
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var any_hit: bool = false
	var any_crit: bool = false
	var end_pts: PackedVector3Array = PackedVector3Array()

	for spread_dir: Vector3 in dirs:
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(muzzle, muzzle + spread_dir * 65.0)
		q.collision_mask = 1 | 4
		q.exclude = [get_rid()]
		var hit: Dictionary = space.intersect_ray(q)
		var end_pt: Vector3 = (hit["position"] as Vector3) if not hit.is_empty() else (muzzle + spread_dir * 45.0)
		end_pts.append(end_pt)
		if not hit.is_empty():
			var col: Object = hit.get("collider")
			if col != null and col.has_method("take_damage"):
				var is_crit: bool = col.has_method("is_point_crit") and bool(col.call("is_point_crit", end_pt))
				col.call("take_damage", dmg, spread_dir * (6.5 if fired_hero_id == 0 else 1.0), is_crit, 0.0, end_pt, sender_id)
				any_hit = true
				if is_crit:
					any_crit = true

	if any_hit:
		notify_damage_dealt()
		if multiplayer.has_multiplayer_peer():
			_client_hit_confirm_rpc.rpc_id(sender_id, any_crit)
		else:
			_client_hit_confirm_rpc(any_crit)
	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		_client_remote_tracers_rpc.rpc(muzzle, end_pts, fired_hero["color"] as Color, sender_id)

@rpc("authority", "call_local", "reliable")
func _client_hit_confirm_rpc(is_crit: bool) -> void:
	_hitmarker_timer = 0.16
	if is_crit:
		_crit_hitmarker_timer = 0.22
	if hero_id == 0:
		# Visceral 35ms hitstop & extra rumble when Vanguard's Axe-Shotgun connects!
		_hitstop_left = maxf(_hitstop_left, 0.035)
		_shake_amt = maxf(_shake_amt, 0.24)

@rpc("authority", "call_remote", "unreliable")
func _client_remote_tracers_rpc(muzzle: Vector3, end_pts: PackedVector3Array, col: Color, shooter_id: int) -> void:
	if multiplayer.get_unique_id() == shooter_id:
		return
	_anim_rig.trigger_recoil(false)
	_tank_gear.trigger_shot_pump()
	if end_pts.size() > 0:
		VfxManager.spawn_shotgun_blast_fx(get_parent(), muzzle, (end_pts[0] - muzzle).normalized(), col)
	for pt: Vector3 in end_pts:
		VfxManager.spawn_tracer(get_parent(), muzzle, pt, col, 0.054, 0.09)
		VfxManager.spawn_burst(get_parent(), pt, col, 0.10, 0.40, 0.11)

@rpc("any_peer", "call_local", "reliable")
func _server_start_parry_rpc() -> void:
	if not _is_server_or_solo():
		return
	if _server_parry_cd_left <= 0.05 and _server_parry_left <= 0.01:
		_server_parry_left = parry_window

@rpc("authority", "call_local", "reliable")
func _client_parry_success_rpc(is_projectile: bool) -> void:
	parry_window_left = 0.0
	parry_cd_left = parry_success_cd
	stamina_bars = minf(max_stamina_bars, stamina_bars + 1.0)
	melee_cd_left = 0.0
	if hero_id == 1:
		phase_blink_charges = mini(phase_blink_max_charges, phase_blink_charges + 1)
	_hitstop_left = 0.055
	_shake_amt = maxf(_shake_amt, 0.36)
	_fov_pulse = maxf(_fov_pulse, 5.0)
	_parry_flash_timer = 0.35
	_trigger_callout("PROJECTILE DEFLECTED! (+1 STAMINA · MELEE RESET)" if is_projectile else "PERFECT PARRY! (+1 STAMINA · MELEE RESET)")
	VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, 1.05, 0.0), Color(1.0, 0.86, 0.25), 0.35, 2.2, 0.28)
	VfxManager.spawn_popup(get_parent(), global_position + Vector3(0.0, 2.2, 0.0), "PARRY!", Color(1.0, 0.86, 0.25))

@rpc("authority", "call_local", "reliable")
func _client_callout_rpc(msg: String) -> void:
	_trigger_callout(msg)

func is_cc_immune() -> bool:
	return hero_id == 0 and is_enraged

func _apply_tank_kinetic_aggro(attacker: Node, owner_peer: int) -> void:
	if hero_id != 0:
		return
	kinetic_stacks = mini(kinetic_max_stacks, kinetic_stacks + 1)
	_kinetic_hold_left = kinetic_hold_time
	_kinetic_decay_left = kinetic_decay_interval
	if attacker != null and attacker.has_method("add_threat"):
		attacker.call("add_threat", owner_peer, kinetic_threat_gain)

func receive_hit(amount: float, attacker: Node = null, src_pos: Vector3 = Vector3.ZERO, is_projectile: bool = false, unblockable: bool = false) -> String:
	if not _is_server_or_solo():
		return "ignored"

	var active_hero: Dictionary = HeroRoster.get_hero(hero_id)
	var def_type: String = str(active_hero.get("defense", "parry"))
	var owner_peer: int = get_multiplayer_authority()
	var incoming_amt: float = amount

	# Phantom: Wraith Smoke is untargetable; Bullet Tempest evades 65% of hits
	if hero_id == 1 and amount > 0.0:
		if is_wraith_smoke:
			return "evaded"
		if is_bullet_tempest and randf() < bullet_tempest_evasion:
			VfxManager.spawn_popup(get_parent(), global_position + Vector3(0.0, 2.2, 0.0), "DODGE!", Color(0.74, 0.45, 1.0))
			if multiplayer.has_multiplayer_peer():
				_client_callout_rpc.rpc_id(owner_peer, "TEMPEST DODGE!")
			else:
				_client_callout_rpc("TEMPEST DODGE!")
			return "evaded"

	# Perfect Parry (DPS & Healer): server checks authoritative _server_parry_left (or local parry_window_left in solo/unit calls)
	if not unblockable and def_type == "parry" and (_server_parry_left > 0.0 or parry_window_left > 0.0):
		_server_parry_left = 0.0
		_server_parry_cd_left = parry_success_cd
		if not is_projectile and attacker != null and attacker.has_method("take_damage"):
			attacker.call("take_damage", 0.0, Vector3.ZERO, false, parry_stagger_sec, global_position, owner_peer)
		if multiplayer.has_multiplayer_peer():
			_client_parry_success_rpc.rpc_id(owner_peer, is_projectile)
		else:
			_client_parry_success_rpc(is_projectile)
		return "parried"

	# Tank Heavy Block: 120 deg frontal arc absorbs 100%, drains 500 ShieldMeter (4.0s lockout if broken)
	if not unblockable and def_type == "block" and is_blocking and block_lockout_left <= 0.01 and shield_meter > 0.5:
		var fwd: Vector3 = -global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var to_src: Vector3 = Vector3(src_pos.x - global_position.x, 0.0, src_pos.z - global_position.z)
		var min_dot: float = cos(deg_to_rad(block_arc_deg * 0.5))
		var is_frontal: bool = to_src.length_squared() < 0.05 or to_src.normalized().dot(fwd) >= min_dot
		if is_frontal:
			var absorbed: float = minf(shield_meter, amount)
			shield_meter = maxf(0.0, shield_meter - amount)
			amount = maxf(0.0, amount - absorbed)
			block_regen_delay_left = shield_regen_delay
			if absorbed > 0.0:
				_apply_tank_kinetic_aggro(attacker, owner_peer)
			var blk_msg: String = "BLOCKED! (%d / %d)" % [roundi(shield_meter), roundi(shield_meter_max)]
			if shield_meter <= 0.01:
				shield_meter = 0.0
				is_blocking = false
				block_lockout_left = shield_break_lockout
				blk_msg = "SHIELD BROKEN! LOCKED %.1fs" % shield_break_lockout
			if multiplayer.has_multiplayer_peer():
				_client_callout_rpc.rpc_id(owner_peer, blk_msg)
			else:
				_client_callout_rpc(blk_msg)
			_tank_gear.trigger_shield_hit()
			VfxManager.spawn_burst(get_parent(), global_position + fwd * 0.8 + Vector3(0.0, 1.05, 0.0), Color(0.45, 0.88, 1.0), 0.25, 1.5, 0.22)
			if amount <= 0.01:
				return "blocked"

	if incoming_amt > 0.0 and hero_id == 0 and amount > 0.0:
		_apply_tank_kinetic_aggro(attacker, owner_peer)

	# Shared Overshield absorbs incoming damage before base HP
	if overshield > 0.0 and amount > 0.0:
		var os_absorbed: float = minf(overshield, amount)
		overshield = maxf(0.0, overshield - os_absorbed)
		amount = maxf(0.0, amount - os_absorbed)

	if amount > 0.0:
		hp = maxf(0.0, hp - amount)
		if hp <= 0.0:
			hp = max_hp
			if multiplayer.has_multiplayer_peer():
				_client_callout_rpc.rpc_id(owner_peer, "GYM AUTO-RESPAWN")
			else:
				_client_callout_rpc("GYM AUTO-RESPAWN")
	_shake_amt = maxf(_shake_amt, 0.25)
	return "hit"

func start_bulldozer_charge() -> void:
	if hero_id != 0 or is_bulldozer_charging or is_shield_slamming or _bulldozer_cd_left > 0.01:
		return
	is_bulldozer_charging = true
	_bulldozer_left = bulldozer_duration
	_bulldozer_cd_left = bulldozer_cd
	is_blocking = false
	reloading = false
	state = State.NORMAL
	var fwd: Vector3 = -global_transform.basis.z
	fwd.y = 0.0
	_bulldozer_dir = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
	_fov_pulse = maxf(_fov_pulse, 5.5)
	_trigger_callout("BULLDOZER CHARGE!")
	if multiplayer.has_multiplayer_peer():
		_server_start_bulldozer_rpc.rpc_id(1)
	else:
		_server_start_bulldozer_rpc()

func _process_bulldozer_charge(delta: float, wish_dir: Vector3) -> void:
	_bulldozer_left -= delta
	var steer_target: Vector3 = -global_transform.basis.z
	steer_target.y = 0.0
	if wish_dir != Vector3.ZERO:
		steer_target = (steer_target + wish_dir * 0.45)
		steer_target.y = 0.0
	if steer_target.length_squared() > 0.001:
		steer_target = steer_target.normalized()
		_bulldozer_dir = _bulldozer_dir.slerp(steer_target, clampf(bulldozer_steer_rate * delta, 0.0, 1.0)).normalized()

	var charge_spd: float = run_speed * _get_effective_speed_mult() * bulldozer_speed_mult
	velocity.x = _bulldozer_dir.x * charge_spd
	velocity.z = _bulldozer_dir.z * charge_spd
	if not is_on_floor():
		velocity.y -= gravity * delta

	if _is_server_or_solo():
		_apply_bulldozer_funnel_server(global_position, _bulldozer_dir, charge_spd)
	elif multiplayer.has_multiplayer_peer():
		_server_bulldozer_funnel_rpc.rpc_id(1, global_position, _bulldozer_dir, charge_spd)

func _post_bulldozer_physics_step() -> void:
	var hit_wall: bool = false
	for i: int in range(get_slide_collision_count()):
		var col: KinematicCollision3D = get_slide_collision(i)
		var n: Vector3 = col.get_normal()
		if absf(n.y) < 0.45 and n.dot(_bulldozer_dir) < -0.35:
			var collider: Object = col.get_collider()
			if collider == null or not collider.has_method("set_carry_velocity"):
				hit_wall = true
				break
	if hit_wall or _bulldozer_left <= 0.0:
		_end_bulldozer_charge(hit_wall)

func _end_bulldozer_charge(hit_wall: bool) -> void:
	is_bulldozer_charging = false
	_bulldozer_left = 0.0
	if _is_server_or_solo():
		_apply_bulldozer_funnel_server(global_position, _bulldozer_dir, 0.0)
	elif multiplayer.has_multiplayer_peer():
		_server_bulldozer_funnel_rpc.rpc_id(1, global_position, _bulldozer_dir, 0.0)
	VfxManager.spawn_burst(get_parent(), global_position + _bulldozer_dir * bulldozer_carry_dist + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.62, 0.22), 0.35, 2.4, 0.24)
	_shake_amt = maxf(_shake_amt, 0.32 if hit_wall else 0.16)

@rpc("any_peer", "call_local", "reliable")
func _server_start_bulldozer_rpc() -> void:
	if not _is_server_or_solo():
		return
	if _server_bulldozer_cd_left <= 0.05:
		_server_bulldozer_cd_left = bulldozer_cd * 0.9

@rpc("any_peer", "call_local", "unreliable")
func _server_bulldozer_funnel_rpc(origin: Vector3, fwd: Vector3, charge_spd: float) -> void:
	if not _is_server_or_solo():
		return
	_apply_bulldozer_funnel_server(origin, fwd, charge_spd)

func _apply_bulldozer_funnel_server(origin: Vector3, fwd: Vector3, charge_spd: float) -> void:
	var flat_fwd: Vector3 = Vector3(fwd.x, 0.0, fwd.z).normalized()
	if flat_fwd.length_squared() < 0.001:
		flat_fwd = Vector3.FORWARD
	var funnel_pt: Vector3 = origin + flat_fwd * bulldozer_carry_dist

	var hit_bodies: Dictionary = {}
	for body: Node3D in bulldozer_hitbox.get_overlapping_bodies():
		if body != null and body.has_method("set_carry_velocity"):
			hit_bodies[body.get_instance_id()] = body

	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var shape_q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 2.0
	shape_q.shape = sphere
	shape_q.transform = Transform3D(Basis.IDENTITY, origin + flat_fwd * 1.35 + Vector3(0.0, 1.0, 0.0))
	shape_q.exclude = [get_rid()]
	for res: Dictionary in space.intersect_shape(shape_q, 16):
		var col: Object = res.get("collider")
		if col != null and (col is Node3D) and col.has_method("set_carry_velocity"):
			hit_bodies[col.get_instance_id()] = col

	for key: Variant in hit_bodies.keys():
		var enemy: Node3D = hit_bodies[key] as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var to_funnel: Vector3 = Vector3(funnel_pt.x - enemy.global_position.x, 0.0, funnel_pt.z - enemy.global_position.z)
		var carry_vel: Vector3 = flat_fwd * charge_spd + to_funnel * 8.5
		enemy.call("set_carry_velocity", carry_vel, 0.14)

func start_shield_slam() -> void:
	if hero_id != 0 or is_shield_slamming or _shield_slam_cd_left > 0.01:
		return
	if is_bulldozer_charging:
		is_bulldozer_charging = false
		_bulldozer_left = 0.0
	is_shield_slamming = true
	_shield_slam_windup_left = shield_slam_windup
	_shield_slam_cd_left = shield_slam_cd
	is_blocking = false
	reloading = false
	state = State.NORMAL
	var fwd: Vector3 = -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
	velocity.y = shield_slam_hop_vel
	velocity.x = fwd.x * 4.2
	velocity.z = fwd.z * 4.2
	_fov_pulse = maxf(_fov_pulse, 4.5)
	_trigger_callout("SHIELD SLAM!")
	if multiplayer.has_multiplayer_peer():
		_server_start_shield_slam_rpc.rpc_id(1)
	else:
		_server_start_shield_slam_rpc()

func _process_shield_slam(delta: float, wish_dir: Vector3) -> void:
	_shield_slam_windup_left -= delta
	velocity.y -= gravity * delta
	if _shield_slam_windup_left <= 0.0:
		velocity.y = minf(velocity.y, -18.0)
	if wish_dir != Vector3.ZERO:
		velocity.x = lerpf(velocity.x, wish_dir.x * run_speed * 0.65, clampf(delta * 6.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, wish_dir.z * run_speed * 0.65, clampf(delta * 6.0, 0.0, 1.0))

func _post_shield_slam_physics_step() -> void:
	if _shield_slam_windup_left <= 0.0 and is_on_floor():
		_execute_shield_slam_impact()

func _execute_shield_slam_impact() -> void:
	is_shield_slamming = false
	var fwd: Vector3 = -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
	_shake_amt = maxf(_shake_amt, 0.55)
	_fov_pulse = maxf(_fov_pulse, 6.0)
	VfxManager.spawn_cone_arc(get_parent(), global_position + Vector3(0.0, 0.25, 0.0), fwd, shield_slam_range, shield_slam_arc_deg, Color(1.0, 0.55, 0.16), 0.35)
	if multiplayer.has_multiplayer_peer():
		_server_shield_slam_impact_rpc.rpc_id(1, global_position, fwd)
	else:
		_server_shield_slam_impact_rpc(global_position, fwd)

@rpc("any_peer", "call_local", "reliable")
func _server_start_shield_slam_rpc() -> void:
	if not _is_server_or_solo():
		return
	if _server_shield_slam_cd_left <= 0.05:
		_server_shield_slam_cd_left = shield_slam_cd * 0.9

@rpc("any_peer", "call_local", "reliable")
func _server_shield_slam_impact_rpc(origin: Vector3, fwd: Vector3) -> void:
	if not _is_server_or_solo():
		return
	var sender_id: int = multiplayer.get_remote_sender_id() if multiplayer.has_multiplayer_peer() else 1
	if sender_id == 0:
		sender_id = get_multiplayer_authority()
	var flat_fwd: Vector3 = Vector3(fwd.x, 0.0, fwd.z).normalized()
	if flat_fwd.length_squared() < 0.001:
		flat_fwd = Vector3.FORWARD
	var min_dot: float = cos(deg_to_rad(shield_slam_arc_deg * 0.5))

	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var shape_q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = shield_slam_range + 0.5
	shape_q.shape = sphere
	shape_q.transform = Transform3D(Basis.IDENTITY, origin + Vector3(0.0, 1.0, 0.0))
	shape_q.exclude = [get_rid()]

	var hit_ids: Dictionary = {}
	var hits: int = 0
	for res: Dictionary in space.intersect_shape(shape_q, 32):
		var col: Object = res.get("collider")
		if col == null or not (col is Node3D) or not col.has_method("take_damage"):
			continue
		var iid: int = col.get_instance_id()
		if hit_ids.has(iid):
			continue
		var dpos: Vector3 = (col as Node3D).global_position
		var to_d: Vector3 = Vector3(dpos.x - origin.x, 0.0, dpos.z - origin.z)
		var dist: float = to_d.length()
		if dist > shield_slam_range + 0.6 or absf(dpos.y - origin.y) > 3.2:
			continue
		var dot: float = to_d.normalized().dot(flat_fwd) if dist > 0.05 else 1.0
		if dist > 1.2 and dot < min_dot:
			continue
		hit_ids[iid] = true
		var kb_dir: Vector3 = to_d.normalized() if dist > 0.05 else flat_fwd
		col.call("take_damage", shield_slam_dmg, kb_dir * 8.0 + Vector3(0.0, 5.5, 0.0), false, shield_slam_stun_sec, dpos + Vector3(0.0, 1.1, 0.0), sender_id)
		hits += 1

	var msg: String = "SHIELD SLAM STUNNED %d (%.1fs)!" % [hits, shield_slam_stun_sec] if hits > 0 else "SHIELD SLAM!"
	if multiplayer.has_multiplayer_peer():
		_client_callout_rpc.rpc_id(sender_id, msg)
	else:
		_client_callout_rpc(msg)
	if hits > 0:
		if multiplayer.has_multiplayer_peer():
			_client_hit_confirm_rpc.rpc_id(sender_id, false)
		else:
			_client_hit_confirm_rpc(false)

func activate_enraged_aegis() -> void:
	if hero_id != 0 or _enraged_cd_left > 0.01:
		return
	_enraged_cd_left = enraged_cd
	is_enraged = true
	kinetic_stacks = kinetic_max_stacks
	_fov_pulse = maxf(_fov_pulse, 7.0)
	_shake_amt = maxf(_shake_amt, 0.38)
	_trigger_callout("ENRAGED AEGIS! (+40% TEAM OVERSHIELD)")
	VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, 1.1, 0.0), Color(1.0, 0.85, 0.20), 0.5, 4.5, 0.36)
	if multiplayer.has_multiplayer_peer():
		_server_activate_enraged_aegis_rpc.rpc_id(1)
	else:
		_server_activate_enraged_aegis_rpc()

@rpc("any_peer", "call_local", "reliable")
func _server_activate_enraged_aegis_rpc() -> void:
	if not _is_server_or_solo() or hero_id != 0:
		return
	if _server_enraged_cd_left > 0.05:
		return
	_server_enraged_cd_left = enraged_cd * 0.9
	is_enraged = true
	_enraged_left = enraged_duration
	kinetic_stacks = kinetic_max_stacks
	_kinetic_hold_left = kinetic_hold_time
	var os_amt: float = max_hp * enraged_overshield_pct
	for p: Node in get_tree().get_nodes_in_group("player"):
		if p != null and is_instance_valid(p) and p.has_method("grant_overshield"):
			p.call("grant_overshield", os_amt, enraged_duration)

func _get_aim_ground_point(max_dist: float, fallback_dist: float = 6.0) -> Vector3:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var cam_from: Vector3 = camera.global_position
	var cam_dir: Vector3 = -camera.global_transform.basis.z
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(cam_from, cam_from + cam_dir * max_dist)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	var target: Vector3 = Vector3.ZERO
	if not hit.is_empty():
		var n: Vector3 = hit["normal"] as Vector3
		var pt: Vector3 = hit["position"] as Vector3
		if n.y >= 0.65:
			return pt
		target = pt
	else:
		var fwd: Vector3 = -global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
		target = global_position + fwd * fallback_dist

	var down_q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(target + Vector3(0.0, 2.0, 0.0), target + Vector3(0.0, -18.0, 0.0))
	down_q.collision_mask = 1
	down_q.exclude = [get_rid()]
	var down_hit: Dictionary = space.intersect_ray(down_q)
	if not down_hit.is_empty():
		return down_hit["position"] as Vector3
	return Vector3(target.x, global_position.y, target.z)

func cast_vine_mend() -> void:
	if hero_id != 2 or is_smoke_mode or _vine_mend_cd_left > 0.01:
		return
	_vine_mend_cd_left = vine_mend_cd
	_anim_rig.trigger_cast()
	_broadcast_action_anim(1)
	var pt: Vector3 = _get_aim_ground_point(24.0, 5.0)
	_trigger_callout("VINE MEND! (+%d%% MAX HP)" % roundi(vine_mend_heal_pct * 100.0))
	if multiplayer.has_multiplayer_peer():
		_server_cast_vine_mend_rpc.rpc_id(1, pt)
	else:
		_server_cast_vine_mend_rpc(pt)

@rpc("any_peer", "call_local", "reliable")
func _server_cast_vine_mend_rpc(pt: Vector3) -> void:
	if not _is_server_or_solo():
		return
	var sender_id: int = multiplayer.get_remote_sender_id() if multiplayer.has_multiplayer_peer() else 1
	if sender_id == 0:
		sender_id = get_multiplayer_authority()
	_entity_seq += 1
	var zone_name: String = "VineMend_%d_%d" % [sender_id, _entity_seq]
	if multiplayer.has_multiplayer_peer():
		_client_spawn_vine_mend_rpc.rpc(zone_name, pt, sender_id)
	else:
		_client_spawn_vine_mend_rpc(zone_name, pt, sender_id)

@rpc("authority", "call_local", "reliable")
func _client_spawn_vine_mend_rpc(zone_name: String, pt: Vector3, owner_peer: int) -> void:
	var zone: VineMendZone = VineMendZone.new()
	zone.name = zone_name
	zone.setup(pt, vine_mend_radius, vine_mend_heal_pct, owner_peer)
	get_parent().add_child(zone)

func cast_living_wall() -> void:
	if hero_id != 2 or is_smoke_mode or _living_wall_cd_left > 0.01:
		return
	_living_wall_cd_left = living_wall_cd
	_anim_rig.trigger_cast()
	_broadcast_action_anim(1)
	var pt: Vector3 = _get_aim_ground_point(14.0, 4.5)
	var wall_yaw: float = rotation.y
	_trigger_callout("LIVING WALL! (%d HP)" % roundi(living_wall_hp))
	if multiplayer.has_multiplayer_peer():
		_server_cast_living_wall_rpc.rpc_id(1, pt, wall_yaw)
	else:
		_server_cast_living_wall_rpc(pt, wall_yaw)

@rpc("any_peer", "call_local", "reliable")
func _server_cast_living_wall_rpc(pt: Vector3, wall_yaw: float) -> void:
	if not _is_server_or_solo():
		return
	var sender_id: int = multiplayer.get_remote_sender_id() if multiplayer.has_multiplayer_peer() else 1
	if sender_id == 0:
		sender_id = get_multiplayer_authority()
	_entity_seq += 1
	var wall_name: String = "LivingWall_%d_%d" % [sender_id, _entity_seq]
	if multiplayer.has_multiplayer_peer():
		_client_spawn_living_wall_rpc.rpc(wall_name, pt, wall_yaw)
	else:
		_client_spawn_living_wall_rpc(wall_name, pt, wall_yaw)

@rpc("authority", "call_local", "reliable")
func _client_spawn_living_wall_rpc(wall_name: String, pt: Vector3, wall_yaw: float) -> void:
	var wall: LivingWall = LivingWall.new()
	wall.name = wall_name
	wall.setup(pt, wall_yaw, living_wall_width, living_wall_height, living_wall_hp, living_wall_duration)
	get_parent().add_child(wall)

func cast_updraft_dash() -> void:
	if hero_id != 2 or is_smoke_mode or _updraft_cd_left > 0.01:
		return
	_updraft_cd_left = updraft_dash_cd
	state = State.NORMAL
	velocity.y = updraft_velocity_y
	_fov_pulse = maxf(_fov_pulse, 5.0)
	_trigger_callout("UPDRAFT DASH!")
	VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, 0.3, 0.0), Color(0.28, 0.94, 0.56), 0.35, 2.2, 0.28)

func _sweep_blink(dir: Vector3) -> Vector3:
	var travel: Vector3 = dir * phase_blink_distance
	var col: KinematicCollision3D = KinematicCollision3D.new()
	if test_move(global_transform, travel, col, 0.04):
		travel = col.get_travel() - dir * 0.06
		if travel.dot(dir) < 0.0:
			travel = Vector3.ZERO
	return travel

func cast_phase_blink() -> void:
	if hero_id != 1 or phase_blink_charges <= 0 or is_bullet_tempest:
		return
	var in_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var aim: Vector3 = -camera.global_transform.basis.z
	var blink_dir: Vector3 = aim
	if in_vec.y > 0.1 or absf(in_vec.x) > 0.5:
		var cam_fwd: Vector3 = aim
		cam_fwd.y = 0.0
		cam_fwd = cam_fwd.normalized() if cam_fwd.length_squared() > 0.001 else Vector3.FORWARD
		var cam_right: Vector3 = cam_fwd.cross(Vector3.UP).normalized()
		blink_dir = (cam_right * in_vec.x + cam_fwd * -in_vec.y).normalized()
	if blink_dir.length_squared() < 0.001:
		blink_dir = aim
	var start_pos: Vector3 = global_position
	var travel: Vector3 = _sweep_blink(blink_dir)
	if travel.length() < 0.4 and blink_dir.y < -0.05:
		# Aimed into the floor: slide the blink along the ground instead
		var flat_dir: Vector3 = Vector3(blink_dir.x, 0.0, blink_dir.z)
		if flat_dir.length_squared() > 0.001:
			blink_dir = flat_dir.normalized()
			travel = _sweep_blink(blink_dir)
	if travel.length() < 0.4:
		_trigger_callout("BLINK BLOCKED")
		return
	if phase_blink_charges >= phase_blink_max_charges:
		_phase_blink_recharge_left = phase_blink_recharge
	phase_blink_charges -= 1
	VfxManager.spawn_burst(get_parent(), start_pos + Vector3(0.0, 1.0, 0.0), Color(0.62, 0.34, 1.0), 0.30, 2.4, 0.25)
	global_position = start_pos + travel
	VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), Color(0.36, 0.88, 1.0), 0.30, 2.4, 0.25)
	_fov_pulse = maxf(_fov_pulse, 6.0)
	_shake_amt = maxf(_shake_amt, 0.16)
	_trigger_callout("PHASE BLINK! (%d / %d)" % [phase_blink_charges, phase_blink_max_charges])

func activate_wraith_smoke() -> void:
	if hero_id != 1 or is_wraith_smoke or _wraith_smoke_cd_left > 0.01 or is_bullet_tempest:
		return
	_wraith_smoke_cd_left = wraith_smoke_cd
	is_wraith_smoke = true
	_wraith_smoke_left = wraith_smoke_duration
	_wraith_corrupted_ids.clear()
	_fov_pulse = maxf(_fov_pulse, 5.0)
	_trigger_callout("WRAITH SMOKE! (UNTARGETABLE · +25% SPD)")
	VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), Color(0.54, 0.24, 0.88), 0.45, 3.0, 0.30)
	if multiplayer.has_multiplayer_peer():
		_server_activate_wraith_rpc.rpc_id(1)
	else:
		_server_activate_wraith_rpc()

@rpc("any_peer", "call_local", "reliable")
func _server_activate_wraith_rpc() -> void:
	if not _is_server_or_solo() or hero_id != 1:
		return
	if _server_wraith_smoke_cd_left > 0.05:
		return
	_server_wraith_smoke_cd_left = wraith_smoke_cd * 0.9
	is_wraith_smoke = true
	_wraith_smoke_left = wraith_smoke_duration
	_wraith_corrupted_ids.clear()

func cancel_wraith_smoke() -> void:
	if not is_wraith_smoke:
		return
	is_wraith_smoke = false
	_wraith_smoke_left = 0.0
	_wraith_corrupted_ids.clear()
	_trigger_callout("WRAITH BROKEN")
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		_server_cancel_wraith_rpc.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func _server_cancel_wraith_rpc() -> void:
	if not _is_server_or_solo() or hero_id != 1:
		return
	is_wraith_smoke = false
	_wraith_smoke_left = 0.0
	_wraith_corrupted_ids.clear()

func _apply_wraith_smoke_overlaps_server(origin: Vector3) -> void:
	if not _is_server_or_solo():
		return
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = 1.35
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, origin + Vector3(0.0, 1.0, 0.0))
	q.collision_mask = 4
	q.collide_with_bodies = true
	var results: Array[Dictionary] = get_world_3d().direct_space_state.intersect_shape(q, 16)
	for r: Dictionary in results:
		var collider: Object = r.get("collider") as Object
		if collider == null or not collider.has_method("apply_corruption"):
			continue
		var cid: int = collider.get_instance_id()
		if _wraith_corrupted_ids.has(cid):
			continue
		_wraith_corrupted_ids[cid] = true
		collider.call("apply_corruption", corruption_debuff_duration)
		if collider is Node3D:
			VfxManager.spawn_popup(get_parent(), (collider as Node3D).global_position + Vector3(0.0, 2.2, 0.0), "CORRUPTED", Color(0.82, 0.42, 1.0))

@rpc("any_peer", "call_remote", "unreliable")
func _server_wraith_overlap_probe_rpc(origin: Vector3) -> void:
	if not _is_server_or_solo() or hero_id != 1 or not is_wraith_smoke:
		return
	if multiplayer.has_multiplayer_peer() and multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	if origin.distance_to(global_position) > 8.0:
		return
	_apply_wraith_smoke_overlaps_server(origin)

func activate_killstreak_overdrive() -> void:
	if hero_id != 1 or is_overdrive or momentum_meter < momentum_meter_max - 0.01:
		return
	momentum_meter = 0.0
	is_overdrive = true
	_overdrive_left = overdrive_duration
	_fov_pulse = maxf(_fov_pulse, 7.0)
	_shake_amt = maxf(_shake_amt, 0.28)
	_trigger_callout("KILLSTREAK OVERDRIVE! (+30% SPD · SLIDE GRIP -50%)")
	VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.72, 0.24), 0.45, 3.2, 0.30)
	if multiplayer.has_multiplayer_peer():
		_server_activate_overdrive_rpc.rpc_id(1)
	else:
		_server_activate_overdrive_rpc()

@rpc("any_peer", "call_local", "reliable")
func _server_activate_overdrive_rpc() -> void:
	if not _is_server_or_solo() or hero_id != 1:
		return
	if multiplayer.has_multiplayer_peer() and multiplayer.get_remote_sender_id() == 0 and not is_multiplayer_authority():
		return
	if not is_overdrive_authorized_server():
		return
	momentum_meter = 0.0
	is_overdrive = true
	_overdrive_left = overdrive_duration

func is_overdrive_authorized_server() -> bool:
	# Solo / host-local calls already zeroed the meter in activate_killstreak_overdrive(), so accept when the
	# local activation flag is set; remote peers are accepted when the server-side meter was full.
	return is_overdrive or momentum_meter >= momentum_meter_max - 0.01

func activate_bullet_tempest() -> void:
	if hero_id != 1 or is_bullet_tempest or _bullet_tempest_cd_left > 0.01:
		return
	_bullet_tempest_cd_left = bullet_tempest_cd
	is_bullet_tempest = true
	_bullet_tempest_left = bullet_tempest_duration
	_tempest_fire_accum = 0.0
	if is_wraith_smoke:
		is_wraith_smoke = false
		_wraith_smoke_left = 0.0
	state = State.NORMAL
	_fov_pulse = maxf(_fov_pulse, 8.0)
	_shake_amt = maxf(_shake_amt, 0.34)
	_trigger_callout("BULLET TEMPEST! (65% EVASION)")
	VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), Color(0.74, 0.45, 1.0), 0.55, 4.0, 0.35)
	if multiplayer.has_multiplayer_peer():
		_server_activate_tempest_rpc.rpc_id(1)
	else:
		_server_activate_tempest_rpc()

@rpc("any_peer", "call_local", "reliable")
func _server_activate_tempest_rpc() -> void:
	if not _is_server_or_solo() or hero_id != 1:
		return
	if _server_bullet_tempest_cd_left > 0.05:
		return
	_server_bullet_tempest_cd_left = bullet_tempest_cd * 0.9
	is_bullet_tempest = true
	_bullet_tempest_left = bullet_tempest_duration
	_tempest_fire_accum = 0.0
	is_wraith_smoke = false
	_wraith_smoke_left = 0.0

func _fire_bullet_tempest_volley_server() -> void:
	if not _is_server_or_solo():
		return
	var origin: Vector3 = global_position + Vector3(0.0, 1.2, 0.0)
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = bullet_tempest_range
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, origin)
	q.collision_mask = 4
	q.collide_with_bodies = true
	var results: Array[Dictionary] = get_world_3d().direct_space_state.intersect_shape(q, 24)
	var targets: Array[Node3D] = []
	for r: Dictionary in results:
		var c: Node3D = r.get("collider") as Node3D
		if c != null and c.has_method("take_damage"):
			targets.append(c)
	var dir: Vector3
	if targets.is_empty():
		var ang: float = float(_tempest_target_cursor) * 0.9
		dir = Vector3(sin(ang), 0.0, cos(ang))
	else:
		var tgt: Node3D = targets[_tempest_target_cursor % targets.size()]
		dir = ((tgt.global_position + Vector3(0.0, 1.0, 0.0)) - origin).normalized()
	_tempest_target_cursor += 1
	var side: float = -1.0 if (_tempest_target_cursor % 2 == 0) else 1.0
	var flat_right: Vector3 = dir.cross(Vector3.UP)
	flat_right = flat_right.normalized() if flat_right.length_squared() > 0.001 else Vector3.RIGHT
	var muzzle: Vector3 = origin + flat_right * 0.30 * side
	var spd: float = float(hero.get("proj_speed", 55.0))
	var col: Color = Color(0.74, 0.45, 1.0)
	var peer: int = get_multiplayer_authority()
	_spawn_combat_projectile(muzzle, dir, spd, float(hero["dmg"]) * run_dmg_mult, col, peer, false, bullet_tempest_corruption_chance, "dart")
	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		_client_remote_projectile_rpc.rpc(muzzle, dir, spd, col, 0, "dart")

func activate_smoke_form() -> void:
	if hero_id != 2 or is_smoke_mode or _smoke_form_cd_left > 0.01:
		return
	_smoke_form_cd_left = smoke_form_cd
	is_smoke_mode = true
	_smoke_mode_left = smoke_form_duration
	state = State.NORMAL
	is_combat_hovering = false
	floor_snap_length = 0.0
	_fov_pulse = maxf(_fov_pulse, 6.5)
	_shake_amt = maxf(_shake_amt, 0.30)
	_trigger_callout("SMOKE FORM! (+35% SPD · GLIDE)")
	VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), Color(0.54, 0.24, 0.88), 0.45, 3.6, 0.32)
	if multiplayer.has_multiplayer_peer():
		_server_activate_smoke_form_rpc.rpc_id(1)
	else:
		_server_activate_smoke_form_rpc()

@rpc("any_peer", "call_local", "reliable")
func _server_activate_smoke_form_rpc() -> void:
	if not _is_server_or_solo() or hero_id != 2:
		return
	if _server_smoke_form_cd_left > 0.05:
		return
	_server_smoke_form_cd_left = smoke_form_cd * 0.9
	is_smoke_mode = true
	_smoke_mode_left = smoke_form_duration
	floor_snap_length = 0.0

func _process_smoke_hover(delta: float, wish_dir: Vector3) -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(global_position + Vector3(0.0, 0.9, 0.0), global_position + Vector3(0.0, -3.5, 0.0))
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		var floor_y: float = (hit["position"] as Vector3).y
		var desired_y: float = floor_y + smoke_hover_height
		velocity.y = clampf((desired_y - global_position.y) * 14.0, -8.0, 8.0)
	else:
		velocity.y = maxf(velocity.y - gravity * 0.35 * delta, -4.0)

	var spd_mult: float = _get_effective_speed_mult()
	var target_spd: float = run_speed * spd_mult
	var horiz_vel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if _dash_timer > 0.0:
		target_spd = maxf(target_spd, dash_speed * spd_mult)
	if wish_dir != Vector3.ZERO:
		horiz_vel = horiz_vel.lerp(wish_dir * target_spd, clampf(ground_accel * 1.35 * delta, 0.0, 1.0))
	else:
		horiz_vel = horiz_vel.lerp(Vector3.ZERO, clampf(ground_decel * 0.85 * delta, 0.0, 1.0))
	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.z

func cast_smoke_blade() -> void:
	if hero_id != 2 or not is_smoke_mode or _phantom_slice_cd_left > 0.01:
		return
	_phantom_slice_cd_left = phantom_slice_cd
	_anim_rig.trigger_cast()
	_broadcast_action_anim(1)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var cam_from: Vector3 = camera.global_position
	var cam_dir: Vector3 = -camera.global_transform.basis.z
	var cam_q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(cam_from, cam_from + cam_dir * 85.0)
	cam_q.collision_mask = 1 | 4
	cam_q.exclude = [get_rid()]
	var cam_hit: Dictionary = space.intersect_ray(cam_q)
	var aim_pt: Vector3 = (cam_hit["position"] as Vector3) if not cam_hit.is_empty() else (cam_from + cam_dir * 40.0)

	var origin: Vector3 = global_position + Vector3(0.0, 1.05, 0.0)
	var dir: Vector3 = (aim_pt - origin).normalized()
	if dir.length_squared() < 0.001:
		dir = -global_transform.basis.z
		dir.y = 0.0
		dir = dir.normalized()
	var spawn_pos: Vector3 = origin + dir * 0.85

	_fov_pulse = maxf(_fov_pulse, 5.0)
	_shake_amt = maxf(_shake_amt, 0.18)
	_trigger_callout("SMOKE BLADE!")
	VfxManager.spawn_burst(get_parent(), spawn_pos, Color(0.42, 0.96, 0.62), 0.30, 1.8, 0.20)

	var my_peer: int = get_multiplayer_authority()
	if not multiplayer.has_multiplayer_peer():
		_spawn_smoke_blade(spawn_pos, dir, my_peer, true)
	else:
		if not multiplayer.is_server():
			_spawn_smoke_blade(spawn_pos, dir, my_peer, false)
		_server_cast_smoke_blade_rpc.rpc_id(1, spawn_pos, dir)

func _spawn_smoke_blade(spawn_pos: Vector3, dir: Vector3, owner_peer: int, apply_dmg: bool) -> SmokeBlade:
	var blade: SmokeBlade = SmokeBlade.new()
	blade.setup(
		spawn_pos,
		dir,
		phantom_blade_speed,
		phantom_blade_range,
		phantom_blade_width,
		phantom_slice_dmg,
		phantom_slice_dot_dps,
		phantom_slice_dot_dur,
		self,
		owner_peer,
		apply_dmg
	)
	get_parent().add_child(blade)
	return blade

@rpc("any_peer", "call_local", "reliable")
func _server_cast_smoke_blade_rpc(spawn_pos: Vector3, dir: Vector3) -> void:
	if not _is_server_or_solo():
		return
	var sender_id: int = multiplayer.get_remote_sender_id() if multiplayer.has_multiplayer_peer() else 1
	if sender_id == 0:
		sender_id = get_multiplayer_authority()
	_spawn_smoke_blade(spawn_pos, dir, sender_id, true)
	if multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		_client_remote_smoke_blade_rpc.rpc(spawn_pos, dir, sender_id)

@rpc("authority", "call_remote", "unreliable")
func _client_remote_smoke_blade_rpc(spawn_pos: Vector3, dir: Vector3, shooter_id: int) -> void:
	if multiplayer.get_unique_id() == shooter_id or multiplayer.is_server():
		return
	_spawn_smoke_blade(spawn_pos, dir, shooter_id, false)

func cast_suffocating_fog() -> void:
	if hero_id != 2 or not is_smoke_mode or _suffocating_fog_cd_left > 0.01:
		return
	_suffocating_fog_cd_left = suffocating_fog_cd
	_anim_rig.trigger_cast()
	_broadcast_action_anim(1)
	var pt: Vector3 = _get_aim_ground_point(20.0, 4.0)
	_trigger_callout("SUFFOCATING FOG! (BLIND + DoT)")
	if multiplayer.has_multiplayer_peer():
		_server_cast_suffocating_fog_rpc.rpc_id(1, pt)
	else:
		_server_cast_suffocating_fog_rpc(pt)

@rpc("any_peer", "call_local", "reliable")
func _server_cast_suffocating_fog_rpc(pt: Vector3) -> void:
	if not _is_server_or_solo():
		return
	var sender_id: int = multiplayer.get_remote_sender_id() if multiplayer.has_multiplayer_peer() else 1
	if sender_id == 0:
		sender_id = get_multiplayer_authority()
	_entity_seq += 1
	var fog_name: String = "SuffocatingFog_%d_%d" % [sender_id, _entity_seq]
	if multiplayer.has_multiplayer_peer():
		_client_spawn_suffocating_fog_rpc.rpc(fog_name, pt, sender_id)
	else:
		_client_spawn_suffocating_fog_rpc(fog_name, pt, sender_id)

@rpc("authority", "call_local", "reliable")
func _client_spawn_suffocating_fog_rpc(fog_name: String, pt: Vector3, owner_peer: int) -> void:
	var fog: SuffocatingFogZone = SuffocatingFogZone.new()
	fog.name = fog_name
	fog.setup(pt, suffocating_fog_radius, suffocating_fog_duration, suffocating_fog_delay, suffocating_fog_dps, owner_peer)
	get_parent().add_child(fog)

func activate_venom_overdrive() -> void:
	if hero_id != 2 or not is_smoke_mode or _venom_overdrive_cd_left > 0.01:
		return
	_venom_overdrive_cd_left = venom_overdrive_cd
	venom_overdrive_left = venom_overdrive_duration
	_fov_pulse = maxf(_fov_pulse, 4.5)
	_trigger_callout("VENOM OVERDRIVE! (+40% RATE · +50% SPD · POISON)")
	VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, 1.1, 0.0), Color(0.58, 0.24, 0.96), 0.3, 2.2, 0.24)

func _trigger_callout(msg: String) -> void:
	_last_callout = msg
	_callout_timer = 1.6

func _update_camera_feel(delta: float) -> void:
	_recoil_pitch = lerpf(_recoil_pitch, 0.0, minf(1.0, delta * 14.0))
	_fov_pulse = maxf(0.0, _fov_pulse - delta * 16.0)
	_shake_amt = maxf(0.0, _shake_amt - delta * 1.4)
	_land_dip = lerpf(_land_dip, 0.0, minf(1.0, delta * 14.0))
	_step_visual_offset = lerpf(_step_visual_offset, 0.0, minf(1.0, delta * 18.0))

	var base_head_y: float = 0.92 if state == State.SLIDING else 1.60
	var dip: float = 0.0 if (hero_id == 2 and is_smoke_mode) else _land_dip
	var target_head_y: float = base_head_y + _mantle_vault_dip - dip + _step_visual_offset
	head.position.y = lerpf(head.position.y, target_head_y, minf(1.0, delta * 16.0))
	head.rotation.x = _head_pitch + _recoil_pitch

	var right_axis: Vector3 = global_transform.basis.x
	var horiz_vel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var lat_speed: float = horiz_vel.dot(right_axis)
	var mouse_roll: float = clampf(_smoothed_mouse_turn * 0.012, -0.02, 0.02)
	var target_roll: float = 0.0
	if state == State.SLIDING:
		target_roll = deg_to_rad(-2.0) + clampf(-lat_speed * 0.0055, -0.09, 0.09) + mouse_roll
	elif state == State.MANTLING:
		target_roll = deg_to_rad(-2.2)
	else:
		target_roll = clampf(-lat_speed * 0.0038, -0.045, 0.045) + mouse_roll
	head.rotation.z = lerpf(head.rotation.z, target_roll, minf(1.0, delta * 12.0))

	var speed_ratio: float = clampf((horiz_vel.length() - run_speed) / maxf(1.0, dash_speed - run_speed), 0.0, 1.0)
	var target_fov: float = lerpf(base_fov, fast_fov, speed_ratio) + _fov_pulse
	camera.fov = lerpf(camera.fov, target_fov, minf(1.0, delta * 10.0))
	camera_arm.spring_length = lerpf(camera_arm.spring_length, lerpf(3.7, 4.35, speed_ratio), minf(1.0, delta * 8.0))
	camera.h_offset = randf_range(-_shake_amt, _shake_amt) * 0.14
	camera.v_offset = randf_range(-_shake_amt, _shake_amt) * 0.14

func _update_hud() -> void:
	hero_badge.text = "%s [%s]" % [str(hero.get("name", "HERO")), str(hero.get("role", "DPS"))]
	hero_badge.modulate = hero.get("color", Color.WHITE) as Color

	var state_text: String = "NORMAL"
	if is_bulldozer_charging:
		state_text = "BULLDOZER"
	elif is_shield_slamming:
		state_text = "SHIELD SLAM"
	elif is_phantom_slicing:
		state_text = "PHANTOM SLICE"
	elif hero_id == 2 and is_smoke_mode:
		state_text = "SMOKE FORM"
	elif is_combat_hovering:
		state_text = "COMBAT HOVER"
	elif state == State.SLIDING:
		state_text = "SLIDING"
	elif state == State.MANTLING:
		state_text = "MANTLING"
	state_label.text = "STATE: %s" % state_text

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	speed_label.text = "SPD: %.1f m/s" % horiz_speed

	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	var peer_count: int = (multiplayer.get_peers().size() + 1) if multiplayer.has_multiplayer_peer() else 1
	peer_label.text = "PEER #%d | CO-OP: %d" % [my_id, peer_count]

	var bars: Array[ProgressBar] = [stamina_bar_1, stamina_bar_2, stamina_bar_3]
	for i: int in range(3):
		var bar_val: float = clampf(stamina_bars - float(i), 0.0, 1.0)
		bars[i].value = bar_val
		if i < _bar_styles_full.size():
			var fg: StyleBoxFlat = _bar_styles_full[i]
			var bg: StyleBoxFlat = _bar_styles_bg[i]
			if _dash_jump_ready:
				bg.border_color = Color(0.24, 1.0, 0.46, 0.98)
				fg.bg_color = Color(0.24, 1.0, 0.46, 0.98)
			else:
				bg.border_color = Color(1.0, 0.35, 0.32, 0.98) if (_stamina_fail_flash > 0.0 and bar_val < 1.0) else Color(0.22, 0.32, 0.45, 0.95)
				fg.bg_color = Color(0.20, 0.90, 1.0, 0.98) if bar_val >= 0.999 else Color(0.95, 0.72, 0.25, 0.88)
	stamina_hint.text = "DASH-JUMP NOW!" if _dash_jump_ready else ("STAMINA  %d / 3" % int(floorf(stamina_bars + 0.001)))

	hitmarker.visible = _hitmarker_timer > 0.0
	if hitmarker.visible:
		var hm_col: Color = Color(1.0, 0.42, 0.16) if _crit_hitmarker_timer > 0.0 else Color.WHITE
		hitmarker_tl.color = hm_col
		hitmarker_tr.color = hm_col
		hitmarker_bl.color = hm_col
		hitmarker_br.color = hm_col

	parry_flash.visible = _parry_flash_timer > 0.0 or parry_window_left > 0.0
	callout_panel.visible = _callout_timer > 0.0 and not _last_callout.is_empty()
	if callout_panel.visible:
		callout_label.text = _last_callout

	var has_os: bool = overshield > 0.5
	overshield_label.visible = has_os
	overshield_bar.visible = has_os
	if has_os:
		overshield_label.text = "OVERSHIELD +%d (%.1fs)" % [int(ceilf(overshield)), overshield_time_left]
		overshield_label.modulate = Color(1.0, 0.86, 0.28)
		overshield_bar.max_value = maxf(1.0, overshield_max_display)
		overshield_bar.value = overshield

	hp_bar.max_value = max_hp
	hp_bar.value = hp
	hp_label.text = "HP %d / %d" % [int(ceilf(hp)), int(max_hp)]

	kinetic_label.visible = (hero_id == 0)
	if kinetic_label.visible:
		var pct: int = roundi(float(kinetic_stacks) * kinetic_speed_per_stack * 100.0)
		kinetic_label.text = "KINETIC AGGRO: %d/%d (+%d%% SPD)%s" % [kinetic_stacks, kinetic_max_stacks, pct, " [ENRAGED]" if is_enraged else ""]
		kinetic_label.modulate = Color(1.0, 0.85, 0.22) if is_enraged else Color(1.0, 0.58, 0.20)

	smoke_label.visible = (hero_id == 2)
	smoke_bar.visible = (hero_id == 2 and not is_smoke_mode)
	if smoke_label.visible:
		if is_smoke_mode:
			smoke_label.text = "SMOKE FORM: %.1fs (+35%% SPD · GLIDE)" % _smoke_mode_left
			smoke_label.modulate = Color(0.74, 0.45, 1.0)
		elif is_combat_hovering:
			smoke_label.text = "HOVERING (HOLD SPACE / DMG LOCK) · SHIFT FLY: %.1fs" % smoke_meter
			smoke_label.modulate = Color(0.32, 0.98, 0.62)
		else:
			smoke_bar.max_value = smoke_meter_max
			smoke_bar.value = smoke_meter
			smoke_label.text = "[SHIFT] FLY: %.1f / %.1fs · [HOLD SPACE] HOVER" % [smoke_meter, smoke_meter_max]
			smoke_label.modulate = Color(0.36, 0.94, 0.60)

	var bash_primed: bool = (hero_id == 0) and (is_blocking or _dash_timer > 0.0 or state == State.SLIDING)
	if melee_cd_left <= 0.01:
		melee_label.text = "[X/MMB] SHIELD BASH: READY" if bash_primed else "[X/MMB] MELEE: READY"
		melee_label.modulate = Color(1.0, 0.72, 0.24) if bash_primed else Color(0.45, 0.96, 0.56)
	else:
		melee_label.text = "[X/MMB] %s: %.1fs" % ["BASH" if hero_id == 0 else "MELEE", melee_cd_left]
		melee_label.modulate = Color(0.75, 0.78, 0.84)

	var def_type: String = str(hero.get("defense", "parry"))
	if def_type == "block":
		shield_bar.visible = true
		shield_bar.max_value = shield_meter_max
		shield_bar.value = shield_meter
		if block_lockout_left > 0.0:
			defense_label.text = "[RMB] SHIELD BROKEN (%.1fs)" % block_lockout_left
			defense_label.modulate = Color(1.0, 0.38, 0.32)
		elif is_blocking:
			defense_label.text = "[RMB] BLOCKING (%d)" % int(shield_meter)
			defense_label.modulate = Color(0.32, 0.88, 1.0)
		else:
			defense_label.text = "[RMB] HEAVY BLOCK (%d/%d)" % [int(shield_meter), int(shield_meter_max)]
			defense_label.modulate = Color(0.86, 0.92, 1.0)
	else:
		shield_bar.visible = false
		if parry_window_left > 0.0:
			defense_label.text = "[RMB] PARRY ACTIVE!"
			defense_label.modulate = Color(1.0, 0.90, 0.25)
		elif parry_cd_left > 0.0:
			defense_label.text = "[RMB] PARRY LOCKED (%.1fs)" % parry_cd_left
			defense_label.modulate = Color(1.0, 0.45, 0.38)
		else:
			defense_label.text = "[RMB] PERFECT PARRY READY"
			defense_label.modulate = Color(0.45, 0.96, 0.56)

	if hero_id == 0:
		ab1_label.text = "[Q] BULLDOZER: %s" % ("ACTIVE" if is_bulldozer_charging else ("READY" if _bulldozer_cd_left <= 0.01 else "%.1fs" % _bulldozer_cd_left))
		ab1_label.modulate = Color(1.0, 0.72, 0.24) if _bulldozer_cd_left <= 0.01 else Color(0.75, 0.78, 0.84)
		ab2_label.text = "[F] SLAM: %s" % ("WINDUP" if is_shield_slamming else ("READY" if _shield_slam_cd_left <= 0.01 else "%.1fs" % _shield_slam_cd_left))
		ab2_label.modulate = Color(1.0, 0.72, 0.24) if _shield_slam_cd_left <= 0.01 else Color(0.75, 0.78, 0.84)
		ab3_label.visible = false
		ult_label.text = "[V] AEGIS: %s" % ("ENRAGED" if is_enraged else ("READY" if _enraged_cd_left <= 0.01 else "%.1fs" % _enraged_cd_left))
		ult_label.modulate = Color(1.0, 0.88, 0.25) if (is_enraged or _enraged_cd_left <= 0.01) else Color(0.75, 0.78, 0.84)
	elif hero_id == 2:
		ab3_label.visible = true
		if is_smoke_mode:
			ab1_label.text = "[Q] BLADE: %s" % ("RDY" if _phantom_slice_cd_left <= 0.01 else "%.1fs" % _phantom_slice_cd_left)
			ab1_label.modulate = Color(0.74, 0.45, 1.0) if _phantom_slice_cd_left <= 0.01 else Color(0.75, 0.78, 0.84)
			ab2_label.text = "[F] FOG: %s" % ("RDY" if _suffocating_fog_cd_left <= 0.01 else "%.1fs" % _suffocating_fog_cd_left)
			ab2_label.modulate = Color(0.74, 0.45, 1.0) if _suffocating_fog_cd_left <= 0.01 else Color(0.75, 0.78, 0.84)
			ab3_label.text = "[E] VENOM: %s" % ("%.1fs" % venom_overdrive_left if venom_overdrive_left > 0.0 else ("RDY" if _venom_overdrive_cd_left <= 0.01 else "%.1fs" % _venom_overdrive_cd_left))
			ab3_label.modulate = Color(0.36, 0.96, 0.48) if (venom_overdrive_left > 0.0 or _venom_overdrive_cd_left <= 0.01) else Color(0.75, 0.78, 0.84)
			ult_label.text = "[V] SMOKE: %.1fs" % _smoke_mode_left
			ult_label.modulate = Color(0.74, 0.45, 1.0)
		else:
			ab1_label.text = "[Q] MEND: %s" % ("RDY" if _vine_mend_cd_left <= 0.01 else "%.1fs" % _vine_mend_cd_left)
			ab1_label.modulate = Color(0.36, 0.96, 0.56) if _vine_mend_cd_left <= 0.01 else Color(0.75, 0.78, 0.84)
			ab2_label.text = "[F] WALL: %s" % ("RDY" if _living_wall_cd_left <= 0.01 else "%.1fs" % _living_wall_cd_left)
			ab2_label.modulate = Color(0.36, 0.96, 0.56) if _living_wall_cd_left <= 0.01 else Color(0.75, 0.78, 0.84)
			ab3_label.text = "[E] UPDRAFT: %s" % ("RDY" if _updraft_cd_left <= 0.01 else "%.1fs" % _updraft_cd_left)
			ab3_label.modulate = Color(0.36, 0.96, 0.56) if _updraft_cd_left <= 0.01 else Color(0.75, 0.78, 0.84)
			ult_label.text = "[V] SMOKE: %s" % ("RDY" if _smoke_form_cd_left <= 0.01 else "%.1fs" % _smoke_form_cd_left)
			ult_label.modulate = Color(0.74, 0.45, 1.0) if _smoke_form_cd_left <= 0.01 else Color(0.75, 0.78, 0.84)
	elif hero_id == 1:
		ab3_label.visible = true
		var dps_ready: Color = Color(0.36, 0.88, 1.0)
		var dps_idle: Color = Color(0.75, 0.78, 0.84)
		ab1_label.text = "[Q] BLINK: %d / %d" % [phase_blink_charges, phase_blink_max_charges]
		ab1_label.modulate = dps_ready if phase_blink_charges > 0 else dps_idle
		ab2_label.text = "[F] WRAITH: %s" % ("%.1fs" % _wraith_smoke_left if is_wraith_smoke else ("RDY" if _wraith_smoke_cd_left <= 0.01 else "%.1fs" % _wraith_smoke_cd_left))
		ab2_label.modulate = dps_ready if (is_wraith_smoke or _wraith_smoke_cd_left <= 0.01) else dps_idle
		var meter_full: bool = momentum_meter >= momentum_meter_max - 0.01
		ab3_label.text = "[E] OVERDRIVE: %s" % ("%.1fs" % _overdrive_left if is_overdrive else ("RDY" if meter_full else "%d%%" % roundi(momentum_meter / momentum_meter_max * 100.0)))
		ab3_label.modulate = Color(1.0, 0.72, 0.24) if (is_overdrive or meter_full) else dps_idle
		ult_label.text = "[V] TEMPEST: %s" % ("%.1fs" % _bullet_tempest_left if is_bullet_tempest else ("RDY" if _bullet_tempest_cd_left <= 0.01 else "%.1fs" % _bullet_tempest_cd_left))
		ult_label.modulate = Color(0.74, 0.45, 1.0) if (is_bullet_tempest or _bullet_tempest_cd_left <= 0.01) else dps_idle
	else:
		ab3_label.visible = true
		ab1_label.text = "[Q] KIT PENDING"
		ab1_label.modulate = Color(0.62, 0.68, 0.76)
		ab2_label.text = "[F] KIT PENDING"
		ab2_label.modulate = Color(0.62, 0.68, 0.76)
		ab3_label.text = "[E] KIT PENDING"
		ab3_label.modulate = Color(0.62, 0.68, 0.76)
		ult_label.text = "[V] ULT PENDING"
		ult_label.modulate = Color(0.62, 0.68, 0.76)

	momentum_label.visible = hero_id == 1
	momentum_bar.visible = hero_id == 1
	if hero_id == 1:
		momentum_label.text = "MOMENTUM: %d / %d%s" % [roundi(momentum_meter), roundi(momentum_meter_max), "  [E] READY" if momentum_meter >= momentum_meter_max - 0.01 else ""]
		momentum_bar.max_value = momentum_meter_max
		momentum_bar.value = momentum_meter

	var wname: String = str(hero.get("weapon_name", "WEAPON"))
	if state == State.SLIDING:
		weapon_label.text = "%s (ENDLESS SLIDE)" % wname
		weapon_label.modulate = Color(0.28, 0.94, 1.0)
		ammo_label.text = "∞ / %d" % max_ammo
	elif reloading:
		weapon_label.text = "%s (RELOADING...)" % wname
		weapon_label.modulate = Color(1.0, 0.78, 0.30)
		ammo_label.text = "%d / %d" % [ammo, max_ammo]
	else:
		weapon_label.text = wname
		weapon_label.modulate = Color(0.95, 0.97, 1.0)
		ammo_label.text = "%d / %d" % [ammo, max_ammo]
