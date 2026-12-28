class_name VfxManager
extends RefCounted

static func spawn_burst(parent: Node, pos: Vector3, color: Color, r0: float = 0.25, r1: float = 1.6, life: float = 0.22) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	mi.mesh = sphere

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(color.r, color.g, color.b, 0.82)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.8
	mi.material_override = mat
	mi.position = pos
	mi.scale = Vector3.ONE * r0
	parent.add_child(mi)

	var tw: Tween = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * r1, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(mi.queue_free)

static func spawn_tracer(parent: Node, from_pos: Vector3, to_pos: Vector3, color: Color, width: float = 0.06, life: float = 0.09) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var diff: Vector3 = to_pos - from_pos
	var dist: float = diff.length()
	if dist < 0.05:
		return

	var mi: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(width, width, dist)
	mi.mesh = box

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.2
	mi.material_override = mat
	mi.position = (from_pos + to_pos) * 0.5
	parent.add_child(mi)
	var up_vec: Vector3 = Vector3.UP if absf(diff.normalized().y) < 0.98 else Vector3.FORWARD
	mi.look_at(to_pos, up_vec)

	var tw: Tween = parent.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, life)
	tw.tween_callback(mi.queue_free)

static func spawn_cone_arc(parent: Node, origin: Vector3, forward: Vector3, radius: float, arc_deg: float, color: Color, life: float = 0.22) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var fwd: Vector3 = Vector3(forward.x, 0.0, forward.z).normalized()
	if fwd.length_squared() < 0.01:
		fwd = Vector3.FORWARD
	var half_rad: float = deg_to_rad(arc_deg * 0.5)
	var left_dir: Vector3 = fwd.rotated(Vector3.UP, half_rad)
	var right_dir: Vector3 = fwd.rotated(Vector3.UP, -half_rad)
	spawn_tracer(parent, origin, origin + left_dir * radius, color, 0.09, life)
	spawn_tracer(parent, origin, origin + right_dir * radius, color, 0.09, life)
	spawn_tracer(parent, origin + left_dir * radius, origin + fwd * radius, color, 0.11, life)
	spawn_tracer(parent, origin + fwd * radius, origin + right_dir * radius, color, 0.11, life)
	spawn_burst(parent, origin + fwd * (radius * 0.5), color, 0.35, radius * 0.55, life)

static func spawn_popup(parent: Node, pos: Vector3, text: String, color: Color) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var lbl: Label3D = Label3D.new()
	lbl.text = text
	lbl.modulate = color
	lbl.outline_modulate = Color(0.05, 0.07, 0.11, 0.95)
	lbl.outline_size = 8
	lbl.font_size = 38
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = pos
	parent.add_child(lbl)

	var tw: Tween = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", pos.y + 1.15, 0.72).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.72).set_delay(0.20)
	tw.chain().tween_callback(lbl.queue_free)

static func spawn_dart_tracer(parent: Node, from_pos: Vector3, to_pos: Vector3, color: Color, life: float = 0.12) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var diff: Vector3 = to_pos - from_pos
	var dist: float = diff.length()
	if dist < 0.08:
		return
	var mid: Vector3 = (from_pos + to_pos) * 0.5
	var up_vec: Vector3 = Vector3.UP if absf(diff.normalized().y) < 0.98 else Vector3.FORWARD

	# Crisp white-hot inner needle core
	var core: MeshInstance3D = MeshInstance3D.new()
	var cbox: BoxMesh = BoxMesh.new()
	cbox.size = Vector3(0.022, 0.022, dist)
	core.mesh = cbox
	var cmat: StandardMaterial3D = StandardMaterial3D.new()
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = Color(0.88, 0.98, 1.0, 0.95)
	cmat.emission_enabled = true
	cmat.emission = Color(0.75, 0.96, 1.0)
	cmat.emission_energy_multiplier = 3.2
	core.material_override = cmat
	core.position = mid
	parent.add_child(core)
	core.look_at(to_pos, up_vec)

	# Glowing colored dart slipstream ribbon
	var halo: MeshInstance3D = MeshInstance3D.new()
	var hbox: BoxMesh = BoxMesh.new()
	hbox.size = Vector3(0.062, 0.062, dist)
	halo.mesh = hbox
	var hmat: StandardMaterial3D = StandardMaterial3D.new()
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.albedo_color = Color(color.r, color.g, color.b, 0.55)
	hmat.emission_enabled = true
	hmat.emission = color
	hmat.emission_energy_multiplier = 2.4
	halo.material_override = hmat
	halo.position = mid
	parent.add_child(halo)
	halo.look_at(to_pos, up_vec)

	var tw: Tween = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(cmat, "albedo_color:a", 0.0, life)
	tw.tween_property(hmat, "albedo_color:a", 0.0, life * 1.15)
	tw.tween_property(halo, "scale:x", 0.25, life)
	tw.tween_property(halo, "scale:y", 0.25, life)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(core): core.queue_free()
		if is_instance_valid(halo): halo.queue_free()
	)

