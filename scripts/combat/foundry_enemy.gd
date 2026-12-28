class_name FoundryEnemy
extends GymDummy
## Mountain 1 "Tallow Foundry" enemy. One script, five kinds, each with a distinct brain and attack set.
## All AI, damage and cooldowns run on the server/host; clients only play replicated clips and visuals.

enum Kind { ARCHER, SAPPER, MEDIC, BRUTE, WEAVER, STAG, BEAR, BOAR, LYNX, HAWK, FABRICATOR, SENTRY, MYSTIC, SLAYER, GOLIATH, ARCHDEMON }
enum AI { SPAWN, CHASE, TELEGRAPH, ATTACK, RECOVER, STAGGERED, DEAD }

const MODELS: Array[String] = [
	"res://assets/models/enemies/lineup/candle-archer.glb",
	"res://assets/models/enemies/lineup/candle-sapper.glb",
	"res://assets/models/enemies/lineup/candle-medic.glb",
	"res://assets/models/enemies/lineup/candle-brute.glb",
	"res://assets/models/enemies/lineup/candle-weaver.glb",
	"res://assets/models/enemies/lineup/great-horned-stag.glb",
	"res://assets/models/enemies/lineup/forest-bear.glb",
	"res://assets/models/enemies/lineup/razorback-boar.glb",
	"res://assets/models/enemies/lineup/shadow-lynx.glb",
	"res://assets/models/enemies/lineup/forest-hawk.glb",
	"res://assets/models/enemies/lineup/arbor-fabricator.glb",
	"res://assets/models/enemies/lineup/gargoyle-sentry.glb",
	"res://assets/models/enemies/lineup/gargoyle-mystic.glb",
	"res://assets/models/enemies/lineup/gargoyle-slayer.glb",
	"res://assets/models/enemies/lineup/gargoyle-goliath.glb",
	"res://assets/models/enemies/lineup/stone-archdemon.glb",
]
const KIND_NAMES: Array[String] = [
	"CANDLE ARCHER", "CANDLE SAPPER", "CANDLE MEDIC", "CANDLE BRUTE", "CANDLE-WEAVER",
	"GREAT HORNED STAG", "FOREST BEAR", "RAZORBACK BOAR", "SHADOW LYNX", "FOREST HAWK", "ARBOR FABRICATOR",
	"GARGOYLE SENTRY", "GARGOYLE MYSTIC", "GARGOYLE SLAYER", "GARGOYLE GOLIATH", "STONE ARCHDEMON",
]
const BASE_HP: Array[float] = [
	150.0, 90.0, 170.0, 900.0, 5200.0,
	700.0, 1500.0, 650.0, 220.0, 160.0, 7800.0,
	360.0, 440.0, 520.0, 1900.0, 10800.0,
]
const MOVE_SPEED: Array[float] = [
	5.5, 8.6, 5.0, 3.7, 4.8,
	6.8, 6.2, 7.0, 8.4, 9.0, 4.0,
	6.0, 5.2, 8.2, 4.4, 5.2,
]
const BODY_HEIGHT: Array[float] = [
	1.9, 1.6, 1.9, 2.8, 3.9,
	2.3, 2.4, 1.3, 1.0, 1.0, 5.8,
	2.1, 2.3, 2.2, 3.0, 6.8,
]
const BODY_RADIUS: Array[float] = [
	0.42, 0.40, 0.42, 0.80, 1.55,
	0.85, 1.0, 0.75, 0.45, 0.5, 3.0,
	0.55, 0.60, 0.58, 1.05, 2.25,
]
const MODEL_TARGET_SIZE: Array[float] = [
	1.9, 1.6, 1.9, 2.9, 6.4,
	3.4, 3.4, 2.6, 2.0, 2.2, 9.8,
	2.2, 2.3, 2.3, 3.1, 7.4,
]

## clip names, timings and cooldowns for every attack (seconds). Impact times come from ANIMATION_MANIFEST.md.
@export var bullet_fan_spread_deg: float = 13.0
@export var archer_fan_count: int = 5
@export var weaver_ring_count: int = 14

const ATTACKS: Dictionary = {
	"bolt": {"tele": "telegraph_bolt", "atk": "attack_bolt", "tele_t": 1.30, "impact": 0.05, "dur": 0.46, "cd": 3.4},
	"lob": {"tele": "telegraph_lob", "atk": "attack_lob", "tele_t": 1.40, "impact": 0.10, "dur": 0.54, "cd": 7.0},
	"dive": {"tele": "telegraph_fuse", "atk": "attack_dive", "tele_t": 0.75, "impact": 0.50, "dur": 0.58, "cd": 99.0},
	"cauterize": {"tele": "telegraph_slam", "atk": "attack_slam", "tele_t": 1.05, "impact": 0.09, "dur": 0.58, "cd": 7.5},
	"quake": {"tele": "telegraph_slam", "atk": "attack_slam", "tele_t": 0.95, "impact": 0.08, "dur": 0.71, "cd": 8.0},
	"backhand": {"tele": "telegraph_backhand", "atk": "attack_backhand", "tele_t": 0.60, "impact": 0.10, "dur": 0.50, "cd": 3.2},
	"web": {"tele": "telegraph_web", "atk": "attack_web", "tele_t": 1.35, "impact": 0.08, "dur": 0.58, "cd": 6.0},
	"lunge": {"tele": "telegraph_lunge", "atk": "attack_lunge", "tele_t": 0.70, "impact": 0.10, "dur": 0.71, "cd": 5.2},
	"flame": {"tele": "telegraph_flame", "atk": "attack_flame_sweep", "tele_t": 1.05, "impact": 0.20, "dur": 1.58, "cd": 11.5},
	"wax_grid": {"tele": "telegraph_web", "atk": "attack_web", "tele_t": 1.15, "impact": 0.14, "dur": 0.65, "cd": 9.0},
	"crucible_rain": {"tele": "telegraph_flame", "atk": "attack_web", "tele_t": 1.20, "impact": 0.16, "dur": 0.72, "cd": 10.0},
	# ---- Mountain 2: The Canopy (handled by CanopyEnemy) ----
	"pounce": {"tele": "telegraph_pounce", "atk": "attack_pounce", "tele_t": 0.55, "impact": 0.12, "dur": 0.7, "cd": 4.5},
	"charge": {"tele": "telegraph_charge", "atk": "attack_charge", "tele_t": 1.0, "impact": 0.05, "dur": 1.3, "cd": 7.0},
	"feather": {"tele": "telegraph_feather", "atk": "attack_feather", "tele_t": 1.2, "impact": 0.12, "dur": 0.5, "cd": 5.5},
	"talon": {"tele": "telegraph_dive", "atk": "attack_dive", "tele_t": 0.9, "impact": 0.45, "dur": 1.3, "cd": 9.0},
	"call": {"tele": "telegraph_call", "atk": "attack_call", "tele_t": 0.9, "impact": 0.25, "dur": 0.6, "cd": 16.0},
	"gore": {"tele": "telegraph_gore", "atk": "attack_gore", "tele_t": 1.1, "impact": 0.3, "dur": 0.7, "cd": 8.0},
	"claw": {"tele": "telegraph_claw", "atk": "attack_claw", "tele_t": 0.55, "impact": 0.15, "dur": 0.45, "cd": 2.6},
	"maul": {"tele": "telegraph_maul", "atk": "attack_maul", "tele_t": 1.0, "impact": 0.25, "dur": 0.6, "cd": 9.0},
	"bodyslam": {"tele": "telegraph_slam", "atk": "attack_slam", "tele_t": 0.85, "impact": 0.35, "dur": 0.7, "cd": 10.0},
	"print": {"tele": "telegraph_print", "atk": "attack_print", "tele_t": 1.0, "impact": 0.6, "dur": 1.0, "cd": 20.0},
	"laser": {"tele": "telegraph_laser", "atk": "attack_laser_sweep", "tele_t": 1.3, "impact": 0.2, "dur": 1.6, "cd": 10.5},
	"mortar": {"tele": "telegraph_mortar", "atk": "attack_mortar", "tele_t": 1.0, "impact": 0.2, "dur": 0.5, "cd": 7.0},
	"stomp": {"tele": "telegraph_stomp", "atk": "attack_stomp", "tele_t": 1.1, "impact": 0.3, "dur": 0.7, "cd": 8.0},
	"gantry_waves": {"tele": "telegraph_stomp", "atk": "attack_stomp", "tele_t": 1.10, "impact": 0.16, "dur": 0.68, "cd": 9.0},
	"resin_nova": {"tele": "telegraph_mortar", "atk": "attack_mortar", "tele_t": 1.15, "impact": 0.18, "dur": 0.75, "cd": 10.0},
	# ---- Mountain 3: The Shattered Belfry (handled by BelfryEnemy) ----
	"hop": {"tele": "telegraph_hop", "atk": "attack_hop", "tele_t": 0.40, "impact": 0.08, "dur": 0.65, "cd": 8.5},
	"rail": {"tele": "telegraph_rail", "atk": "attack_rail", "tele_t": 1.35, "impact": 0.08, "dur": 0.50, "cd": 5.5},
	"burst": {"tele": "telegraph_burst", "atk": "attack_burst", "tele_t": 1.20, "impact": 0.10, "dur": 0.55, "cd": 4.8},
	"dome": {"tele": "telegraph_dome", "atk": "attack_dome", "tele_t": 1.20, "impact": 0.15, "dur": 0.75, "cd": 12.0},
	"ward": {"tele": "telegraph_ward", "atk": "attack_ward", "tele_t": 1.00, "impact": 0.15, "dur": 0.60, "cd": 9.0},
	"wingdive": {"tele": "telegraph_dive", "atk": "attack_dive", "tele_t": 0.65, "impact": 0.10, "dur": 0.65, "cd": 6.5},
	"claw1": {"tele": "telegraph_claw1", "atk": "attack_claw1", "tele_t": 0.48, "impact": 0.10, "dur": 0.40, "cd": 3.6},
	"claw2": {"tele": "telegraph_claw2", "atk": "attack_claw2", "tele_t": 0.42, "impact": 0.10, "dur": 0.40, "cd": 0.0},
	"tailwhip": {"tele": "telegraph_tail", "atk": "attack_tail", "tele_t": 0.62, "impact": 0.14, "dur": 0.55, "cd": 0.0},
	"fault": {"tele": "telegraph_fault", "atk": "attack_fault", "tele_t": 1.25, "impact": 0.12, "dur": 0.70, "cd": 7.5},
	"grab": {"tele": "telegraph_grab", "atk": "attack_grab", "tele_t": 0.90, "impact": 0.10, "dur": 0.80, "cd": 8.5},
	"curtain": {"tele": "telegraph_curtain", "atk": "attack_curtain", "tele_t": 1.35, "impact": 0.20, "dur": 1.60, "cd": 7.5},
	"cleave": {"tele": "telegraph_cleave", "atk": "attack_cleave", "tele_t": 0.80, "impact": 0.12, "dur": 0.65, "cd": 5.5},
	"discharge": {"tele": "telegraph_discharge", "atk": "attack_discharge", "tele_t": 1.75, "impact": 0.20, "dur": 1.00, "cd": 16.0},
	"cataclysm": {"tele": "telegraph_cataclysm", "atk": "attack_cataclysm", "tele_t": 1.20, "impact": 0.45, "dur": 1.15, "cd": 12.0},
	"fault_star": {"tele": "telegraph_cleave", "atk": "attack_cleave", "tele_t": 1.15, "impact": 0.16, "dur": 0.70, "cd": 9.0},
	"solar_barrage": {"tele": "telegraph_cataclysm", "atk": "attack_cataclysm", "tele_t": 1.20, "impact": 0.18, "dur": 0.78, "cd": 10.5},
}

