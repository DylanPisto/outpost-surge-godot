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
