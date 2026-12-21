extends CanvasLayer

const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")

var match_ref: Node
var root: Control
var health_label: Label
var ammo_label: Label
var score_label: Label
var timer_label: Label
var ability_label: Label
var feed_label: Label
var status_label: Label
var toast_label: Label
var respawn_label: Label
var fps_label: Label
var hit_label: Label
var hurt: ColorRect
var health_bar: ColorRect
var ult_bar: ColorRect
var scoreboard: Label
var pause_panel: PanelContainer
var result_panel: PanelContainer
var grain: ColorRect
var crosshair: Control
var cross_arms: Array[ColorRect] = []
var hurt_chevron: Polygon2D
var font_body: Font
var font_title: Font

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	font_body = load("res://assets/fonts/SpecialElite-Regular.ttf")
	font_title = load("res://assets/fonts/Rye-Regular.ttf")
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build()


func _build() -> void:
	hurt = ColorRect.new()
	hurt.color = Color(0.28, 0.02, 0.02, 0.0)
	hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hurt)

	grain = ColorRect.new()
	grain.set_anchors_preset(Control.PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grain_mat := ShaderMaterial.new()
	grain_mat.shader = load("res://shaders/grain.gdshader")
	grain.material = grain_mat
	root.add_child(grain)

	crosshair = Control.new()
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(crosshair)
	_cross_arm(Vector2(-15, -2), Vector2(10, 4), Color(0.05, 0.05, 0.05, 0.85), false)
	_cross_arm(Vector2(5, -2), Vector2(10, 4), Color(0.05, 0.05, 0.05, 0.85), false)
	_cross_arm(Vector2(-2, -15), Vector2(4, 10), Color(0.05, 0.05, 0.05, 0.85), false)
	_cross_arm(Vector2(-2, 5), Vector2(4, 10), Color(0.05, 0.05, 0.05, 0.85), false)
	_cross_arm(Vector2(-14, -1), Vector2(8, 2), Color(0.96, 0.94, 0.88, 0.95), true)
	_cross_arm(Vector2(6, -1), Vector2(8, 2), Color(0.96, 0.94, 0.88, 0.95), true)
	_cross_arm(Vector2(-1, -14), Vector2(2, 8), Color(0.96, 0.94, 0.88, 0.95), true)
	_cross_arm(Vector2(-1, 6), Vector2(2, 8), Color(0.96, 0.94, 0.88, 0.95), true)

	hurt_chevron = Polygon2D.new()
	hurt_chevron.polygon = PackedVector2Array([
		Vector2(0, -22),
		Vector2(18, 12),
		Vector2(8, 12),
		Vector2(0, -6),
		Vector2(-8, 12),
		Vector2(-18, 12),
	])
	hurt_chevron.color = Color(0.78, 0.12, 0.1, 0.0)
	hurt_chevron.z_index = 2
	root.add_child(hurt_chevron)

	hit_label = _label("", 20, Vector2(0.5, 0.56), true)
	_plate(Vector2(0.03, 0.84), Vector2(0.24, 0.96))
	_plate(Vector2(0.78, 0.84), Vector2(0.97, 0.96))
	_plate(Vector2(0.025, 0.68), Vector2(0.28, 0.83))
	health_label = _label("200", 34, Vector2(0.045, 0.88), false)
	ammo_label = _label("32", 34, Vector2(0.9, 0.88), false)
	score_label = _label("", 26, Vector2(0.5, 0.035), true)
	timer_label = _label("", 16, Vector2(0.5, 0.075), true)
	ability_label = _label("", 16, Vector2(0.04, 0.74), false)
	feed_label = _label("", 15, Vector2(0.7, 0.1), false)
	status_label = _label("", 15, Vector2(0.035, 0.03), false)
	toast_label = _label("", 28, Vector2(0.5, 0.18), true)
	respawn_label = _label("", 28, Vector2(0.5, 0.46), true)
	fps_label = _label("", 14, Vector2(0.9, 0.02), false)
	scoreboard = _label("", 18, Vector2(0.5, 0.24), true)
	scoreboard.visible = false

	health_bar = _bar(Vector2(0.04, 0.93), Vector2(0.22, 0.945), Color(0.86, 0.82, 0.72))
	ult_bar = _bar(Vector2(0.4, 0.93), Vector2(0.6, 0.948), Color(0.55, 0.14, 0.12))

	pause_panel = _panel()
	pause_panel.visible = false
	var pause_col := VBoxContainer.new()
	pause_col.add_theme_constant_override("separation", 8)
	pause_panel.add_child(pause_col)
	var pause_title := Label.new()
	pause_title.text = "INTERMISSION"
	_style_label(pause_title, 32, true)
	pause_title.add_theme_color_override("font_color", Color(0.06, 0.06, 0.06))
	pause_col.add_child(pause_title)
	pause_col.add_child(_button("RESUME", func(): match_ref.resume_from_pause()))
	pause_col.add_child(_button("SETTINGS", func(): _open_settings()))
	pause_col.add_child(_button("LEAVE THE FRAME", func(): match_ref.leave_to_menu()))

	result_panel = _panel()
	result_panel.visible = false


func _plate(from: Vector2, to: Vector2) -> void:
	var plate := ColorRect.new()
	plate.color = Color(0.04, 0.04, 0.04, 0.55)
	plate.anchor_left = from.x
	plate.anchor_top = from.y
	plate.anchor_right = to.x
	plate.anchor_bottom = to.y
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(plate)


func _cross_arm(pos: Vector2, size: Vector2, color: Color, lit: bool) -> void:
	var arm := ColorRect.new()
	arm.color = color
	arm.position = pos
	arm.size = size
	arm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arm.set_meta("lit", lit)
	crosshair.add_child(arm)
	cross_arms.append(arm)


func _bar(from: Vector2, to: Vector2, color: Color) -> ColorRect:
	var track := ColorRect.new()
	track.color = Color(0.05, 0.05, 0.05, 0.55)
	track.anchor_left = from.x
	track.anchor_top = from.y
	track.anchor_right = to.x
	track.anchor_bottom = to.y
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(track)
	var fill := ColorRect.new()
	fill.color = color
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(fill)
	return fill


func _process(_delta: float) -> void:
	if match_ref == null:
		return
	grain.visible = Settings.film_grain
	fps_label.visible = Settings.show_fps
	if Settings.show_fps:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	status_label.text = match_ref.status_text
	feed_label.text = "\n".join(match_ref.kill_feed)
	toast_label.text = match_ref.toast_text if match_ref.toast_left > 0.0 else ""
	hurt.color.a = 0.16 if match_ref.hurt_marker > 0.0 else 0.0
	var head_confirm: bool = match_ref.hit_marker > 0.0 and match_ref.hit_was_head
	hit_label.text = "HEADLINE" if head_confirm else ("HIT" if match_ref.hit_marker > 0.0 else "")
	hit_label.add_theme_color_override("font_color", Color(0.92, 0.22, 0.16) if head_confirm else Color(0.97, 0.94, 0.86))
	_paint_crosshair(head_confirm)
	var mins := int(match_ref.elapsed) / 60
	var secs := int(match_ref.elapsed) % 60
	timer_label.text = "%d:%02d" % [mins, secs]

	var player = match_ref.local_player
	if player == null:
		hurt_chevron.color = Color(0.78, 0.12, 0.1, 0.0)
		return
	_place_hurt_chevron(player)
	health_label.text = "%d" % int(player.health)
	var reload_note := "  REELING" if player.reloading > 0.0 else ""
	ammo_label.text = "%d%s" % [player.ammo, reload_note]
	ability_label.text = _ability_text(player)
	score_label.text = _score_text()
	health_bar.anchor_right = clampf(player.health / max(player.MAX_HEALTH, 1.0), 0.0, 1.0)
	ult_bar.anchor_right = clampf(player.ult_charge / 100.0, 0.02, 1.0)
	var wait: float = match_ref.respawn_left(player)
	if not player.alive and wait > 0.0:
		respawn_label.text = "BACK IN %.1f" % wait
	elif match_ref.waiting_for_peer:
		respawn_label.text = match_ref.status_text
	else:
		respawn_label.text = ""
	scoreboard.visible = Input.is_action_pressed("scoreboard") and not match_ref.paused_match
	if scoreboard.visible:
		scoreboard.text = _board_text()


func show_intro(text: String) -> void:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.9, 0.87, 0.78, 0.94)
	style.border_color = Color(0.05, 0.05, 0.05)
	style.set_border_width_all(2)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	_style_label(label, 22, true)
	label.add_theme_color_override("font_color", Color(0.06, 0.06, 0.06))
	card.add_child(label)
	root.add_child(card)
	_center(card)
	var tween := create_tween()
	tween.tween_interval(1.5)
	tween.tween_property(card, "modulate:a", 0.0, 0.35)
	tween.tween_callback(card.queue_free)


