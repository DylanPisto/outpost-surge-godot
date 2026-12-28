class_name TankGear
extends RefCounted
## Bone-attached 3D Foundry Axe-Shotgun (right hand: weapon_R) and Holdable Energy Shield (left arm: hand_L)
## for Vanguard (Tank, hero_id == 0). Moves 1:1 with every animation clip and responds to firing, pumping,
## blocking, charging, shield meter level, and blocked hit impacts.

var _skeleton: Skeleton3D = null
var _player: Node3D = null

var _gun_attach: BoneAttachment3D = null
var _gun_root: Node3D = null
var _pump_slide: MeshInstance3D = null
var _muzzle_tip: Marker3D = null

var _shield_attach: BoneAttachment3D = null
var _shield_gauntlet: Node3D = null
var _shield_wall_pivot: Node3D = null
var _shield_panel_mat: StandardMaterial3D = null
var _shield_frame_mat: StandardMaterial3D = null
var _shield_core_mat: StandardMaterial3D = null

var _deploy_blend: float = 0.0
var _pump_t: float = 0.0
var _shield_hit_flash: float = 0.0
var _pulse_time: float = 0.0

func attach(skeleton: Skeleton3D, player: Node3D) -> void:
	detach()
	_skeleton = skeleton
	_player = player
	if _skeleton == null or not is_instance_valid(_skeleton):
		return

	var wr_idx: int = _skeleton.find_bone("weapon_R")
	if wr_idx >= 0:
		_build_axe_shotgun(wr_idx)

	var hl_idx: int = _skeleton.find_bone("hand_L")
	if hl_idx < 0:
		hl_idx = _skeleton.find_bone("weapon_L")
	if hl_idx >= 0:
		_build_energy_shield(hl_idx)

func detach() -> void:
	if _gun_attach != null and is_instance_valid(_gun_attach):
		_gun_attach.queue_free()
	if _shield_attach != null and is_instance_valid(_shield_attach):
		_shield_attach.queue_free()
	_gun_attach = null
	_gun_root = null
	_pump_slide = null
	_muzzle_tip = null
	_shield_attach = null
	_shield_gauntlet = null
	_shield_wall_pivot = null
	_shield_panel_mat = null
	_shield_frame_mat = null
	_shield_core_mat = null
	_skeleton = null
	_player = null
	_deploy_blend = 0.0
	_pump_t = 0.0
	_shield_hit_flash = 0.0

func is_attached() -> bool:
	return _gun_attach != null and is_instance_valid(_gun_attach) and _shield_attach != null and is_instance_valid(_shield_attach)

func trigger_shot_pump() -> void:
	_pump_t = 0.44

func trigger_shield_hit() -> void:
	_shield_hit_flash = 1.0

func get_deploy_blend() -> float:
	return _deploy_blend

func get_pump_offset() -> float:
	if _pump_slide != null and is_instance_valid(_pump_slide):
		return _pump_slide.position.z
	return -0.34

func get_muzzle_world_pos() -> Vector3:
	if _muzzle_tip != null and is_instance_valid(_muzzle_tip):
		return _muzzle_tip.global_position
	return Vector3.ZERO

