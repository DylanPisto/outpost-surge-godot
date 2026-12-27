class_name FoundryMapHud
extends CanvasLayer
## Live Cyberpunk Foundry Slay-the-Spire Route Map overlay + compact top-right run tracker.
## Press [M] during a Foundry run to expand/collapse the full branching route map.

var _graph: FoundryRouteGraph = null
var _current_id: int = 0
var _visited_ids: Array[int] = []
var _room_cleared: bool = false
var _active_boons: Array[String] = []
var _status_line: String = ""
var _run_scrap: int = 0
var _run_active: bool = false
var _expanded: bool = false

var _canvas: Control = null

func _ready() -> void:
	layer = 18
	_canvas = _MapCanvas.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_meta("hud_owner", self)
	add_child(_canvas)
	visible = false

func set_run_state(
	active: bool,
	graph: FoundryRouteGraph,
	current_id: int,
	visited_ids: Array[int],
	room_cleared: bool,
	boons: Array[String],
	status_line: String,
	scrap: int = 0
) -> void:
	_run_active = active
	_graph = graph
	_current_id = current_id
	_visited_ids = visited_ids.duplicate()
	_room_cleared = room_cleared
	_active_boons = boons.duplicate()
	_status_line = status_line
	_run_scrap = scrap
	visible = active
	if not active:
		_expanded = false
	if _canvas != null:
		_canvas.queue_redraw()

func toggle_map() -> void:
	if not _run_active:
		return
	_expanded = not _expanded
	if _canvas != null:
		_canvas.queue_redraw()

func set_expanded(val: bool) -> void:
	if not _run_active:
		return
	_expanded = val
	if _canvas != null:
		_canvas.queue_redraw()

func is_expanded() -> bool:
	return _expanded