func set_paused(paused: bool) -> void:
	pause_panel.visible = paused
	root.mouse_filter = Control.MOUSE_FILTER_STOP if paused else Control.MOUSE_FILTER_IGNORE


func show_result(winner: String) -> void:
	result_panel.visible = true
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	for child in result_panel.get_children():
		child.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	result_panel.add_child(col)
	var title := Label.new()
	var won: bool = match_ref.local_player != null and (winner == match_ref.local_player.display_name or (match_ref.local_player.team == 0 and winner == "INK") or (match_ref.local_player.team == 1 and winner == "REEL"))
	title.text = "THAT'S A WRAP" if won else "CUT FROM THE REEL"
	_style_label(title, 34, true)
	title.add_theme_color_override("font_color", Color(0.06, 0.06, 0.06))
	col.add_child(title)
	var line := Label.new()
	line.text = "%s TAKES THE REEL" % winner
	_style_label(line, 20, false)
	line.add_theme_color_override("font_color", Color(0.06, 0.06, 0.06))
	col.add_child(line)
	var stats := Label.new()
	if match_ref.local_player != null:
		stats.text = "%d ELIMINATIONS    %d TIMES CUT" % [match_ref.local_player.kills, match_ref.local_player.deaths]
	_style_label(stats, 16, false)
	stats.add_theme_color_override("font_color", Color(0.06, 0.06, 0.06))
	col.add_child(stats)
	col.add_child(_button("RETURN TO MENU", func(): match_ref.leave_to_menu()))
	_center(result_panel)


