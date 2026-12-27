class_name MovementGymBuilder
extends Node3D

const U := 0.025 # 40 Source-2 units = 1.0 meter

var _grid_tex: ImageTexture
var _pad_active: bool = false
var _pad_player: Node3D = null
var _emitter_cycle_timer: float = 0.0
var _emitter_windup_timer: float = 0.0
var _emitter_winding_up: bool = false
var _emitter_origin: Vector3 = Vector3.ZERO
var _emitter_charge_mesh: MeshInstance3D
var _emitter_pad_mat: StandardMaterial3D
var _emitter_core: Node3D

func _ready() -> void:
	_grid_tex = _create_grid_texture()
	_setup_atmosphere()
	_build_floor_and_bounds()
	_build_slide_ramps()
	_build_jump_and_dash_course()
	_build_wall_bounce_corridor()
	_build_firing_range_dummies()
	_build_parry_block_station()
	_place_zone_labels()

func _physics_process(delta: float) -> void:
	if not _pad_active or _pad_player == null or not is_instance_valid(_pad_player):
		_emitter_winding_up = false
		_emitter_windup_timer = 0.0
		if _emitter_charge_mesh != null:
			_emitter_charge_mesh.visible = false
		return

	if _emitter_winding_up:
		_emitter_windup_timer -= delta
		if _emitter_charge_mesh != null:
			_emitter_charge_mesh.visible = true
			var t := clampf(1.0 - (_emitter_windup_timer / 0.45), 0.0, 1.0)
			_emitter_charge_mesh.scale = Vector3.ONE * lerpf(0.25, 1.05, t)
		if _emitter_windup_timer <= 0.0:
			_emitter_winding_up = false
			if _emitter_charge_mesh != null:
				_emitter_charge_mesh.visible = false
			_fire_test_orb()
			_emitter_cycle_timer = 1.8
	else:
		_emitter_cycle_timer -= delta
		if _emitter_cycle_timer <= 0.0:
			_emitter_winding_up = true
			_emitter_windup_timer = 0.45

func _fire_test_orb() -> void:
	if _pad_player == null or not is_instance_valid(_pad_player):
		return
	var target := _pad_player.global_position + Vector3(0.0, 1.02, 0.0)
	var dir := (target - _emitter_origin).normalized()
	var orb := EnemyOrb.new()
	orb.setup(
		_emitter_origin + dir * 0.65,
		dir * (340.0 * U),
		24.0,
		Color(1.0, 0.72, 0.22),
		_emitter_core if _emitter_core != null else self,
		false
	)
	add_child(orb)
	VfxManager.spawn_burst(self, _emitter_origin + dir * 0.5, Color(1.0, 0.76, 0.25), 0.22, 0.85, 0.16)

func _setup_atmosphere() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.09, 0.11, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.60, 0.68)
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 34.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.light_color = Color(1.0, 0.97, 0.92)
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-32.0, -142.0, 0.0)
	fill.light_energy = 0.42
	fill.shadow_enabled = false
	fill.light_color = Color(0.56, 0.74, 0.96)
	add_child(fill)