@export_group("Scaling")
@export var hp_mult: float = 1.0
@export var dmg_mult: float = 1.0
@export var spawn_grace: float = 0.9
@export var recover_time: float = 0.45

@export_group("Archer")
@export var archer_bolt_damage: float = 16.0
@export var archer_bolt_speed: float = 24.0
@export var archer_preferred_min: float = 9.0
@export var archer_preferred_max: float = 18.0
@export var slick_radius: float = 3.2
@export var slick_duration: float = 6.0
@export var slick_tick_damage: float = 7.0
@export var lob_flight_time: float = 0.9

@export_group("Sapper")
@export var sapper_blast_radius: float = 4.6
@export var sapper_blast_damage: float = 46.0
@export var sapper_dive_range: float = 8.5

@export_group("Medic")
@export var medic_ring_radius: float = 5.2
@export var medic_ring_damage: float = 26.0
@export var medic_heal_per_sec: float = 0.12
@export var medic_tether_range: float = 17.0

@export_group("Brute")
@export var brute_quake_damage: float = 52.0
@export var brute_quake_length: float = 13.0
@export var brute_quake_width: float = 3.6
@export var brute_quake_speed: float = 34.0
@export var brute_backhand_damage: float = 32.0
@export var brute_backhand_reach: float = 3.6

@export_group("Weaver")
@export var weaver_web_damage: float = 17.0
@export var weaver_web_speed: float = 15.0
@export var weaver_lunge_damage: float = 48.0
@export var weaver_lunge_speed: float = 15.5
@export var weaver_flame_damage: float = 16.0
@export var weaver_flame_range: float = 13.0
@export var weaver_phase2_hp: float = 0.66
@export var weaver_phase3_hp: float = 0.33

var kind: int = Kind.ARCHER
var ai: int = AI.SPAWN
var phase: int = 1

var _state_t: float = 0.0
var _attack: String = ""
var _impact_done: bool = false
var _target: Node3D = null
var _locked_pos: Vector3 = Vector3.ZERO
var _locked_dir: Vector3 = Vector3.FORWARD
var _cd: Dictionary = {}
var _strafe_sign: float = 1.0
var _strafe_t: float = 0.0
var _hit_peers: Dictionary = {}
var _dead_t: float = 0.0
var _current_clip: String = ""
var _yaw_accum: float = 0.0
var _tether_ally: FoundryEnemy = null
var _tether_name: String = ""
var _tether_vis: MeshInstance3D = null
var _heal_push_accum: float = 0.0
var _flame_beam: MeshInstance3D = null
var _tele_light: OmniLight3D = null
var _visual: Node3D = null
var _anim: AnimationPlayer = null
var _orb_seq: int = 0
var _quake_front: float = 0.0
var _flame_hit_cd: Dictionary = {}
var _summon_cd: float = 0.0
var damage_parts: EnemyDamageParts = null
var gait_rig: EnemyGaitRig = null
var _elem_hit_fx_cd: float = 0.0
var _core_fx_cd: float = 0.0
var _visual_top_y: float = 0.0
var mode_name: String = ""
var _mode_ring: MeshInstance3D = null
var _mode_ring_mat: StandardMaterial3D = null
var _mode_light: OmniLight3D = null
var _boss_lane_dirs: Array[Vector3] = []
var _boss_rain_pts: Array[Vector3] = []

func is_boss() -> bool:
	return kind == Kind.WEAVER or kind == Kind.FABRICATOR or kind == Kind.ARCHDEMON

func configure(p_kind: int, p_hp_mult: float, p_dmg_mult: float) -> void:
	kind = p_kind
	hp_mult = p_hp_mult
	dmg_mult = p_dmg_mult
	max_health = BASE_HP[kind] * hp_mult
	health = max_health
	is_heavy = kind == Kind.BRUTE or kind == Kind.WEAVER or kind == Kind.BEAR or kind == Kind.FABRICATOR or kind == Kind.GOLIATH or kind == Kind.ARCHDEMON
	dummy_name = KIND_NAMES[kind]
	reset_after_seconds = 9999.0
	ai_controlled = true
	if is_boss():
		boss_milestone_chunk = 260.0
		match kind:
			Kind.WEAVER:
				mode_name = "CRUCIBLE WEAVER"
			Kind.FABRICATOR:
				mode_name = "EXTRUDER PROTOCOL"
			Kind.ARCHDEMON:
				mode_name = "CATHEDRAL WARDEN"

func _build_capsule() -> void:
	_torso_mat = StandardMaterial3D.new()
	_head_mat = StandardMaterial3D.new()
	var rad: float = BODY_RADIUS[kind]
	var body_h: float = BODY_HEIGHT[kind]
	_visual_top_y = body_h
	_weakpoint_y = body_h * 0.72
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = rad
	cap.height = maxf(body_h, rad * 2.0 + 0.1)
	col.shape = cap
	col.position = Vector3(0.0, cap.height * 0.5, 0.0)
	add_child(col)

	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var model_scene: PackedScene = load(MODELS[kind]) as PackedScene
	if model_scene != null:
		var model: Node3D = model_scene.instantiate() as Node3D
		model.rotation.y = PI
		_visual.add_child(model)
		_anim = _find_anim(model)
		if _anim != null:
			for clip_name: String in ["idle", "walk", "run", "fly", "attack_tether"]:
				if _anim.has_animation(clip_name):
					_anim.get_animation(clip_name).loop_mode = Animation.LOOP_LINEAR
		_fit_model()
		if not is_boss():
			gait_rig = EnemyGaitRig.new()
			gait_rig.setup(kind, rad, MOVE_SPEED[kind], _visual, _find_skeleton(_visual), _anim)

	damage_parts = EnemyDamageParts.new()
	damage_parts.name = "DamageParts"
	add_child(damage_parts)
	damage_parts.setup(kind, rad, body_h, max_health)

	_hp_label = Label3D.new()
	_hp_label.position = Vector3(0.0, maxf(body_h, _visual_top_y) + (0.95 if is_boss() else 0.5), 0.0)
	_hp_label.font_size = 42 if is_boss() else 30
	_hp_label.outline_size = 9 if is_boss() else 7
	_hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_hp_label)
	_update_label()

	_tele_light = OmniLight3D.new()
	_tele_light.position = Vector3(0.0, body_h * 0.6, 0.0)
	_tele_light.omni_range = 6.0 + rad * 2.6
	_tele_light.light_energy = 0.0
	_tele_light.light_color = Color(1.0, 0.5, 0.15)
	add_child(_tele_light)

	if is_boss():
		# Visible glowing Mode Aura Ring that activates & intensifies in Mode 2 and Mode 3
		_mode_ring = MeshInstance3D.new()
		_mode_ring.name = "BossModeAuraRing"
		var tm: TorusMesh = TorusMesh.new()
		tm.inner_radius = rad * 1.18
		tm.outer_radius = rad * 1.38
		tm.rings = 28
		tm.ring_segments = 10
		_mode_ring.mesh = tm
		_mode_ring.position = Vector3(0.0, 0.35, 0.0)
		_mode_ring_mat = StandardMaterial3D.new()
		_mode_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mode_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mode_ring_mat.albedo_color = Color(1.0, 0.55, 0.15, 0.78)
		_mode_ring_mat.emission_enabled = true
		_mode_ring_mat.emission = Color(1.0, 0.45, 0.12)
		_mode_ring_mat.emission_energy_multiplier = 2.6
		_mode_ring.material_override = _mode_ring_mat
		_mode_ring.visible = false
		add_child(_mode_ring)

		_mode_light = OmniLight3D.new()
		_mode_light.name = "BossModeLight"
		_mode_light.position = Vector3(0.0, body_h * 0.45, 0.0)
		_mode_light.omni_range = 9.0 + rad * 3.0
		_mode_light.light_energy = 0.0
		add_child(_mode_light)

	if kind == Kind.WEAVER:
		_flame_beam = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(1.3, 1.0, weaver_flame_range)
		_flame_beam.mesh = bm
		_flame_beam.position = Vector3(0.0, 1.0, -weaver_flame_range * 0.5 - 0.8)
		var fm: StandardMaterial3D = StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.albedo_color = Color(1.0, 0.5, 0.12, 0.60)
		_flame_beam.material_override = fm
		_flame_beam.visible = false
		add_child(_flame_beam)

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n as AnimationPlayer
	for c: Node in n.get_children():
		var r: AnimationPlayer = _find_anim(c)
		if r != null:
			return r
	return null