func _open_settings() -> void:
	var panel: PanelContainer = SettingsPanel.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	root.add_child(panel)
	panel.closed.connect(panel.queue_free)
	call_deferred("_center", panel)


func _ability_text(player: Node) -> String:
	var kit: Dictionary = player.kit
	return "Q  %s   %s\nE  %s   %s\nSHIFT  %s   %s\nF  %s   %s" % [
		str(kit.q).to_upper(), _cd(player.cd_q),
		str(kit.e).to_upper(), _cd(player.cd_e) if player.cooked_left <= 0.0 else "ON",
		str(kit.shift).to_upper(), _cd(player.cd_shift) if player.getaway_left <= 0.0 else "ON",
		str(kit.ult).to_upper(), "READY" if player.ult_charge >= 100.0 else "%d%%" % int(player.ult_charge),
	]


func _cd(value: float) -> String:
	return "READY" if value <= 0.0 else "%.1f" % value


func _score_text() -> String:
	if match_ref.practice:
		return "PRACTICE"
	if Game.mode == Game.Mode.TEAM:
		return "%d    HOLD THE SQUARE    %d" % [match_ref.team_scores[0], match_ref.team_scores[1]]
	var best_other := 0
	var mine := 0
	if match_ref.local_player != null:
		mine = match_ref.local_player.kills
	for fighter in match_ref.fighters:
		if fighter != match_ref.local_player:
			best_other = max(best_other, fighter.kills)
	return "%d    FIRST TO %d    %d" % [mine, match_ref.score_to_win, best_other]


func _board_text() -> String:
	var lines: Array[String] = ["SCOREBOARD"]
	var ordered: Array = match_ref.fighters.duplicate()
	ordered.sort_custom(func(a, b): return a.kills > b.kills)
	for fighter in ordered:
		lines.append("%s    %d    %d" % [fighter.display_name, fighter.kills, fighter.deaths])
	return "\n".join(lines)


func _label(text: String, size: int, anchor: Vector2, center: bool) -> Label:
	var label := Label.new()
	label.text = text
	_style_label(label, size, center)
	label.anchor_left = anchor.x
	label.anchor_right = anchor.x
	label.anchor_top = anchor.y
	label.anchor_bottom = anchor.y
	label.offset_left = -220 if center else 0
	label.offset_right = 220 if center else 420
	label.offset_top = -18
	label.offset_bottom = 90
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(label)
	return label


func _style_label(label: Label, size: int, title: bool) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.97, 0.94, 0.86))
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02))
	label.add_theme_constant_override("outline_size", 8)
	if title and font_title:
		label.add_theme_font_override("font", font_title)
	elif font_body:
		label.add_theme_font_override("font", font_body)
	if title:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 240)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.9, 0.87, 0.78, 0.96)
	style.border_color = Color(0.05, 0.05, 0.05)
	style.set_border_width_all(2)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)
	_center(panel)
	return panel


func _paint_crosshair(head_confirm: bool) -> void:
	var lit := Color(0.92, 0.18, 0.14, 0.98) if head_confirm else Color(0.96, 0.94, 0.88, 0.95)
	for arm in cross_arms:
		if bool(arm.get_meta("lit")):
			arm.color = lit


func _place_hurt_chevron(player: Node) -> void:
	if match_ref.hurt_dir_left <= 0.0 or not match_ref.hurt_has_dir:
		hurt_chevron.color = Color(0.78, 0.12, 0.1, 0.0)
		return
	var to: Vector3 = match_ref.hurt_from - player.global_position
	var flat := Vector3(to.x, 0.0, to.z)
	if flat.length() < 0.05:
		hurt_chevron.color = Color(0.78, 0.12, 0.1, 0.0)
		return
	var local: Vector3 = Basis(Vector3.UP, -player.yaw) * flat.normalized()
	var angle := atan2(local.x, -local.z)
	var view := root.size
	var radius := minf(view.x, view.y) * 0.28
	hurt_chevron.position = view * 0.5 + Vector2(sin(angle), -cos(angle)) * radius
	hurt_chevron.rotation = angle
	var fade := clampf(match_ref.hurt_dir_left / 0.85, 0.25, 0.95)
	hurt_chevron.color = Color(0.78, 0.12, 0.1, fade)


func _center(panel: Control) -> void:
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	var size := panel.get_combined_minimum_size()
	if size.x < 10:
		size = Vector2(460, 280)
	panel.offset_left = -size.x * 0.5
	panel.offset_right = size.x * 0.5
	panel.offset_top = -size.y * 0.5
	panel.offset_bottom = size.y * 0.5


func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(280, 40)
	button.pressed.connect(func():
		AudioDirector.play_ui()
		callback.call()
	)
	return button