func update_gear(delta: float, is_blocking: bool, is_charging: bool, shield_frac: float) -> void:
	var dt: float = minf(delta, 0.05)
	_pulse_time += dt
	_shield_hit_flash = maxf(0.0, _shield_hit_flash - dt * 5.2)

	# 1. Animated Axe-Shotgun pump-action slide cycle (racks back & slams forward after blast!)
	if _pump_t > 0.0:
		_pump_t = maxf(0.0, _pump_t - dt)
	if _pump_slide != null and is_instance_valid(_pump_slide):
		var rack: float = 0.0
		if _pump_t > 0.04 and _pump_t < 0.34:
			var frac: float = clampf((0.34 - _pump_t) / 0.30, 0.0, 1.0)
			rack = sin(frac * PI)
		_pump_slide.position.z = lerpf(-0.34, -0.18, rack)

	# 2. Smoothly deploy/stow the Holdable Energy Shield on Vanguard's left arm
	var want_deploy: bool = is_blocking or is_charging
	var target_deploy: float = 1.0 if want_deploy else 0.0
	var rate: float = 20.0 if want_deploy else 14.0
	_deploy_blend = lerpf(_deploy_blend, target_deploy, 1.0 - exp(-rate * dt))

	if _shield_wall_pivot != null and is_instance_valid(_shield_wall_pivot):
		var show_wall: bool = _deploy_blend > 0.03
		_shield_wall_pivot.visible = show_wall
		if show_wall:
			# Springy hard-light projection unfold from the left gauntlet emitter
			var sx: float = lerpf(0.18, 1.0, clampf(_deploy_blend * 1.15, 0.0, 1.0))
			var sy: float = lerpf(0.12, 1.0, clampf(_deploy_blend, 0.0, 1.0))
			var pulse: float = 1.0 + 0.015 * sin(_pulse_time * 14.0) + _shield_hit_flash * 0.05
			_shield_wall_pivot.scale = Vector3(sx * pulse, sy * pulse, 1.0)
			# Align deployed shield wall cleanly perpendicular to player facing so it protects forward cleanly!
			if _player != null and is_instance_valid(_player):
				var target_basis: Basis = _player.global_transform.basis.orthonormalized()
				var cur_basis: Basis = _shield_wall_pivot.global_transform.basis.orthonormalized()
				var q_cur: Quaternion = cur_basis.get_rotation_quaternion()
				var q_tgt: Quaternion = target_basis.get_rotation_quaternion()
				var aligned: Basis = Basis(q_cur.slerp(q_tgt, clampf(_deploy_blend * 0.92, 0.0, 1.0))).orthonormalized()
				_shield_wall_pivot.global_transform = Transform3D(aligned, _shield_wall_pivot.global_position)
				# Position shield center slightly ahead of left forearm toward player centerline
				var p_fwd: Vector3 = -_player.global_transform.basis.z
				var p_right: Vector3 = _player.global_transform.basis.x
				var desired_pos: Vector3 = _shield_gauntlet.global_position + p_fwd * (0.28 * _deploy_blend) + p_right * (0.22 * _deploy_blend)
				_shield_wall_pivot.global_position = desired_pos

	# Dynamic shield integrity color shift (Cyan-Gold healthy -> Amber worn -> Crimson critical + white hit flash!)
	var base_col: Color = Color(0.16, 0.88, 1.0)
	if shield_frac < 0.28:
		base_col = Color(1.0, 0.24, 0.18)
	elif shield_frac < 0.55:
		base_col = Color(1.0, 0.66, 0.16)
	var flash_col: Color = base_col.lerp(Color(1.0, 0.98, 0.92), _shield_hit_flash * 0.85)

	if _shield_panel_mat != null:
		_shield_panel_mat.albedo_color = Color(flash_col.r, flash_col.g, flash_col.b, 0.30 + _shield_hit_flash * 0.28)
		_shield_panel_mat.emission = flash_col
		_shield_panel_mat.emission_energy_multiplier = 1.85 + _shield_hit_flash * 2.4
	if _shield_frame_mat != null:
		_shield_frame_mat.albedo_color = flash_col
		_shield_frame_mat.emission = flash_col
		_shield_frame_mat.emission_energy_multiplier = 2.6 + _shield_hit_flash * 2.5
	if _shield_core_mat != null:
		_shield_core_mat.emission = flash_col
		_shield_core_mat.emission_energy_multiplier = 2.2 + (1.4 if want_deploy else 0.0) + _shield_hit_flash * 2.0