func _collect_meshes(n: Node, out: Array[MeshInstance3D]) -> void:
	if n is MeshInstance3D:
		out.append(n as MeshInstance3D)
	for c: Node in n.get_children():
		_collect_meshes(c, out)

func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n as Skeleton3D
	for c: Node in n.get_children():
		var r: Skeleton3D = _find_skeleton(c)
		if r != null:
			return r
	return null

func _fit_model() -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(_visual, meshes)
	var sk: Skeleton3D = _find_skeleton(_visual)
	if _anim != null and _anim.has_animation("idle"):
		_anim.play("idle")
		_anim.seek(0.05, true)
		if sk != null:
			sk.force_update_all_bone_transforms()
	var inv_vis: Transform3D = _visual.global_transform.affine_inverse()
	var have: bool = false
	var min_p: Vector3 = Vector3(1.0e9, 1.0e9, 1.0e9)
	var max_p: Vector3 = Vector3(-1.0e9, -1.0e9, -1.0e9)
	for mi: MeshInstance3D in meshes:
		if mi.mesh == null:
			continue
		var skin: Skin = mi.skin
		var used_skin: bool = false
		if sk != null and skin != null:
			var sk_in_vis: Transform3D = inv_vis * sk.global_transform
			for surf: int in range(mi.mesh.get_surface_count()):
				var arrays: Array = mi.mesh.surface_get_arrays(surf)
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
				var bones: Variant = arrays[Mesh.ARRAY_BONES]
				var weights: Variant = arrays[Mesh.ARRAY_WEIGHTS]
				if verts.is_empty() or bones == null or weights == null:
					continue
				var bones_arr: PackedInt32Array = bones as PackedInt32Array
				var weights_arr: PackedFloat32Array = weights as PackedFloat32Array
				if bones_arr.is_empty() or weights_arr.is_empty():
					continue
				var bpc: int = bones_arr.size() / verts.size()
				if bpc <= 0:
					continue
				used_skin = true
				var step: int = maxi(1, verts.size() / 400)
				for vi: int in range(0, verts.size(), step):
					var v: Vector3 = verts[vi]
					var out: Vector3 = Vector3.ZERO
					for j: int in range(bpc):
						var w: float = weights_arr[vi * bpc + j]
						if w <= 0.0001:
							continue
						var bi: int = bones_arr[vi * bpc + j]
						var bname: String = skin.get_bind_name(bi)
						var bone_id: int = sk.find_bone(bname) if not bname.is_empty() else skin.get_bind_bone(bi)
						var xf: Transform3D = sk_in_vis * sk.get_bone_global_pose(bone_id) * skin.get_bind_pose(bi)
						out += (xf * v) * w
					min_p = min_p.min(out)
					max_p = max_p.max(out)
					have = true
		if not used_skin:
			var bb: AABB = (inv_vis * mi.global_transform) * mi.get_aabb()
			min_p = min_p.min(bb.position)
			max_p = max_p.max(bb.end)
			have = true
	if not have:
		return
	var sz: Vector3 = max_p - min_p
	if sz.y < 0.05:
		return
	var span: float = sz.y if (kind < Kind.WEAVER or kind >= Kind.SENTRY) else maxf(sz.x, maxf(sz.y, sz.z))
	var s: float = MODEL_TARGET_SIZE[kind] / maxf(span, 0.05)
	_visual.scale = Vector3.ONE * s
	_visual.position.y = -min_p.y * s
	_visual_top_y = maxf(BODY_HEIGHT[kind], (max_p.y - min_p.y) * s)

# --------------------------------------------------------------------------------------------
# Replicated presentation
# --------------------------------------------------------------------------------------------

func _net_clip(clip: String, speed: float = 1.0) -> void:
	if clip == _current_clip:
		return
	_current_clip = clip
	if multiplayer.has_multiplayer_peer():
		_play_clip_rpc.rpc(clip, speed)
	else:
		_play_clip_rpc(clip, speed)

@rpc("authority", "call_local", "reliable")
func _play_clip_rpc(clip: String, speed: float) -> void:
	if clip == "death":
		collision_layer = 0
		if _hp_label != null:
			_hp_label.visible = false
	if _anim != null and _anim.has_animation(clip):
		_anim.play(clip, 0.12, speed)
	if gait_rig != null:
		gait_rig.on_clip_changed(clip, speed)

@rpc("authority", "call_local", "reliable")
func _tele_light_rpc(on: bool, col: Color) -> void:
	if _tele_light != null:
		_tele_light.light_energy = 4.0 if on else 0.0
		_tele_light.light_color = col

@rpc("authority", "call_local", "reliable")
func _flame_rpc(on: bool) -> void:
	if _flame_beam != null:
		_flame_beam.visible = on

func _get_floor_y_at(pos: Vector3) -> float:
	if not is_inside_tree():
		return 0.0
	var world: World3D = get_world_3d()
	if world == null:
		return 0.0
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	if space == null:
		return 0.0
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		pos + Vector3(0.0, 1.5, 0.0),
		pos - Vector3(0.0, 30.0, 0.0),
		1
	)
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		return (hit["position"] as Vector3).y
	return 0.0

@rpc("authority", "call_local", "reliable")
func _indicator_rpc(shape: int, pos: Vector3, yaw: float, a: float, b: float, dur: float, col: Color) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	if shape == 0:
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = a
		cyl.bottom_radius = a
		cyl.height = 0.05
		cyl.radial_segments = 40
		mi.mesh = cyl
	else:
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(b, 0.05, a)
		mi.mesh = bm
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.r, col.g, col.b, 0.38)
	mi.material_override = mat
	get_parent().add_child(mi)
	var fy: float = _get_floor_y_at(pos)
	mi.global_position = Vector3(pos.x, fy + 0.06, pos.z)
	mi.rotation.y = yaw
	if shape == 1:
		# box is centred; shift so the strip starts at pos and extends forward (-Z)
		mi.global_position += Vector3(-sin(yaw), 0.0, -cos(yaw)) * (a * 0.5)
	var tw: Tween = mi.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.75, dur * 0.85)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.18)
	tw.tween_callback(mi.queue_free)

@rpc("authority", "call_remote", "unreliable_ordered")
func _sync_yaw_rpc(yaw: float) -> void:
	rotation.y = yaw

@rpc("authority", "call_local", "reliable")
func _spawn_orb_rpc(orb_name: String, spawn_pos: Vector3, vel: Vector3, dmg: float, col: Color) -> void:
	var orb: EnemyOrb = EnemyOrb.new()
	orb.name = orb_name
	orb.setup(spawn_pos, vel, dmg, col, self, false)
	get_parent().add_child(orb)
	orb.global_position = spawn_pos

@rpc("authority", "call_local", "reliable")
func _spawn_slick_rpc(pos: Vector3, delay: float) -> void:
	var fy: float = _get_floor_y_at(pos)
	var ground_pos: Vector3 = Vector3(pos.x, fy, pos.z)
	var slick: WaxSlick = WaxSlick.new()
	slick.setup(ground_pos, slick_radius, slick_duration, delay, slick_tick_damage * dmg_mult, self)
	get_parent().add_child(slick)
	slick.global_position = ground_pos

@rpc("authority", "call_local", "reliable")
func _blast_fx_rpc(pos: Vector3, radius: float, col: Color) -> void:
	VfxManager.spawn_burst(get_parent(), pos + Vector3(0.0, 0.5, 0.0), col, radius * 0.2, radius, 0.35)

@rpc("authority", "call_local", "reliable")
func _despawn_rpc() -> void:
	queue_free()

@rpc("authority", "call_local", "reliable")
func _tether_rpc(ally_name: String) -> void:
	_tether_name = ally_name

@rpc("authority", "call_local", "reliable")
func _crack_armor_part_rpc(part_idx: int, hp_ratio: float) -> void:
	if damage_parts != null:
		damage_parts.apply_part_crack_visual(part_idx, hp_ratio)

@rpc("authority", "call_local", "reliable")
func _break_armor_part_rpc(part_idx: int, hit_dir: Vector3) -> void:
	if damage_parts == null:
		return
	var fy: float = _get_floor_y_at(global_position)
	var info: Dictionary = damage_parts.break_part(part_idx, hit_dir, get_parent(), fy)
	if not info.is_empty():
		var wpos: Vector3 = info["world_pos"] as Vector3
		var lbl: String = str(info["label"])
		var col: Color = (info["core_color"] as Color).lerp(Color(1.0, 0.92, 0.35), 0.45)
		VfxManager.spawn_popup(get_parent(), wpos + Vector3(0.0, 0.45, 0.0), "%s BROKEN!" % lbl, col)
		_update_label()

@rpc("authority", "call_local", "reliable")
func _core_crit_fx_rpc(pos: Vector3, label: String, col: Color) -> void:
	VfxManager.spawn_burst(get_parent(), pos, col, 0.16, 1.35, 0.22)
	VfxManager.spawn_popup(get_parent(), pos + Vector3(0.0, 0.55, 0.0), label, col.lightened(0.22))

@rpc("authority", "call_local", "reliable")
func _death_armor_finish_rpc() -> void:
	if damage_parts == null:
		return
	var fy: float = _get_floor_y_at(global_position)
	# Pop one remaining intact plate dramatically on death if any is still attached
	for i: int in range(damage_parts.get_part_count()):
		if not damage_parts.is_part_broken(i):
			var out_dir: Vector3 = (damage_parts.get_part_world_pos(i) - global_position).normalized()
			damage_parts.break_part(i, out_dir, get_parent(), fy)
			break
	damage_parts.set_dead()

@rpc("authority", "call_local", "unreliable")
func _damage_element_fx_rpc(pos: Vector3, out_dir: Vector3, is_core_crit: bool, power: float) -> void:
	if damage_parts != null:
		var fy: float = _get_floor_y_at(pos)
		damage_parts.emit_hit_elements(pos, out_dir, get_parent(), fy, is_core_crit, power)

@rpc("authority", "call_local", "reliable")
func _boss_mode_shift_rpc(new_phase: int, new_title: String, aura_col: Color) -> void:
	phase = new_phase
	mode_name = new_title
	if _mode_ring != null and _mode_ring_mat != null:
		_mode_ring.visible = phase >= 2 and ai != AI.DEAD
		_mode_ring_mat.albedo_color = Color(aura_col.r, aura_col.g, aura_col.b, 0.72 if phase == 2 else 0.92)
		_mode_ring_mat.emission = aura_col
		_mode_ring_mat.emission_energy_multiplier = 2.6 if phase == 2 else 4.2
		_mode_ring.scale = Vector3.ONE * (1.0 if phase == 2 else 1.16)
	if _mode_light != null:
		_mode_light.light_color = aura_col
		_mode_light.light_energy = 2.2 if phase == 2 else 3.8
	# Dramatic transformation shockwave + smoke + popup banner
	if get_parent() != null:
		var top_y: float = BODY_HEIGHT[kind] + 1.2
		VfxManager.spawn_burst(get_parent(), global_position + Vector3(0.0, BODY_HEIGHT[kind] * 0.45, 0.0), aura_col, 0.8, BODY_RADIUS[kind] * 4.2, 0.55)
		VfxManager.spawn_smoke_plume(get_parent(), global_position + Vector3(0.0, BODY_HEIGHT[kind] * 0.4, 0.0), aura_col.darkened(0.55), 5, 1.8, 2.6, 1.15, Color(aura_col.r, aura_col.g, aura_col.b, 0.65))
		VfxManager.spawn_popup(get_parent(), global_position + Vector3(0.0, top_y, 0.0), "MODE %d: %s!" % [phase, mode_name], aura_col.lightened(0.2))
	_update_label()

func _enter_boss_mode(new_phase: int, new_title: String, aura_col: Color) -> void:
	phase = new_phase
	mode_name = new_title
	if multiplayer.has_multiplayer_peer():
		_boss_mode_shift_rpc.rpc(new_phase, new_title, aura_col)
	else:
		_boss_mode_shift_rpc(new_phase, new_title, aura_col)
	# Gentle close-range pushback on transform so players aren't clipped inside the boss
	for p: Node3D in _players():
		var rel: Vector3 = _flat(p.global_position - global_position)
		if rel.length() < BODY_RADIUS[kind] + 3.2 and p is CharacterBody3D:
			var push_dir: Vector3 = rel.normalized() if rel.length_squared() > 0.01 else Vector3.FORWARD
			(p as CharacterBody3D).velocity += push_dir * 10.0 + Vector3(0.0, 3.5, 0.0)

func _process(delta: float) -> void:
	_update_tether_visual()
	if _elem_hit_fx_cd > 0.0:
		_elem_hit_fx_cd = maxf(0.0, _elem_hit_fx_cd - delta)
	if _core_fx_cd > 0.0:
		_core_fx_cd = maxf(0.0, _core_fx_cd - delta)
	var fy: float = _get_floor_y_at(global_position)
	if damage_parts != null:
		damage_parts.tick(delta, health / maxf(1.0, max_health), get_parent(), fy)
	if gait_rig != null:
		gait_rig.update(delta, self, fy, ai == AI.DEAD, ai == AI.ATTACK)
	if _mode_ring != null and _mode_ring.visible:
		if ai == AI.DEAD:
			_mode_ring.visible = false
			if _mode_light != null:
				_mode_light.light_energy = 0.0
		else:
			var spin_spd: float = 1.6 if phase == 2 else 3.2
			_mode_ring.rotate_y(delta * spin_spd)
			var pulse: float = 1.0 + sin(Time.get_ticks_msec() * 0.006 * float(phase)) * 0.06
			_mode_ring.scale = Vector3.ONE * ((1.0 if phase == 2 else 1.16) * pulse)

func is_point_crit(world_hit_pos: Vector3) -> bool:
	if damage_parts != null and damage_parts.is_point_exposed_core(world_hit_pos):
		return true
	return super.is_point_crit(world_hit_pos)

func _update_label() -> void:
	super._update_label()
	if _hp_label == null:
		return
	if is_boss() and not mode_name.is_empty():
		_hp_label.text = "[MODE %d · %s]\n%s" % [phase, mode_name, _hp_label.text]
	if damage_parts != null:
		var broken: int = damage_parts.get_broken_count()
		if broken > 0:
			_hp_label.text += " [%d CORE EXPOSED]" % broken if broken == 1 else " [%d CORES EXPOSED]" % broken

func _update_tether_visual() -> void:
	if kind != Kind.MEDIC:
		return
	var ally: Node3D = null
	if not _tether_name.is_empty():
		ally = get_parent().get_node_or_null(_tether_name) as Node3D
	if ally == null or ai == AI.DEAD:
		if _tether_vis != null:
			_tether_vis.visible = false
		return
	if _tether_vis == null:
		_tether_vis = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.07
		cyl.bottom_radius = 0.07
		cyl.height = 1.0
		_tether_vis.mesh = cyl
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.35, 1.0, 0.55)
		_tether_vis.material_override = mat
		get_parent().add_child(_tether_vis)
		_tether_vis.top_level = true
	var a: Vector3 = global_position + Vector3(0.0, 1.4, 0.0)
	var b: Vector3 = ally.global_position + Vector3(0.0, 1.2, 0.0)
	var d: Vector3 = b - a
	if d.length() < 0.2:
		_tether_vis.visible = false
		return
	_tether_vis.visible = true
	var up: Vector3 = d.normalized()
	var ref: Vector3 = Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.95 else Vector3.FORWARD
	var xax: Vector3 = up.cross(ref).normalized()
	var zax: Vector3 = xax.cross(up).normalized()
	_tether_vis.global_transform = Transform3D(Basis(xax, up * d.length(), zax), (a + b) * 0.5)

func _exit_tree() -> void:
	if _tether_vis != null and is_instance_valid(_tether_vis):
		_tether_vis.queue_free()

# --------------------------------------------------------------------------------------------
# Server brain
# --------------------------------------------------------------------------------------------

func take_damage(amount: float, impulse: Vector3 = Vector3.ZERO, is_crit: bool = false, stagger_sec: float = 0.0, hit_pos: Vector3 = Vector3.ZERO, attacker_peer: int = 0) -> void:
	if ai == AI.DEAD:
		return
	var eff_amt: float = amount
	var eff_crit: bool = is_crit
	var st: float = stagger_sec

	if _is_authority_host() and damage_parts != null and eff_amt > 0.01:
		var part_res: Dictionary = damage_parts.evaluate_hit(hit_pos, eff_amt, health, max_health)
		var core_hit: bool = bool(part_res["exposed_core_hit"])
		if core_hit:
			var core_mult: float = float(part_res["core_mult"])
			eff_crit = true
			# Scale raw amount so GymDummy's 1.5x crit multiplier lands on the exact unique core_mult (2.25x - 2.65x)
			eff_amt *= (core_mult / EnemyDamageParts.CRIT_BASE_MULT)
			if _core_fx_cd <= 0.0:
				_core_fx_cd = 0.07
				var fx_pos: Vector3 = hit_pos if hit_pos != Vector3.ZERO else (global_position + Vector3(0.0, BODY_HEIGHT[kind] * 0.6, 0.0))
				var c_lbl: String = str(part_res["core_label"])
				var c_col: Color = part_res["core_color"] as Color
				if multiplayer.has_multiplayer_peer():
					_core_crit_fx_rpc.rpc(fx_pos, c_lbl, c_col)
				else:
					_core_crit_fx_rpc(fx_pos, c_lbl, c_col)

		var newly_broken: Array = part_res["newly_broken"] as Array
		if newly_broken.is_empty():
			var dmg_idx: int = int(part_res["part_damaged_idx"])
			if dmg_idx >= 0:
				var ratio: float = float(part_res["part_hp_ratio"])
				if multiplayer.has_multiplayer_peer():
					_crack_armor_part_rpc.rpc(dmg_idx, ratio)
				else:
					_crack_armor_part_rpc(dmg_idx, ratio)
			# Shed elemental damage FX on weapon hits (smoke, melting wax, glowing green ooze, stone & metal chunks)
			if eff_amt >= 4.0 and _elem_hit_fx_cd <= 0.0:
				_elem_hit_fx_cd = 0.07
				var e_pos: Vector3 = hit_pos if hit_pos != Vector3.ZERO else (global_position + Vector3(0.0, BODY_HEIGHT[kind] * 0.55, 0.0))
				var e_dir: Vector3 = _flat(e_pos - global_position)
				if e_dir.length_squared() < 0.01:
					e_dir = _fwd()
				else:
					e_dir = e_dir.normalized()
				var pwr: float = clampf(0.82 + eff_amt / 65.0, 0.85, 1.45)
				if multiplayer.has_multiplayer_peer():
					_damage_element_fx_rpc.rpc(e_pos, e_dir, core_hit, pwr)
				else:
					_damage_element_fx_rpc(e_pos, e_dir, core_hit, pwr)
		else:
			for b_var: Variant in newly_broken:
				var b_idx: int = int(b_var)
				var part_wp: Vector3 = damage_parts.get_part_world_pos(b_idx)
				var b_dir: Vector3 = _flat(part_wp - global_position)
				if b_dir.length_squared() < 0.01:
					b_dir = _fwd()
				else:
					b_dir = b_dir.normalized()
				if multiplayer.has_multiplayer_peer():
					_break_armor_part_rpc.rpc(b_idx, b_dir)
				else:
					_break_armor_part_rpc(b_idx, b_dir)
			st = maxf(st, 0.38)

	# Brute carries super-armour through its Boiler-Hammer Quake; the Weaver can only be staggered between attacks
	if (kind == Kind.BRUTE and _attack == "quake" and (ai == AI.TELEGRAPH or ai == AI.ATTACK)) or (kind == Kind.WEAVER and (ai == AI.TELEGRAPH or ai == AI.ATTACK)):
		st = 0.0
	super.take_damage(eff_amt, impulse, eff_crit, st, hit_pos, attacker_peer)
	if _is_authority_host() and health <= 0.01:
		_die()

func _physics_process(delta: float) -> void:
	if _is_authority_host():
		if ai == AI.DEAD:
			_dead_t += delta
			velocity.x = 0.0
			velocity.z = 0.0
			if _dead_t >= 3.5:
				if multiplayer.has_multiplayer_peer():
					_despawn_rpc.rpc()
				else:
					queue_free()
				return
		else:
			_ai_tick(delta)
			_yaw_accum += delta
			if _yaw_accum >= 0.05 and multiplayer.has_multiplayer_peer():
				_yaw_accum = 0.0
				_sync_yaw_rpc.rpc(rotation.y)
	super._physics_process(delta)

func _die() -> void:
	if ai == AI.DEAD:
		return
	ai = AI.DEAD
	_dead_t = 0.0
	health = 0.0
	_attack = ""
	_net_clip("death")
	if multiplayer.has_multiplayer_peer():
		_death_armor_finish_rpc.rpc()
		_tele_light_rpc.rpc(false, Color.WHITE)
		_tether_rpc.rpc("")
		if kind == Kind.WEAVER:
			_flame_rpc.rpc(false)
	else:
		_death_armor_finish_rpc()
		_tele_light_rpc(false, Color.WHITE)
		_tether_rpc("")
		if kind == Kind.WEAVER:
			_flame_rpc(false)
	_broadcast_status()

func is_dead() -> bool:
	return ai == AI.DEAD

func _players() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n: Node in get_tree().get_nodes_in_group("player"):
		var p: Node3D = n as Node3D
		if p != null and is_instance_valid(p) and p.has_method("receive_hit"):
			out.append(p)
	return out

func _pick_target() -> Node3D:
	var best: Node3D = null
	var best_d: float = 1.0e9
	var top_peer_player: Node3D = null
	for p: Node3D in _players():
		if bool(p.get("is_wraith_smoke")):
			continue
		var d: float = p.global_position.distance_to(global_position)
		if top_threat_peer > 0 and p.get_multiplayer_authority() == top_threat_peer and d < 45.0:
			top_peer_player = p
		if d < best_d:
			best_d = d
			best = p
	return top_peer_player if top_peer_player != null else best

func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)

func _dir_to(p: Vector3) -> Vector3:
	var d: Vector3 = _flat(p - global_position)
	return d.normalized() if d.length_squared() > 0.0001 else -global_transform.basis.z

func _face(dir: Vector3, delta: float, rate: float = 10.0) -> void:
	if dir.length_squared() < 0.0001:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(rate * delta, 0.0, 1.0))

func _fwd() -> Vector3:
	return _flat(-global_transform.basis.z).normalized()

func _move(dir: Vector3, speed: float, delta: float) -> void:
	var want: Vector3 = dir * speed
	velocity.x = lerpf(velocity.x, want.x, clampf(delta * 9.0, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, want.z, clampf(delta * 9.0, 0.0, 1.0))

func _halt(delta: float) -> void:
	velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 12.0, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 12.0, 0.0, 1.0))

func _ready_cd(n: String) -> bool:
	return float(_cd.get(n, 0.0)) <= 0.0

func _loco_clip(speed: float) -> void:
	var h: float = Vector2(velocity.x, velocity.z).length()
	var clip: String = "idle"
	if h > 4.2 and _anim != null and _anim.has_animation("run"):
		clip = "run"
	elif h > 0.6:
		clip = "walk"
	if kind == Kind.MEDIC and _tether_ally != null and h < 0.8:
		clip = "attack_tether"
	_net_clip(clip, clampf(speed, 0.6, 1.6))

func _ai_tick(delta: float) -> void:
	if health <= 0.01:
		_die()
		return
	_state_t += delta
	for k: Variant in _cd.keys():
		_cd[k] = maxf(0.0, float(_cd[k]) - delta)
	_summon_cd = maxf(0.0, _summon_cd - delta)
	if kind == Kind.WEAVER:
		_update_phase()
	if stagger_timer > 0.0:
		if ai != AI.STAGGERED:
			_enter_stagger()
		_halt(delta)
		return
	elif ai == AI.STAGGERED:
		ai = AI.CHASE
		_state_t = 0.0
		_current_clip = ""
	_target = _pick_target()
	if blind_time_left > 0.0:
		if ai == AI.TELEGRAPH or ai == AI.ATTACK:
			_cancel_attack()
		_net_clip("walk")
		return
	match ai:
		AI.SPAWN:
			_halt(delta)
			_net_clip("idle")
			if _state_t >= spawn_grace:
				ai = AI.CHASE
				_state_t = 0.0
		AI.CHASE:
			_tick_chase(delta)
		AI.TELEGRAPH:
			_tick_telegraph(delta)
		AI.ATTACK:
			_tick_attack(delta)
		AI.RECOVER:
			_halt(delta)
			if _state_t >= recover_time:
				ai = AI.CHASE
				_state_t = 0.0
	if kind == Kind.MEDIC:
		_tick_medic_tether(delta)

func _enter_stagger() -> void:
	_cancel_attack()
	ai = AI.STAGGERED
	_state_t = 0.0
	_current_clip = ""
	_net_clip("stagger")
	if kind == Kind.MEDIC:
		_set_tether(null)

func _cancel_attack() -> void:
	_attack = ""
	ai = AI.RECOVER
	_state_t = 0.0
	_current_clip = ""
	if multiplayer.has_multiplayer_peer():
		_tele_light_rpc.rpc(false, Color.WHITE)
		if kind == Kind.WEAVER:
			_flame_rpc.rpc(false)
	else:
		_tele_light_rpc(false, Color.WHITE)
		if kind == Kind.WEAVER:
			_flame_rpc(false)

# ---- chase / decision making per kind -------------------------------------------------------

func _tick_chase(delta: float) -> void:
	if _target == null:
		_halt(delta)
		_net_clip("idle")
		return
	var to_t: Vector3 = _dir_to(_target.global_position)
	var dist: float = _flat(_target.global_position - global_position).length()
	var spd: float = MOVE_SPEED[kind]
	match kind:
		Kind.ARCHER:
			_face(to_t, delta, 9.0)
			if dist < archer_preferred_min:
				_move(-to_t, spd * 1.1, delta)
			elif dist > archer_preferred_max:
				_move(to_t, spd, delta)
			else:
				_strafe_t -= delta
				if _strafe_t <= 0.0:
					_strafe_t = randf_range(1.6, 3.2)
					_strafe_sign = -_strafe_sign
				_move(to_t.cross(Vector3.UP) * _strafe_sign, spd * 0.7, delta)
			if dist < 28.0:
				if _ready_cd("lob") and dist > 7.0 and randf() < 0.012:
					_begin_attack("lob")
				elif _ready_cd("bolt"):
					_begin_attack("bolt")
		Kind.SAPPER:
			_face(to_t, delta, 12.0)
			_move(to_t, spd, delta)
			if dist <= sapper_dive_range and _ready_cd("dive"):
				_begin_attack("dive")
		Kind.MEDIC:
			_tick_medic_move(delta, to_t, dist, spd)
		Kind.BRUTE:
			_face(to_t, delta, 5.0)
			_move(to_t, spd, delta)
			if dist < brute_backhand_reach - 0.4 and _ready_cd("backhand"):
				_begin_attack("backhand")
			elif dist > 4.0 and dist < 14.0 and _ready_cd("quake"):
				_begin_attack("quake")
		Kind.WEAVER:
			_face(to_t, delta, 4.0)
			var keep: float = 7.0
			if dist > keep + 2.0:
				_move(to_t, spd, delta)
			elif dist < keep - 3.0:
				_move(-to_t, spd * 0.5, delta)
			else:
				_halt(delta)
			_weaver_choose(dist)
	if ai == AI.CHASE:
		_loco_clip(1.0)

func _tick_medic_move(delta: float, to_t: Vector3, dist: float, spd: float) -> void:
	var wounded: FoundryEnemy = _find_wounded_ally()
	_face(to_t, delta, 7.0)
	var anchor: Vector3 = global_position
	if wounded != null:
		anchor = wounded.global_position + _dir_to(wounded.global_position) * 0.0
		var away: Vector3 = _flat(wounded.global_position - _target.global_position).normalized()
		anchor = wounded.global_position + away * 5.0
	var to_anchor: Vector3 = _flat(anchor - global_position)
	if dist < medic_ring_radius * 0.85 and _ready_cd("cauterize"):
		_begin_attack("cauterize")
		return
	if dist < 10.0:
		_move(-to_t, spd * 1.15, delta)
	elif wounded != null and to_anchor.length() > 2.0:
		_move(to_anchor.normalized(), spd, delta)
	elif dist > 15.0:
		_move(to_t, spd * 0.8, delta)
	else:
		_halt(delta)

func _find_wounded_ally() -> FoundryEnemy:
	var best: FoundryEnemy = null
	var best_ratio: float = 0.92
	for n: Node in get_parent().get_children():
		var e: FoundryEnemy = n as FoundryEnemy
		if e == null or e == self or e.ai == AI.DEAD or e.kind == Kind.WEAVER:
			continue
		var ratio: float = e.health / maxf(1.0, e.max_health)
		if ratio < best_ratio and e.global_position.distance_to(global_position) <= medic_tether_range:
			best_ratio = ratio
			best = e
	return best

func _set_tether(ally: FoundryEnemy) -> void:
	if ally == _tether_ally:
		return
	_tether_ally = ally
	var nm: String = String(ally.name) if ally != null else ""
	if multiplayer.has_multiplayer_peer():
		_tether_rpc.rpc(nm)
	else:
		_tether_rpc(nm)

func _tick_medic_tether(delta: float) -> void:
	if ai == AI.DEAD or ai == AI.STAGGERED or ai == AI.TELEGRAPH or ai == AI.ATTACK:
		return
	var ally: FoundryEnemy = _tether_ally
	if ally == null or not is_instance_valid(ally) or ally.ai == AI.DEAD or ally.health >= ally.max_health - 0.5 or ally.global_position.distance_to(global_position) > medic_tether_range + 3.0:
		ally = _find_wounded_ally()
		_set_tether(ally)
	if ally == null:
		return
	ally.health = minf(ally.max_health, ally.health + ally.max_health * medic_heal_per_sec * delta)
	_heal_push_accum += delta
	if _heal_push_accum >= 0.25:
		_heal_push_accum = 0.0
		ally._broadcast_status()

func _update_phase() -> void:
	var ratio: float = health / maxf(1.0, max_health)
	var np: int = 1
	if ratio < weaver_phase3_hp:
		np = 3
	elif ratio < weaver_phase2_hp:
		np = 2
	if np != phase and ai != AI.DEAD:
		if np == 2:
			_enter_boss_mode(2, "MOLTEN OVERDRIVE", Color(1.0, 0.44, 0.12))
			var sq2: Array[int] = []
			sq2.assign([Kind.ARCHER, Kind.SAPPER, Kind.SAPPER])
			_summon_tactical_wave(sq2, 3)
			_summon_cd = 22.0
		else:
			_enter_boss_mode(3, "MELTDOWN CRUCIBLE", Color(1.0, 0.86, 0.24))
			var sq3: Array[int] = []
			sq3.assign([Kind.SAPPER, Kind.ARCHER, Kind.MEDIC, Kind.SAPPER])
			_summon_tactical_wave(sq3, 4)
			_summon_cd = 20.0

func _adds_provider() -> Node:
	# The arena / test room that owns this enemy provides spawn_adds()
	var owner_room: Node = get_parent().get_parent() if get_parent() != null else null
	if owner_room != null and owner_room.has_method("spawn_adds"):
		return owner_room
	return get_tree().get_first_node_in_group("arena_spawner")

func _count_live_adds() -> int:
	if get_parent() == null:
		return 0
	var n: int = 0
	for c: Node in get_parent().get_children():
		var e: FoundryEnemy = c as FoundryEnemy
		if e != null and e != self and e.ai != AI.DEAD and not e.is_boss():
			n += 1
	return n

func _summon_tactical_wave(squad: Array[int], max_live_cap: int) -> int:
	## Anti-clutter boss reinforcement director:
	## Keeps summons intense & high-priority without overcrowding the arena!
	var sp: Node = _adds_provider()
	if sp == null or not sp.has_method("spawn_adds"):
		return 0
	var live: int = _count_live_adds()
	var slots: int = maxi(0, max_live_cap - live)
	if slots <= 0 or squad.is_empty():
		return 0
	var to_spawn: int = mini(slots, squad.size())
	var base_ang: float = randf() * TAU
	var ring_dist: float = clampf(BODY_RADIUS[kind] + 8.5, 9.5, 13.5)
	for i: int in range(to_spawn):
		var ang: float = base_ang + TAU * (float(i) / float(maxi(1, to_spawn)))
		var spawn_pos: Vector3 = global_position + Vector3(cos(ang), 0.0, sin(ang)) * ring_dist
		sp.call("spawn_adds", squad[i], 1, spawn_pos)
		_emit_blast(spawn_pos, 2.0, Color(1.0, 0.72, 0.28) if kind == Kind.WEAVER else (Color(0.35, 1.0, 0.45) if kind == Kind.FABRICATOR else Color(1.0, 0.84, 0.28)))
	_emit_popup(global_position + Vector3(0.0, BODY_HEIGHT[kind] + 0.7, 0.0), "REINFORCEMENTS (%d)!" % to_spawn, Color(1.0, 0.82, 0.35))
	return to_spawn

func _summon_adds(count: int) -> void:
	var sq: Array[int] = []
	for _i: int in range(count):
		sq.append(Kind.SAPPER)
	_summon_tactical_wave(sq, 3 if phase <= 2 else 4)

func _weaver_choose(dist: float) -> void:
	var speed_scale: float = 1.0 - 0.18 * float(phase - 1)
	if phase >= 3 and _ready_cd("crucible_rain"):
		_begin_attack("crucible_rain")
	elif phase >= 2 and _ready_cd("wax_grid"):
		_begin_attack("wax_grid")
	elif dist < 7.5 and _ready_cd("lunge"):
		_begin_attack("lunge")
	elif _ready_cd("flame") and dist < weaver_flame_range:
		_begin_attack("flame")
	elif _ready_cd("web") and dist > 4.5:
		_begin_attack("web")
	elif phase >= 2 and _summon_cd <= 0.0 and _count_live_adds() < (2 if phase == 2 else 3):
		_summon_cd = 24.0 * speed_scale
		var sq: Array[int] = []
		if phase == 2:
			sq.assign([Kind.ARCHER, Kind.SAPPER])
		else:
			sq.assign([Kind.SAPPER, Kind.ARCHER, Kind.MEDIC])
		_summon_tactical_wave(sq, 3 if phase == 2 else 4)

# ---- attack state machine -------------------------------------------------------------------

func _begin_attack(name_: String) -> void:
	var def: Dictionary = ATTACKS[name_]
	_attack = name_
	ai = AI.TELEGRAPH
	_state_t = 0.0
	_impact_done = false
	_hit_peers.clear()
	_current_clip = ""
	_net_clip(str(def["tele"]))
	var col: Color = Color(1.0, 0.5, 0.15)
	if _target != null:
		_locked_pos = _target.global_position
		_locked_dir = _dir_to(_locked_pos)
	else:
		_locked_pos = global_position + _fwd() * 6.0
		_locked_dir = _fwd()
	match name_:
		"lob":
			_locked_pos = _predict_target(lob_flight_time)
			_emit_indicator(0, _locked_pos, 0.0, slick_radius, 0.0, float(def["tele_t"]), Color(1.0, 0.6, 0.1))
		"dive":
			col = Color(1.0, 0.25, 0.1)
			_emit_indicator(0, _locked_pos, 0.0, sapper_blast_radius, 0.0, float(def["tele_t"]) + 0.4, Color(1.0, 0.2, 0.1))
		"cauterize":
			col = Color(1.0, 0.8, 0.3)
			_emit_indicator(0, global_position, 0.0, medic_ring_radius, 0.0, float(def["tele_t"]), Color(1.0, 0.8, 0.3))
		"quake":
			_emit_indicator(1, global_position, rotation.y, brute_quake_length, brute_quake_width, float(def["tele_t"]), Color(1.0, 0.4, 0.15))
		"flame":
			col = Color(1.0, 0.35, 0.1)
		"lunge":
			col = Color(0.9, 0.3, 1.0)
		"wax_grid":
			col = Color(1.0, 0.42, 0.08)
			_boss_lane_dirs.clear()
			var lanes: int = 4 if phase < 3 else 6
			var base_a: float = atan2(-_locked_dir.x, -_locked_dir.z) + (PI / float(lanes))
			for li: int in range(lanes):
				var a: float = base_a + TAU * float(li) / float(lanes)
				var d: Vector3 = Vector3(-sin(a), 0.0, -cos(a))
				_boss_lane_dirs.append(d)
				_emit_indicator(1, global_position, a, 17.5, 2.6, float(def["tele_t"]), Color(1.0, 0.42, 0.08))
		"crucible_rain":
			col = Color(1.0, 0.78, 0.18)
			_boss_rain_pts.clear()
			for p: Node3D in _players():
				_boss_rain_pts.append(_predict_target(0.65) if p == _target else p.global_position)
			var extra_r: int = maxi(3, 5 - _boss_rain_pts.size())
			for ri: int in range(extra_r):
				var ang: float = TAU * float(ri) / float(extra_r) + randf_range(-0.35, 0.35)
				var pt: Vector3 = global_position + Vector3(cos(ang), 0.0, sin(ang)) * randf_range(6.5, 13.5)
				pt.y = global_position.y
				_boss_rain_pts.append(pt)
			for rpt: Vector3 in _boss_rain_pts:
				_emit_indicator(0, rpt, 0.0, 3.4, 0.0, float(def["tele_t"]), Color(1.0, 0.50, 0.12))
	if multiplayer.has_multiplayer_peer():
		_tele_light_rpc.rpc(true, col)
	else:
		_tele_light_rpc(true, col)

func _emit_indicator(shape: int, pos: Vector3, yaw: float, a: float, b: float, dur: float, col: Color) -> void:
	if multiplayer.has_multiplayer_peer():
		_indicator_rpc.rpc(shape, pos, yaw, a, b, dur, col)
	else:
		_indicator_rpc(shape, pos, yaw, a, b, dur, col)

func _predict_target(lead: float) -> Vector3:
	if _target == null:
		return global_position + _fwd() * 8.0
	var v: Vector3 = Vector3.ZERO
	if _target is CharacterBody3D:
		v = (_target as CharacterBody3D).velocity
	var p: Vector3 = _target.global_position + Vector3(v.x, 0.0, v.z) * lead
	p.y = global_position.y
	return p

func _tick_telegraph(delta: float) -> void:
	var def: Dictionary = ATTACKS[_attack]
	# Track the target only for the first half of the wind-up, then commit (so dodging is learnable)
	var tele_t: float = float(def["tele_t"])
	if _target != null and _state_t < tele_t * 0.6 and _attack != "lob":
		_face(_dir_to(_target.global_position), delta, 9.0)
		if _attack == "dive":
			_locked_pos = _target.global_position
	if _attack == "lunge" or _attack == "web" or _attack == "bolt":
		_locked_dir = _dir_to(_target.global_position) if (_target != null and _state_t < tele_t * 0.6) else _locked_dir
	_halt(delta)
	if _state_t >= tele_t:
		ai = AI.ATTACK
		_state_t = 0.0
		_quake_front = 0.0
		_net_clip(str(def["atk"]))
		if _attack == "flame":
			_flame_start()

func _flame_start() -> void:
	_flame_hit_cd.clear()
	if multiplayer.has_multiplayer_peer():
		_flame_rpc.rpc(true)
	else:
		_flame_rpc(true)

func _tick_attack(delta: float) -> void:
	var def: Dictionary = ATTACKS[_attack]
	var dur: float = float(def["dur"])
	var impact: float = float(def["impact"])
	if _attack == "dive":
		_tick_dive(delta)
	elif _attack == "lunge":
		if _state_t < 0.4:
			velocity.x = _locked_dir.x * weaver_lunge_speed
			velocity.z = _locked_dir.z * weaver_lunge_speed
		else:
			_halt(delta)
		_lunge_hit_check()
	elif _attack == "quake":
		_halt(delta)
		if _impact_done:
			_tick_quake(delta)
	elif _attack == "flame":
		_tick_flame(delta)
	else:
		_halt(delta)
	if not _impact_done and _state_t >= impact and _attack != "dive" and _attack != "lunge" and _attack != "flame":
		_impact_done = true
		_do_impact()
	if _attack == "dive" and not _impact_done and _state_t >= impact:
		_impact_done = true
		_do_impact()
		return
	if _state_t >= dur:
		_end_attack()

func _end_attack() -> void:
	var def: Dictionary = ATTACKS[_attack]
	var cd: float = float(def["cd"])
	if kind == Kind.WEAVER:
		cd *= (1.0 - 0.18 * float(phase - 1))
	_cd[_attack] = cd * randf_range(0.9, 1.15)
	if _attack == "flame":
		if multiplayer.has_multiplayer_peer():
			_flame_rpc.rpc(false)
		else:
			_flame_rpc(false)
	_attack = ""
	ai = AI.RECOVER
	_state_t = 0.0
	_current_clip = ""
	if multiplayer.has_multiplayer_peer():
		_tele_light_rpc.rpc(false, Color.WHITE)
	else:
		_tele_light_rpc(false, Color.WHITE)

func _hurt(p: Node3D, dmg: float, as_projectile: bool) -> String:
	return str(p.call("receive_hit", dmg * dmg_mult, self, global_position, as_projectile))

func _grounded(p: Node3D) -> bool:
	if p is CharacterBody3D and (p as CharacterBody3D).is_on_floor():
		return true
	return p.global_position.y - _get_floor_y_at(p.global_position) < 0.85

func _next_orb_name() -> String:
	_orb_seq += 1
	return "%s_orb_%d" % [String(name), _orb_seq]

func _fire_orb(from: Vector3, dir: Vector3, speed: float, dmg: float, col: Color) -> void:
	var nm: String = _next_orb_name()
	if multiplayer.has_multiplayer_peer():
		_spawn_orb_rpc.rpc(nm, from, dir.normalized() * speed, dmg * dmg_mult, col)
	else:
		_spawn_orb_rpc(nm, from, dir.normalized() * speed, dmg * dmg_mult, col)

func _muzzle() -> Vector3:
	return global_position + Vector3(0.0, BODY_HEIGHT[kind] * 0.65, 0.0) + _fwd() * 0.6

func _aim_at_target() -> Vector3:
	var tp: Vector3 = (_target.global_position if _target != null else _locked_pos) + Vector3(0.0, 1.1, 0.0)
	return (tp - _muzzle()).normalized()