static func spawn_muzzle_flash(parent: Node, pos: Vector3, dir: Vector3, color: Color, scale_mult: float = 1.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var norm_d: Vector3 = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	spawn_burst(parent, pos, color, 0.08 * scale_mult, 0.34 * scale_mult, 0.075)
	spawn_tracer(parent, pos, pos + norm_d * (0.45 * scale_mult), Color(0.95, 0.98, 1.0).lerp(color, 0.45), 0.045 * scale_mult, 0.06)

static func spawn_air_dash_fx(parent: Node, pos: Vector3, dash_dir: Vector3, color: Color) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var d: Vector3 = dash_dir.normalized() if dash_dir.length_squared() > 0.001 else Vector3.FORWARD
	var up_vec: Vector3 = Vector3.UP if absf(d.y) < 0.96 else Vector3.RIGHT
	var right_v: Vector3 = d.cross(up_vec).normalized()
	var true_up: Vector3 = right_v.cross(d).normalized()

	# Crisp expanding air-burst ring behind the dashing hero
	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.38
	torus.outer_radius = 0.46
	torus.rings = 16
	torus.ring_segments = 8
	ring.mesh = torus
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	rmat.emission_enabled = true
	rmat.emission = color
	rmat.emission_energy_multiplier = 2.4
	ring.material_override = rmat
	ring.position = pos - d * 0.25
	parent.add_child(ring)
	ring.look_at(ring.position + d, up_vec)
	ring.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	ring.scale = Vector3.ONE * 0.55

	var tw: Tween = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3.ONE * 2.15, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(ring, "position", pos - d * 1.15, 0.22)
	tw.tween_property(rmat, "albedo_color:a", 0.0, 0.22)
	tw.chain().tween_callback(ring.queue_free)

	# 4 sleek directional wind slipstreams trailing opposite to dash direction
	var offsets: Array[Vector3] = [
		right_v * 0.42 + true_up * 0.28,
		-right_v * 0.42 + true_up * 0.28,
		right_v * 0.34 - true_up * 0.30,
		-right_v * 0.34 - true_up * 0.30,
	]
	for off: Vector3 in offsets:
		var p0: Vector3 = pos + off
		var p1: Vector3 = p0 - d * 2.4
		spawn_tracer(parent, p0, p1, Color(0.82, 0.96, 1.0).lerp(color, 0.55), 0.038, 0.18)

static func spawn_purple_gas_puff(parent: Node, pos: Vector3, drift_vel: Vector3 = Vector3(0.0, 0.6, 0.0), r0: float = 0.16, r1: float = 0.72, life: float = 0.34) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	sph.radial_segments = 10
	sph.rings = 6
	mi.mesh = sph

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.56, 0.16, 0.94, 0.58)
	mat.emission_enabled = true
	mat.emission = Color(0.68, 0.22, 1.0)
	mat.emission_energy_multiplier = 1.9
	mi.material_override = mat
	mi.position = pos
	mi.scale = Vector3.ONE * r0
	parent.add_child(mi)

	var tw: Tween = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "position", pos + drift_vel * life, life).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "scale", Vector3.ONE * r1, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(mi.queue_free)

static func spawn_shotgun_blast_fx(parent: Node, pos: Vector3, dir: Vector3, color: Color) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var d: Vector3 = dir.normalized() if dir.length_squared() > 0.001 else Vector3.FORWARD
	var up_vec: Vector3 = Vector3.UP if absf(d.y) < 0.96 else Vector3.RIGHT

	# Explosive fiery muzzle flash + expanding concussive shockwave ring
	spawn_burst(parent, pos + d * 0.12, Color(1.0, 0.90, 0.65), 0.16, 0.62, 0.09)
	spawn_burst(parent, pos + d * 0.24, color, 0.20, 0.85, 0.14)

	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.18
	torus.outer_radius = 0.26
	torus.rings = 16
	torus.ring_segments = 8
	ring.mesh = torus
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(1.0, 0.66, 0.22, 0.92)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.56, 0.14)
	rmat.emission_energy_multiplier = 3.0
	ring.material_override = rmat
	ring.position = pos + d * 0.22
	parent.add_child(ring)
	ring.look_at(ring.position + d, up_vec)
	ring.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	ring.scale = Vector3.ONE * 0.45

	var tw: Tween = parent.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3.ONE * 2.1, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(ring, "position", pos + d * 0.95, 0.14)
	tw.tween_property(rmat, "albedo_color:a", 0.0, 0.14)
	tw.chain().tween_callback(ring.queue_free)