func _create_grid_texture() -> ImageTexture:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var edge := (x < 3 or y < 3)
			var mid := (x == 64 or y == 64)
			var c := Color(0.24, 0.26, 0.30, 1.0)
			if edge:
				c = Color(0.40, 0.44, 0.50, 1.0)
			elif mid:
				c = Color(0.30, 0.33, 0.38, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func _make_mat(color: Color, grid_scale: float = 0.0, roughness: float = 0.78, emissive: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if grid_scale > 0.0 and _grid_tex != null:
		mat.albedo_texture = _grid_tex
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE * grid_scale
	if emissive:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.35
	return mat

func _add_box(parent: Node3D, center_u: Vector3, size_u: Vector3, color: Color, grid_scale: float = 0.45) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center_u * U

	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size_u * U
	mesh_inst.mesh = box
	mesh_inst.material_override = _make_mat(color, grid_scale)
	body.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size_u * U
	col.shape = shape
	body.add_child(col)

	parent.add_child(body)
	return body

func _add_wedge_ramp(parent: Node3D, base_center_u: Vector3, length_u: float, height_u: float, width_u: float, slope_down_dir_x: float, color: Color) -> StaticBody3D:
	# Smooth single-hull wedge descending along +X (if slope_down_dir_x > 0) with zero seam snags.
	var hx := (length_u * 0.5) * U
	var hy := height_u * U
	var hz := (width_u * 0.5) * U
	var dir_s := 1.0 if slope_down_dir_x >= 0.0 else -1.0

	var high_x := -hx * dir_s
	var low_x := hx * dir_s

	var p0 := Vector3(high_x, 0.0, -hz)
	var p1 := Vector3(low_x, 0.0, -hz)
	var p2 := Vector3(low_x, 0.0, hz)
	var p3 := Vector3(high_x, 0.0, hz)
	var t0 := Vector3(high_x, hy, -hz)
	var t3 := Vector3(high_x, hy, hz)

	var verts := PackedVector3Array([
		p0, p1, p2, p3,
		t0, t3
	])

	var convex := ConvexPolygonShape3D.new()
	convex.points = verts

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := [
		# Top sloped face
		[t0, p1, p2], [t0, p2, t3],
		# Back vertical wall
		[p0, p3, t3], [p0, t3, t0],
		# Bottom
		[p0, p2, p1], [p0, p3, p2],
		# -Z side
		[p0, t0, p1],
		# +Z side
		[p3, p2, t3],
	]
	for tri in faces:
		var a: Vector3 = tri[0]
		var b: Vector3 = tri[1]
		var c: Vector3 = tri[2]
		var n := (b - a).cross(c - a).normalized()
		st.set_normal(n)
		st.add_vertex(a)
		st.set_normal(n)
		st.add_vertex(b)
		st.set_normal(n)
		st.add_vertex(c)
	var mesh := st.commit()

	var body := StaticBody3D.new()
	body.position = base_center_u * U

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _make_mat(color, 0.40)
	body.add_child(mi)

	var col := CollisionShape3D.new()
	col.shape = convex
	body.add_child(col)

	parent.add_child(body)
	return body

func _add_label(pos_u: Vector3, txt: String, color: Color = Color(0.92, 0.96, 1.0), px_size: int = 44) -> void:
	var lbl := Label3D.new()
	lbl.position = pos_u * U
	lbl.text = txt
	lbl.modulate = color
	lbl.outline_modulate = Color(0.05, 0.07, 0.10, 0.95)
	lbl.outline_size = 9
	lbl.font_size = px_size
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(lbl)

func _build_floor_and_bounds() -> void:
	# Main floor 3800u x 3200u, top surface cleanly at y = 0
	_add_box(self, Vector3(0.0, -20.0, 0.0), Vector3(3800.0, 40.0, 3200.0), Color(0.75, 0.78, 0.84), 0.35)
	# Perimeter walls
	_add_box(self, Vector3(0.0, 260.0, -1620.0), Vector3(3880.0, 520.0, 40.0), Color(0.45, 0.49, 0.56), 0.25)
	_add_box(self, Vector3(0.0, 260.0, 1620.0), Vector3(3880.0, 520.0, 40.0), Color(0.45, 0.49, 0.56), 0.25)
	_add_box(self, Vector3(-1920.0, 260.0, 0.0), Vector3(40.0, 520.0, 3280.0), Color(0.45, 0.49, 0.56), 0.25)
	_add_box(self, Vector3(1920.0, 260.0, 0.0), Vector3(40.0, 520.0, 3280.0), Color(0.45, 0.49, 0.56), 0.25)

	# Spawn apron accent strip
	_add_box(self, Vector3(-1000.0, 1.0, 0.0), Vector3(260.0, 2.0, 260.0), Color(0.24, 0.62, 0.86), 0.0)

func _build_slide_ramps() -> void:
	# North wing (-Z): 4 angled wedge ramps from west high deck (+240u) descending toward +X
	var angles := [12.0, 20.0, 28.0, 38.0]
	var height_u := 240.0
	var ramp_width_u := 150.0
	var z_start := -1220.0
	var z_gap := 215.0

	# Elevated start deck on the west edge of the ramp lane
	_add_box(self, Vector3(-1240.0, height_u * 0.5, -895.0), Vector3(340.0, height_u, 920.0), Color(0.55, 0.60, 0.68), 0.40)

	# Return staircase / 44u step-up + smooth return ramp on north edge
	for step_i in range(5):
		var step_h := (step_i + 1) * 44.0
		_add_box(self, Vector3(-1450.0 + step_i * 68.0, step_h * 0.5, -1430.0), Vector3(68.0, step_h, 110.0), Color(0.48, 0.62, 0.72), 0.5)
	_add_label(Vector3(-1310.0, 265.0, -1430.0), "44u STEP RETURN", Color(0.68, 0.88, 1.0), 34)

	for i in range(angles.size()):
		var deg: float = angles[i]
		var run_u := height_u / tan(deg_to_rad(deg))
		var z_u := z_start + i * z_gap
		var center_x := -1070.0 + run_u * 0.5
		_add_wedge_ramp(self, Vector3(center_x, 0.0, z_u), run_u, height_u, ramp_width_u, 1.0, Color(0.32 + i * 0.06, 0.56, 0.74 - i * 0.06))
		# Match deck strip behind the wedge if needed
		_add_label(Vector3(-1070.0, height_u + 48.0, z_u), "%d° SLIDE RAMP" % int(deg), Color(0.38, 0.90, 1.0), 36)

	# Extended flat speedway apron after ramps to measure flat-ground slide decay
	_add_box(self, Vector3(360.0, 1.0, -895.0), Vector3(1300.0, 2.0, 920.0), Color(0.28, 0.33, 0.40), 0.45)

func _build_jump_and_dash_course() -> void:
	# South-West zone: Staggered vertical blocks (48u, 96u, 148u, 205u)
	var block_heights := [48.0, 96.0, 148.0, 205.0]
	for i in range(block_heights.size()):
		var h: float = block_heights[i]
		var bx := -1320.0 + i * 210.0
		var bz := 540.0
		_add_box(self, Vector3(bx, h * 0.5, bz), Vector3(145.0, h, 155.0), Color(0.62, 0.66, 0.72), 0.5)
		_add_label(Vector3(bx, h + 38.0, bz), "%du" % int(h), Color(0.95, 0.85, 0.45), 34)

	# Dash-Jump Gap Course: 90u Launch Deck + 260u / 420u / 580u Landing Pads
	var deck_h := 90.0
	var launch_x := -760.0
	var launch_len := 240.0
	_add_box(self, Vector3(launch_x, deck_h * 0.5, 930.0), Vector3(launch_len, deck_h, 240.0), Color(0.26, 0.66, 0.64), 0.45)
	_add_label(Vector3(launch_x, deck_h + 44.0, 930.0), "90u LAUNCH DECK\nDASH -> JUMP", Color(0.32, 0.96, 0.86), 34)

	var launch_edge_x := launch_x + launch_len * 0.5 # -640u
	var gaps: Array[float] = [260.0, 420.0, 580.0]
	var pad_z_offsets: Array[float] = [-190.0, 0.0, 190.0]
	for i in range(gaps.size()):
		var gap: float = gaps[i]
		var pad_len := 180.0
		var px := launch_edge_x + gap + pad_len * 0.5
		var pz: float = 930.0 + pad_z_offsets[i]
		_add_box(self, Vector3(px, deck_h * 0.5, pz), Vector3(pad_len, deck_h, 145.0), Color(0.28 + i * 0.14, 0.72 - i * 0.08, 0.50), 0.5)
		_add_label(Vector3(px, deck_h + 40.0, pz), "%du GAP" % int(gap), Color(1.0, 0.88, 0.35), 34)

func _build_wall_bounce_corridor() -> void:
	# Wall-Bounce Corridor (260u apart) + 160u and 300u Mantle Ledges
	var wall_len := 880.0
	var wall_h := 340.0
	var center_x := 820.0
	var z_left := 780.0
	var z_right := 1040.0 # 260u gap cleanly between inner faces!
	_add_box(self, Vector3(center_x, wall_h * 0.5, z_left - 20.0), Vector3(wall_len, wall_h, 40.0), Color(0.76, 0.54, 0.28), 0.35)
	_add_box(self, Vector3(center_x, wall_h * 0.5, z_right + 20.0), Vector3(wall_len, wall_h, 40.0), Color(0.76, 0.54, 0.28), 0.35)
	_add_label(Vector3(center_x - 220.0, 220.0, 910.0), "WALL-BOUNCE CORRIDOR\n(260u APART)", Color(1.0, 0.78, 0.32), 38)

	# 160u & 300u Mantle Ledges at end of corridor (0-Stamina Ledge Mantle targets)
	_add_box(self, Vector3(1440.0, 80.0, 740.0), Vector3(220.0, 160.0, 220.0), Color(0.45, 0.78, 0.48), 0.45)
	_add_label(Vector3(1440.0, 195.0, 740.0), "160u MANTLE LEDGE", Color(0.48, 0.96, 0.55), 34)

	_add_box(self, Vector3(1440.0, 150.0, 1080.0), Vector3(240.0, 300.0, 240.0), Color(0.42, 0.68, 0.84), 0.45)
	_add_label(Vector3(1440.0, 338.0, 1080.0), "300u HIGH MANTLE", Color(0.55, 0.90, 1.0), 34)

func _build_firing_range_dummies() -> void:
	# Floor range markers along +X
	_add_box(self, Vector3(750.0, 1.0, 0.0), Vector3(1100.0, 2.0, 480.0), Color(0.32, 0.36, 0.42), 0.45)

	var specs := [
		{"name": "CLOSE STATIC", "pos": Vector3(360.0, 0.0, -140.0), "hp": 220.0, "spd": 0.0, "amp": 0.0, "heavy": false},
		{"name": "MID STATIC", "pos": Vector3(720.0, 0.0, -160.0), "hp": 260.0, "spd": 0.0, "amp": 0.0, "heavy": false},
		{"name": "LONG STATIC", "pos": Vector3(1120.0, 0.0, -130.0), "hp": 260.0, "spd": 0.0, "amp": 0.0, "heavy": false},
		{"name": "STRAFE FAST", "pos": Vector3(540.0, 0.0, 40.0), "hp": 240.0, "spd": 210.0, "amp": 160.0, "heavy": false},
		{"name": "STRAFE WIDE", "pos": Vector3(920.0, 0.0, 20.0), "hp": 280.0, "spd": 250.0, "amp": 210.0, "heavy": false},
		{"name": "HEAVY TANK", "pos": Vector3(640.0, 0.0, 185.0), "hp": 600.0, "spd": 0.0, "amp": 0.0, "heavy": true},
	]
	for s in specs:
		var d := GymDummy.new()
		d.dummy_name = s["name"]
		d.max_health = s["hp"]
		d.patrol_speed_u = s["spd"]
		d.patrol_amplitude_u = s["amp"]
		d.patrol_axis = Vector3.BACK
		d.is_heavy = s["heavy"]
		d.position = (s["pos"] as Vector3) * U
		add_child(d)

func _build_parry_block_station() -> void:
	# Center-South Combat Station: PARRY / BLOCK TEST PAD + TEST EMITTER
	var pad_center := Vector3(-240.0, 0.0, 220.0) * U
	var emitter_pos := Vector3(140.0, 0.0, 220.0) * U
	_emitter_origin = emitter_pos + Vector3(0.0, 2.45, 0.0)

	# Glowing floor pad
	var pad_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(180.0, 3.0, 180.0) * U
	pad_mesh.mesh = box
	pad_mesh.position = pad_center + Vector3(0.0, 0.04, 0.0)
	_emitter_pad_mat = _make_mat(Color(0.95, 0.72, 0.18), 0.0, 0.55, true)
	pad_mesh.material_override = _emitter_pad_mat
	add_child(pad_mesh)

	var area := Area3D.new()
	area.position = pad_center + Vector3(0.0, 1.2, 0.0)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(180.0, 120.0, 180.0) * U
	col.shape = shape
	area.add_child(col)
	area.body_entered.connect(_on_parry_pad_entered)
	area.body_exited.connect(_on_parry_pad_exited)
	add_child(area)

	# TEST EMITTER Pedestal & Target Core (can be hit by deflected orbs!)
	var ped := _add_box(self, Vector3(140.0, 28.0, 220.0), Vector3(64.0, 56.0, 64.0), Color(0.24, 0.27, 0.34), 0.0)
	_emitter_core = ped

	var core_dummy := GymDummy.new()
	core_dummy.dummy_name = "TEST EMITTER"
	core_dummy.max_health = 320.0
	core_dummy.position = emitter_pos + Vector3(0.0, 56.0 * U, 0.0)
	add_child(core_dummy)
	_emitter_core = core_dummy

	_emitter_charge_mesh = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.45
	sph.height = 0.90
	_emitter_charge_mesh.mesh = sph
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(1.0, 0.80, 0.25)
	cmat.emission_enabled = true
	cmat.emission = Color(1.0, 0.72, 0.16)
	cmat.emission_energy_multiplier = 2.6
	_emitter_charge_mesh.material_override = cmat
	_emitter_charge_mesh.position = _emitter_origin
	_emitter_charge_mesh.visible = false
	add_child(_emitter_charge_mesh)

	_add_label(Vector3(-240.0, 96.0, 220.0), "PARRY / BLOCK TEST PAD\nTAP RMB = PARRY | HOLD RMB (TANK) = BLOCK", Color(1.0, 0.86, 0.28), 34)

func _on_parry_pad_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_pad_active = true
		_pad_player = body
		_emitter_cycle_timer = 0.45
		if _emitter_pad_mat != null:
			_emitter_pad_mat.albedo_color = Color(0.24, 0.95, 0.56)
			_emitter_pad_mat.emission = Color(0.24, 0.95, 0.56)

func _on_parry_pad_exited(body: Node3D) -> void:
	if body == _pad_player:
		_pad_active = false
		_pad_player = null
		_emitter_winding_up = false
		if _emitter_charge_mesh != null:
			_emitter_charge_mesh.visible = false
		if _emitter_pad_mat != null:
			_emitter_pad_mat.albedo_color = Color(0.95, 0.72, 0.18)
			_emitter_pad_mat.emission = Color(0.95, 0.72, 0.18)

func _place_zone_labels() -> void:
	_add_label(Vector3(-1000.0, 110.0, 0.0), "MOVEMENT GYM SPAWN\nF1 TANK | F2 DPS | F3 HEALER", Color(0.55, 0.92, 1.0), 40)
	_add_label(Vector3(640.0, 145.0, -240.0), "FIRING RANGE (HEADS = 1.5x CRIT)", Color(1.0, 0.76, 0.36), 40)
	_add_label(Vector3(-920.0, 150.0, 540.0), "VERTICAL STEPPING BLOCKS", Color(0.94, 0.86, 0.52), 36)