func _do_impact() -> void:
	match _attack:
		"bolt":
			var abase: Vector3 = _aim_at_target()
			var aspread: float = deg_to_rad(bullet_fan_spread_deg)
			for ai: int in range(archer_fan_count):
				var aoff: float = (float(ai) - float(archer_fan_count - 1) * 0.5) * aspread
				_fire_orb(_muzzle(), abase.rotated(Vector3.UP, aoff), archer_bolt_speed, archer_bolt_damage, Color(1.0, 0.78, 0.28))
		"lob":
			if multiplayer.has_multiplayer_peer():
				_spawn_slick_rpc.rpc(_locked_pos, lob_flight_time)
			else:
				_spawn_slick_rpc(_locked_pos, lob_flight_time)
		"dive":
			_sapper_explode()
		"cauterize":
			_emit_blast(global_position, medic_ring_radius, Color(1.0, 0.8, 0.3))
			for p: Node3D in _players():
				if _flat(p.global_position - global_position).length() <= medic_ring_radius and _grounded(p):
					_hurt(p, medic_ring_damage, true)
		"quake":
			_quake_front = 0.0
			_emit_indicator(1, global_position, rotation.y, brute_quake_length, brute_quake_width, 0.3, Color(1.0, 0.85, 0.3))
		"backhand":
			var f: Vector3 = _fwd()
			for p: Node3D in _players():
				var rel: Vector3 = _flat(p.global_position - global_position)
				if rel.length() <= brute_backhand_reach and rel.normalized().dot(f) > 0.15:
					_hurt(p, brute_backhand_damage, false)
		"web":
			var count: int = 3 if phase < 2 else (5 if phase == 2 else 7)
			var base: Vector3 = _aim_at_target()
			var spread: float = deg_to_rad(10.5)
			for i: int in range(count):
				var off: float = (float(i) - float(count - 1) * 0.5) * spread
				_fire_orb(_muzzle(), base.rotated(Vector3.UP, off), weaver_web_speed, weaver_web_damage, Color(0.82, 0.9, 1.0))
			# Bullet-hell ring at player torso height (+1.05m) with a dodgeable gap that rotates each cast (double-wave in Mode 2/3!)
			var ring_muzzle: Vector3 = global_position + Vector3(0.0, 1.05, 0.0)
			var ring_n: int = weaver_ring_count + phase * 4
			var gap: int = randi() % ring_n
			for ri: int in range(ring_n):
				if ri == gap or ri == (gap + 1) % ring_n:
					continue
				var ang: float = TAU * float(ri) / float(ring_n)
				_fire_orb(ring_muzzle, Vector3.FORWARD.rotated(Vector3.UP, ang), weaver_web_speed * 0.72, weaver_web_damage * 0.8, Color(0.7, 0.82, 1.0))
			if phase >= 2:
				var ring2: int = 10 + (4 if phase >= 3 else 0)
				var gap2: int = (gap + ring2 / 2) % ring2
				for ri2: int in range(ring2):
					if ri2 == gap2 or ri2 == (gap2 + 1) % ring2:
						continue
					var ang2: float = TAU * (float(ri2) + 0.5) / float(ring2)
					_fire_orb(ring_muzzle, Vector3.FORWARD.rotated(Vector3.UP, ang2), weaver_web_speed * 0.50, weaver_web_damage * 0.75, Color(1.0, 0.62, 0.22))
		"wax_grid":
			_strike_boss_lanes(_boss_lane_dirs, 17.5, 2.6, 36.0, Color(1.0, 0.44, 0.10), true)
		"crucible_rain":
			for rpt: Vector3 in _boss_rain_pts:
				var fy: float = _get_floor_y_at(rpt)
				var g_rpt: Vector3 = Vector3(rpt.x, fy, rpt.z)
				_emit_blast(g_rpt, 3.4, Color(1.0, 0.48, 0.12))
				if get_parent() != null:
					VfxManager.spawn_melting_wax_splatter(get_parent(), g_rpt + Vector3(0.0, 0.6, 0.0), Vector3.UP, fy, 4, 1.1)
					VfxManager.spawn_smoke_plume(get_parent(), g_rpt + Vector3(0.0, 0.4, 0.0), Color(0.20, 0.16, 0.14), 3, 1.1, 2.0, 0.9, Color(1.0, 0.45, 0.10, 0.55))
				for p: Node3D in _players():
					if _flat(p.global_position - g_rpt).length() <= 3.4 and _grounded(p):
						_hurt(p, 44.0, true)
				if multiplayer.has_multiplayer_peer():
					_spawn_slick_rpc.rpc(g_rpt, 0.15)
				else:
					_spawn_slick_rpc(g_rpt, 0.15)
			# Jumpable low radial fire ring to weave through after meteors hit
			var low_muzzle: Vector3 = global_position + Vector3(0.0, 0.65, 0.0)
			for k: int in range(10):
				var ang: float = TAU * float(k) / 10.0
				_fire_orb(low_muzzle, Vector3.FORWARD.rotated(Vector3.UP, ang), 11.5, 16.0, Color(1.0, 0.56, 0.14))

func _strike_boss_lanes(dirs: Array[Vector3], lane_len: float, lane_width: float, dmg: float, col: Color, spawn_wax_tips: bool = false) -> void:
	for d: Vector3 in dirs:
		_emit_blast(global_position + d * (lane_len * 0.42), 2.5, col)
		_emit_blast(global_position + d * (lane_len * 0.84), 2.5, col)
		if spawn_wax_tips:
			var tip: Vector3 = global_position + d * (lane_len * 0.72)
			if multiplayer.has_multiplayer_peer():
				_spawn_slick_rpc.rpc(tip, 0.12)
			else:
				_spawn_slick_rpc(tip, 0.12)
	for p: Node3D in _players():
		if not _grounded(p):
			continue
		var rel: Vector3 = _flat(p.global_position - global_position)
		for d: Vector3 in dirs:
			var along: float = rel.dot(d)
			var lat: float = absf(rel.dot(d.cross(Vector3.UP)))
			if along > 0.6 and along <= lane_len and lat <= lane_width * 0.52:
				_hurt(p, dmg, true)
				break

func _emit_blast(pos: Vector3, radius: float, col: Color) -> void:
	if multiplayer.has_multiplayer_peer():
		_blast_fx_rpc.rpc(pos, radius, col)
	else:
		_blast_fx_rpc(pos, radius, col)

func _tick_dive(delta: float) -> void:
	if _state_t < 0.05 and is_on_floor():
		var to_lock: Vector3 = _flat(_locked_pos - global_position)
		var t: float = maxf(0.1, float(ATTACKS["dive"]["impact"]))
		velocity.x = to_lock.x / t
		velocity.z = to_lock.z / t
		velocity.y = 5.0
	_face(_dir_to(_locked_pos), delta, 14.0)

func _sapper_explode() -> void:
	var pos: Vector3 = global_position
	_emit_blast(pos, sapper_blast_radius, Color(1.0, 0.42, 0.1))
	for p: Node3D in _players():
		if p.global_position.distance_to(pos) <= sapper_blast_radius:
			_hurt(p, sapper_blast_damage, true)
	# Detonation consumes the Sapper (no kill credit)
	ai = AI.DEAD
	_dead_t = 2.4
	health = 0.0
	_attack = ""
	_net_clip("death")
	if multiplayer.has_multiplayer_peer():
		_death_armor_finish_rpc.rpc()
		_tele_light_rpc.rpc(false, Color.WHITE)
	else:
		_death_armor_finish_rpc()
		_tele_light_rpc(false, Color.WHITE)
	_broadcast_status()

func _tick_quake(delta: float) -> void:
	_quake_front += brute_quake_speed * delta
	var f: Vector3 = _fwd()
	var right: Vector3 = f.cross(Vector3.UP)
	for p: Node3D in _players():
		var pid: int = p.get_multiplayer_authority()
		if _hit_peers.has(pid):
			continue
		var rel: Vector3 = _flat(p.global_position - global_position)
		var along: float = rel.dot(f)
		var lat: float = absf(rel.dot(right))
		if along > 0.3 and along <= minf(_quake_front, brute_quake_length) and lat <= brute_quake_width * 0.5 and _grounded(p):
			_hit_peers[pid] = true
			_hurt(p, brute_quake_damage, true)

func _lunge_hit_check() -> void:
	if _state_t < 0.08 or _state_t > 0.5:
		return
	for p: Node3D in _players():
		var pid: int = p.get_multiplayer_authority()
		if _hit_peers.has(pid):
			continue
		if _flat(p.global_position - global_position).length() <= BODY_RADIUS[kind] + 1.9:
			_hit_peers[pid] = true
			_hurt(p, weaver_lunge_damage, false)

func _tick_flame(delta: float) -> void:
	# The boss sweeps its whole body left -> right while the flame beam burns the line in front of it
	_halt(delta)
	var sweep_t: float = clampf((_state_t - 0.2) / 1.1, 0.0, 1.0)
	var base_yaw: float = atan2(-_locked_dir.x, -_locked_dir.z)
	var arc: float = deg_to_rad(95.0 if phase < 3 else 130.0)
	rotation.y = base_yaw + lerpf(arc * 0.5, -arc * 0.5, sweep_t)
	if _state_t < 0.2 or _state_t > 1.35:
		return
	for k: Variant in _flame_hit_cd.keys():
		_flame_hit_cd[k] = maxf(0.0, float(_flame_hit_cd[k]) - delta)
	var f: Vector3 = _fwd()
	var right: Vector3 = f.cross(Vector3.UP)
	for p: Node3D in _players():
		var pid: int = p.get_multiplayer_authority()
		if float(_flame_hit_cd.get(pid, 0.0)) > 0.0:
			continue
		var rel: Vector3 = _flat(p.global_position - global_position)
		var along: float = rel.dot(f)
		if along > 0.3 and along <= weaver_flame_range and absf(rel.dot(right)) <= 0.9 + along * 0.06 and p.global_position.y - global_position.y < 1.1:
			_flame_hit_cd[pid] = 0.45
			_hurt(p, weaver_flame_damage, true)