func _build_axe_shotgun(bone_idx: int) -> void:
	_gun_attach = BoneAttachment3D.new()
	_gun_attach.name = "VanguardAxeShotgunAttach"
	_gun_attach.bone_name = _skeleton.get_bone_name(bone_idx)
	_gun_attach.bone_idx = bone_idx
	_skeleton.add_child(_gun_attach)

	_gun_root = Node3D.new()
	_gun_root.name = "AxeShotgunRoot"
	_gun_attach.add_child(_gun_root)

	var mat_steel: StandardMaterial3D = _make_metal(Color(0.16, 0.19, 0.24), 0.78, 0.34)
	var mat_dark: StandardMaterial3D = _make_metal(Color(0.10, 0.11, 0.14), 0.65, 0.45)
	var mat_brass: StandardMaterial3D = _make_metal(Color(0.76, 0.56, 0.22), 0.72, 0.35)
	var mat_plasma: StandardMaterial3D = _make_emissive(Color(1.0, 0.46, 0.08), Color(1.0, 0.48, 0.10), 3.0)

	# Heavy industrial shotgun receiver & reinforced stock (+Z back, -Z barrel forward)
	_add_mesh(_gun_root, _box(Vector3(0.11, 0.14, 0.36)), Vector3(0.0, 0.03, -0.06), mat_steel)
	_add_mesh(_gun_root, _box(Vector3(0.09, 0.12, 0.26)), Vector3(0.0, -0.01, 0.22), mat_dark)
	_add_mesh(_gun_root, _box(Vector3(0.075, 0.14, 0.07)), Vector3(0.0, -0.08, 0.06), mat_dark) # Grip

	# Oversized twin heavy shotgun barrels pointing straight forward along -Z
	for bx: float in [-0.032, 0.032]:
		var b_mesh: MeshInstance3D = _add_mesh(_gun_root, _cyl(0.028, 0.031, 0.64), Vector3(bx, 0.065, -0.46), mat_dark)
		b_mesh.rotation.x = PI * 0.5
	# Top ventilated heat shroud & amber glowing coil core
	_add_mesh(_gun_root, _box(Vector3(0.115, 0.035, 0.44)), Vector3(0.0, 0.11, -0.40), mat_brass)
	_add_mesh(_gun_root, _box(Vector3(0.122, 0.026, 0.26)), Vector3(0.0, 0.065, -0.28), mat_plasma)

	# Animated Pump-Action Forend Slide
	_pump_slide = _add_mesh(_gun_root, _box(Vector3(0.135, 0.085, 0.22)), Vector3(0.0, -0.005, -0.34), mat_brass)
	_pump_slide.name = "PumpForend"

	# Underslung Bearded Plasma Battle-Axe Blade (mounted under the heavy twin barrels!)
	_add_mesh(_gun_root, _box(Vector3(0.036, 0.24, 0.36)), Vector3(0.0, -0.15, -0.58), mat_steel)
	# Swept lower axe beard + glowing molten-orange plasma cutting edge!
	var beard: MeshInstance3D = _add_mesh(_gun_root, _box(Vector3(0.030, 0.18, 0.32)), Vector3(0.0, -0.27, -0.62), mat_steel)
	beard.rotation.x = 0.18
	var edge_front: MeshInstance3D = _add_mesh(_gun_root, _box(Vector3(0.018, 0.34, 0.065)), Vector3(0.0, -0.20, -0.78), mat_plasma)
	edge_front.rotation.x = -0.12
	var edge_bottom: MeshInstance3D = _add_mesh(_gun_root, _box(Vector3(0.018, 0.055, 0.34)), Vector3(0.0, -0.36, -0.62), mat_plasma)
	edge_bottom.rotation.x = 0.16

	# Exact twin-bore barrel muzzle tip marker
	_muzzle_tip = Marker3D.new()
	_muzzle_tip.name = "MuzzleTip"
	_muzzle_tip.position = Vector3(0.0, 0.065, -0.82)
	_gun_root.add_child(_muzzle_tip)