class _MapCanvas extends Control:
	func _draw() -> void:
		var owner_hud: FoundryMapHud = get_meta("hud_owner") as FoundryMapHud
		if owner_hud == null or not owner_hud._run_active or owner_hud._graph == null:
			return
		var g: FoundryRouteGraph = owner_hud._graph
		var vp: Vector2 = get_viewport_rect().size
		var font: Font = ThemeDB.fallback_font
		var cur_nd: Dictionary = g.get_node_data(owner_hud._current_id)
		var cur_fl: int = int(cur_nd.get("floor", 0))
		var cur_type: int = int(cur_nd.get("type", 0))

		# Always show compact Cyberpunk Foundry run tracker in top-right
		var card_w: float = 365.0
		var card_h: float = 112.0 + float(mini(owner_hud._active_boons.size(), 5)) * 16.0
		var card_pos: Vector2 = Vector2(vp.x - card_w - 18.0, 18.0)
		draw_rect(Rect2(card_pos, Vector2(card_w, card_h)), Color(0.05, 0.08, 0.12, 0.84), true)
		draw_rect(Rect2(card_pos, Vector2(card_w, card_h)), Color(0.14, 0.86, 1.0, 0.78), false, 2.0)
		draw_rect(Rect2(card_pos, Vector2(card_w, 4.0)), Color(1.0, 0.56, 0.14, 0.95), true)

		draw_string(font, card_pos + Vector2(12.0, 24.0), "ELECTRIC FOUNDRY  ·  FLOOR %d / %d" % [cur_fl + 1, FoundryRouteGraph.TOTAL_FLOORS], HORIZONTAL_ALIGNMENT_LEFT, card_w - 24.0, 14, Color(0.32, 0.94, 1.0))
		draw_string(font, card_pos + Vector2(12.0, 44.0), str(cur_nd.get("subtitle", "")), HORIZONTAL_ALIGNMENT_LEFT, card_w - 24.0, 13, FoundryRouteGraph.type_color(cur_type))
		draw_string(font, card_pos + Vector2(12.0, 62.0), owner_hud._status_line, HORIZONTAL_ALIGNMENT_LEFT, card_w - 24.0, 12, Color(0.95, 0.86, 0.62))
		draw_string(font, card_pos + Vector2(12.0, 80.0), "SCRAP: %d   ·   SEED #%d" % [owner_hud._run_scrap, g.run_seed], HORIZONTAL_ALIGNMENT_LEFT, card_w - 24.0, 12, Color(0.98, 0.54, 1.0))
		draw_string(font, card_pos + Vector2(12.0, 96.0), "[M] ROUTE MAP  ·  [BACKSPACE] EXIT TO GYM", HORIZONTAL_ALIGNMENT_LEFT, card_w - 24.0, 11, Color(0.68, 0.78, 0.86))

		var by: float = 114.0
		for i: int in range(mini(owner_hud._active_boons.size(), 5)):
			draw_string(font, card_pos + Vector2(14.0, by), "+ " + owner_hud._active_boons[i], HORIZONTAL_ALIGNMENT_LEFT, card_w - 28.0, 11, Color(0.45, 0.98, 0.68))
			by += 16.0

		# Mini vertical lane strip directly under tracker when collapsed
		if not owner_hud._expanded:
			_draw_dag(g, owner_hud, Rect2(vp.x - 178.0, card_pos.y + card_h + 10.0, 160.0, 215.0), false, font)
			return

		# Full Slay-the-Spire Procedural Route Map overlay ([M])
		var panel_w: float = minf(660.0, vp.x - 60.0)
		var panel_h: float = minf(540.0, vp.y - 80.0)
		var panel_rect: Rect2 = Rect2((vp.x - panel_w) * 0.5, (vp.y - panel_h) * 0.5, panel_w, panel_h)
		draw_rect(panel_rect, Color(0.04, 0.06, 0.10, 0.92), true)
		draw_rect(panel_rect, Color(0.14, 0.88, 1.0, 0.90), false, 2.5)
		draw_string(font, panel_rect.position + Vector2(20.0, 30.0), "THE ELECTRIC TALLOW FOUNDRY — ROUTE MAP (SEED #%d · SCRAP: %d)" % [g.run_seed, owner_hud._run_scrap], HORIZONTAL_ALIGNMENT_LEFT, panel_w - 40.0, 15, Color(0.32, 0.95, 1.0))
		draw_string(font, panel_rect.position + Vector2(20.0, 50.0), "Clear lanes to earn Scrap, visit Safe Area Shops, and route to Candle-Weaver  ·  [M] close", HORIZONTAL_ALIGNMENT_LEFT, panel_w - 40.0, 12, Color(0.80, 0.86, 0.92))

		var dag_rect: Rect2 = Rect2(panel_rect.position + Vector2(36.0, 68.0), Vector2(panel_w - 72.0, panel_h - 116.0))
		_draw_dag(g, owner_hud, dag_rect, true, font)

		# Legend bar at bottom
		var leg_y: float = panel_rect.position.y + panel_h - 20.0
		var legend_types: Array[int] = [
			FoundryRouteGraph.NodeType.COMBAT,
			FoundryRouteGraph.NodeType.PARKOUR,
			FoundryRouteGraph.NodeType.ELITE,
			FoundryRouteGraph.NodeType.SHOP,
			FoundryRouteGraph.NodeType.REST,
			FoundryRouteGraph.NodeType.TREASURE,
			FoundryRouteGraph.NodeType.BOSS,
		]
		var lx: float = panel_rect.position.x + 18.0
		for lt: int in legend_types:
			var col: Color = FoundryRouteGraph.type_color(lt)
			draw_circle(Vector2(lx + 5.0, leg_y - 4.0), 5.0, col)
			draw_string(font, Vector2(lx + 14.0, leg_y), FoundryRouteGraph.type_label(lt), HORIZONTAL_ALIGNMENT_LEFT, 76.0, 10, col)
			lx += 88.0

	func _draw_dag(g: FoundryRouteGraph, owner_hud: FoundryMapHud, area: Rect2, detailed: bool, font: Font) -> void:
		if not detailed:
			draw_rect(area, Color(0.04, 0.07, 0.11, 0.72), true)
			draw_rect(area, Color(0.14, 0.72, 0.90, 0.55), false, 1.5)

		var pos_map: Dictionary = {}
		var pad_x: float = 42.0 if detailed else 24.0
		var pad_y: float = 26.0 if detailed else 18.0
		var usable_w: float = maxf(20.0, area.size.x - pad_x * 2.0)
		var usable_h: float = maxf(20.0, area.size.y - pad_y * 2.0)

		for fl: int in range(FoundryRouteGraph.TOTAL_FLOORS):
			# Slay the Spire layout: Start at bottom (fl=0), Boss at top (fl=6)
			var frac_y: float = 1.0 - float(fl) / float(FoundryRouteGraph.TOTAL_FLOORS - 1)
			var y: float = area.position.y + pad_y + frac_y * usable_h
			if detailed:
				draw_string(font, Vector2(area.position.x - 24.0, y + 4.0), "F%d" % (fl + 1), HORIZONTAL_ALIGNMENT_LEFT, 24.0, 11, Color(0.50, 0.62, 0.72))
			for nid_v: Variant in (g.floors[fl] as Array):
				var nid: int = int(nid_v)
				var nd: Dictionary = g.get_node_data(nid)
				var col_idx: int = int(nd["col"])
				var frac_x: float = float(col_idx) / float(FoundryRouteGraph.NUM_COLS - 1)
				var x: float = area.position.x + pad_x + frac_x * usable_w
				pos_map[nid] = Vector2(x, y)

		var next_choices: Array[int] = g.get_exits(owner_hud._current_id)

		# Draw connecting route edges
		for nid_v: Variant in g.nodes.keys():
			var nid: int = int(nid_v)
			var p_from: Vector2 = pos_map[nid] as Vector2
			var from_vis: bool = nid in owner_hud._visited_ids
			for eid: int in g.get_exits(nid):
				var p_to: Vector2 = pos_map[eid] as Vector2
				var is_taken: bool = from_vis and (eid in owner_hud._visited_ids)
				var is_avail: bool = (nid == owner_hud._current_id) and (eid in next_choices)
				var line_col: Color = Color(0.32, 0.42, 0.52, 0.45)
				var width: float = 1.6
				if is_taken:
					line_col = Color(0.18, 0.94, 1.0, 0.95)
					width = 3.0 if detailed else 2.2
				elif is_avail:
					line_col = Color(1.0, 0.78, 0.22, 0.95) if owner_hud._room_cleared else Color(0.55, 0.75, 0.92, 0.72)
					width = 2.6 if detailed else 2.0
				draw_line(p_from, p_to, line_col, width, true)

		# Draw nodes
		var r_base: float = 17.0 if detailed else 7.5
		for nid_v: Variant in g.nodes.keys():
			var nid: int = int(nid_v)
			var nd: Dictionary = g.get_node_data(nid)
			var ntype: int = int(nd["type"])
			var p: Vector2 = pos_map[nid] as Vector2
			var col: Color = FoundryRouteGraph.type_color(ntype)
			var is_cur: bool = (nid == owner_hud._current_id)
			var is_vis: bool = (nid in owner_hud._visited_ids)
			var is_next: bool = (nid in next_choices)
			var rad: float = r_base * (1.28 if ntype == FoundryRouteGraph.NodeType.BOSS else 1.0)

			var fill_col: Color = col * (1.0 if (is_cur or is_next or is_vis) else 0.45)
			fill_col.a = 0.95 if (is_cur or is_next) else (0.80 if is_vis else 0.55)
			draw_circle(p, rad, Color(0.06, 0.09, 0.14, 0.95))
			draw_circle(p, rad - 2.0, fill_col)
			if is_cur:
				draw_arc(p, rad + 4.0, 0.0, TAU, 28, Color(0.16, 0.96, 1.0, 1.0), 2.5 if detailed else 1.8)
			elif is_next and owner_hud._room_cleared:
				draw_arc(p, rad + 3.0, 0.0, TAU, 24, Color(1.0, 0.86, 0.28, 0.95), 2.0 if detailed else 1.4)

			if detailed:
				var tag: String = FoundryRouteGraph.type_short(ntype)
				draw_string(font, p + Vector2(-14.0, 4.0), tag, HORIZONTAL_ALIGNMENT_CENTER, 28.0, 10, Color(0.04, 0.06, 0.09))
				if is_next:
					var side_lbl: String = "NEXT: " + FoundryRouteGraph.type_label(ntype)
					draw_string(font, p + Vector2(-50.0, -rad - 6.0), side_lbl, HORIZONTAL_ALIGNMENT_CENTER, 100.0, 10, Color(1.0, 0.90, 0.45))