func _build_energy_shield(bone_idx: int) -> void:
	_shield_attach = BoneAttachment3D.new()
	_shield_attach.name = "VanguardEnergyShieldAttach"
	_shield_attach.bone_name = _skeleton.get_bone_name(bone_idx)
	_shield_attach.bone_idx = bone_idx
	_skeleton.add_child(_shield_attach)

	var mat_steel: StandardMaterial3D = _make_metal(Color(0.20, 0.24, 0.30), 0.78, 0.36)
	var mat_brass: StandardMaterial3D = _make_metal(Color(0.84, 0.62, 0.18), 0.72, 0.35)
	_shield_core_mat = _make_emissive(Color(0.18, 0.90, 1.0), Color(0.16, 0.88, 1.0), 2.4)

	# Armored Energy Shield Buckler Emitter strapped cleanly to Vanguard's left arm/fist (always visible!)
	_shield_gauntlet = Node3D.new()
	_shield_gauntlet.name = "ShieldGauntletEmitter"
	_shield_attach.add_child(_shield_gauntlet)
	_add_mesh(_shield_gauntlet, _box(Vector3(0.18, 0.32, 0.24)), Vector3(-0.06, 0.0, 0.04), mat_steel)
	_add_mesh(_shield_gauntlet, _box(Vector3(0.21, 0.22, 0.10)), Vector3(-0.08, 0.0, 0.12), mat_brass)
	_add_mesh(_shield_gauntlet, _cyl(0.085, 0.085, 0.06), Vector3(-0.10, 0.0, 0.15), _shield_core_mat)

	# Deployable Hard-Light Energy Shield Wall (projects from gauntlet when blocking or charging!)
	_shield_wall_pivot = Node3D.new()
	_shield_wall_pivot.name = "EnergyShieldWall"
	_shield_wall_pivot.visible = false
	_shield_attach.add_child(_shield_wall_pivot)

	_shield_panel_mat = StandardMaterial3D.new()
	_shield_panel_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shield_panel_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shield_panel_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shield_panel_mat.albedo_color = Color(0.16, 0.88, 1.0, 0.32)
	_shield_panel_mat.emission_enabled = true
	_shield_panel_mat.emission = Color(0.16, 0.88, 1.0)
	_shield_panel_mat.emission_energy_multiplier = 1.9

	_shield_frame_mat = _make_emissive(Color(0.22, 0.92, 1.0), Color(0.18, 0.90, 1.0), 2.8)

	# Main broad curved-look faceted hard-light riot barrier (center + angled wing panels)
	_add_mesh(_shield_wall_pivot, _box(Vector3(1.18, 1.48, 0.045)), Vector3(0.0, 0.0, 0.0), _shield_panel_mat)
	var wing_l: MeshInstance3D = _add_mesh(_shield_wall_pivot, _box(Vector3(0.38, 1.36, 0.045)), Vector3(-0.74, 0.0, 0.10), _shield_panel_mat)
	wing_l.rotation.y = 0.42
	var wing_r: MeshInstance3D = _add_mesh(_shield_wall_pivot, _box(Vector3(0.38, 1.36, 0.045)), Vector3(0.74, 0.0, 0.10), _shield_panel_mat)
	wing_r.rotation.y = -0.42

	# Glowing hard-light perimeter frame rails + geometric energy ribs + central Foundry crest
	_add_mesh(_shield_wall_pivot, _box(Vector3(1.22, 0.06, 0.07)), Vector3(0.0, 0.74, 0.0), _shield_frame_mat)
	_add_mesh(_shield_wall_pivot, _box(Vector3(1.22, 0.06, 0.07)), Vector3(0.0, -0.74, 0.0), _shield_frame_mat)
	_add_mesh(_shield_wall_pivot, _box(Vector3(0.06, 1.48, 0.07)), Vector3(-0.59, 0.0, 0.0), _shield_frame_mat)
	_add_mesh(_shield_wall_pivot, _box(Vector3(0.06, 1.48, 0.07)), Vector3(0.59, 0.0, 0.0), _shield_frame_mat)
	_add_mesh(_shield_wall_pivot, _box(Vector3(1.14, 0.032, 0.06)), Vector3(0.0, 0.24, 0.0), _shield_frame_mat)
	_add_mesh(_shield_wall_pivot, _box(Vector3(1.14, 0.032, 0.06)), Vector3(0.0, -0.24, 0.0), _shield_frame_mat)
	var crest: MeshInstance3D = _add_mesh(_shield_wall_pivot, _box(Vector3(0.24, 0.24, 0.075)), Vector3(0.0, 0.0, 0.0), _shield_frame_mat)
	crest.rotation.z = PI * 0.25

func _box(sz: Vector3) -> BoxMesh:
	var b: BoxMesh = BoxMesh.new()
	b.size = sz
	return b

func _cyl(top_r: float, bot_r: float, h: float) -> CylinderMesh:
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bot_r
	c.height = h
	c.radial_segments = 10
	return c

func _make_metal(col: Color, metal: float, rough: float) -> StandardMaterial3D:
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
	m.roughness = 0.22
	return m

func _add_mesh(parent: Node, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi
