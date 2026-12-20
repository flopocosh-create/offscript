extends CanvasLayer

const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")

var match_ref: Node
var root: Control
var health_label: Label
var ammo_label: Label
var score_label: Label
var ability_label: Label
var feed_label: Label
var status_label: Label
var toast_label: Label
var respawn_label: Label
var fps_label: Label
var crosshair: Label
var hit_label: Label
var hurt: ColorRect
var scoreboard: Label
var pause_panel: PanelContainer
var result_panel: PanelContainer
var grain: ColorRect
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
	hurt.color = Color(0.35, 0.02, 0.02, 0.0)
	hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hurt)
	_plate(Vector2(0.02, 0.8), Vector2(0.16, 0.96))
	_plate(Vector2(0.82, 0.8), Vector2(0.98, 0.96))
	_plate(Vector2(0.02, 0.66), Vector2(0.28, 0.8))
	_plate(Vector2(0.38, 0.015), Vector2(0.62, 0.08))

	grain = ColorRect.new()
	grain.set_anchors_preset(Control.PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grain_mat := ShaderMaterial.new()
	grain_mat.shader = load("res://shaders/grain.gdshader")
	grain.material = grain_mat
	root.add_child(grain)

	crosshair = _label("+", 32, Vector2(0.5, 0.5), true)
	crosshair.add_theme_color_override("font_color", Color(0.98, 0.96, 0.9))
	hit_label = _label("", 22, Vector2(0.5, 0.54), true)
	health_label = _label("200", 36, Vector2(0.04, 0.86), false)
	ammo_label = _label("32 / 32", 32, Vector2(0.86, 0.86), false)
	score_label = _label("0  —  0", 28, Vector2(0.5, 0.04), true)
	ability_label = _label("", 18, Vector2(0.04, 0.72), false)
	feed_label = _label("", 16, Vector2(0.72, 0.08), false)
	status_label = _label("", 16, Vector2(0.04, 0.04), false)
	toast_label = _label("", 26, Vector2(0.5, 0.18), true)
	respawn_label = _label("", 30, Vector2(0.5, 0.46), true)
	fps_label = _label("", 14, Vector2(0.9, 0.02), false)
	scoreboard = _label("", 20, Vector2(0.5, 0.28), true)
	scoreboard.visible = false

	pause_panel = _panel()
	pause_panel.visible = false
	var pause_col := VBoxContainer.new()
	pause_col.add_theme_constant_override("separation", 8)
	pause_panel.add_child(pause_col)
	var pause_title := Label.new()
	pause_title.text = "INTERMISSION"
	_style_label(pause_title, 32, true)
	pause_title.add_theme_color_override("font_color", Color(0.06, 0.06, 0.06))
	pause_title.add_theme_color_override("font_outline_color", Color(0.92, 0.9, 0.84))
	pause_col.add_child(pause_title)
	pause_col.add_child(_button("RESUME", func(): match_ref.resume_from_pause()))
	pause_col.add_child(_button("SETTINGS", func(): _open_settings()))
	pause_col.add_child(_button("LEAVE THE FRAME", func(): match_ref.leave_to_menu()))

	result_panel = _panel()
	result_panel.visible = false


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
	hurt.color.a = 0.28 if match_ref.hurt_marker > 0.0 else 0.0
	hit_label.text = "HEADLINE" if match_ref.hit_marker > 0.0 else ""
	crosshair.modulate = Color(0.55, 0.12, 0.1) if match_ref.hit_marker > 0.0 else Color(0.05, 0.05, 0.05)

	var player = match_ref.local_player
	if player == null:
		health_label.text = ""
		ammo_label.text = ""
		respawn_label.text = match_ref.status_text
		return
	health_label.text = "%d" % int(player.health)
	var reload_note := "  RELOADING" if player.reloading > 0.0 else ""
	ammo_label.text = "%d / %d%s" % [player.ammo, player.MAG_SIZE, reload_note]
	ability_label.text = _ability_text(player)
	score_label.text = _score_text()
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
	title.text = "THAT'S A WRAP"
	_style_label(title, 36, true)
	title.add_theme_color_override("font_color", Color(0.06, 0.06, 0.06))
	title.add_theme_color_override("font_outline_color", Color(0.92, 0.9, 0.84))
	col.add_child(title)
	var line := Label.new()
	line.text = "%s TAKES THE REEL" % winner
	_style_label(line, 22, false)
	line.add_theme_color_override("font_color", Color(0.06, 0.06, 0.06))
	line.add_theme_color_override("font_outline_color", Color(0.92, 0.9, 0.84))
	col.add_child(line)
	col.add_child(_button("RETURN TO MENU", func(): match_ref.leave_to_menu()))
	_center(result_panel)


func _open_settings() -> void:
	var panel: PanelContainer = SettingsPanel.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	root.add_child(panel)
	panel.closed.connect(panel.queue_free)
	call_deferred("_center", panel)


func _ability_text(player: Node) -> String:
	return "Q  SIDESTEP   %s\nE  COOKED BOOKS   %s\nSHIFT  GETAWAY   %s\nF  BUSINESS EXPENSE   %s" % [
		_cd(player.cd_q),
		_cd(player.cd_e) if player.cooked_left <= 0.0 else "ON",
		_cd(player.cd_shift) if player.getaway_left <= 0.0 else "ON",
		"READY" if player.ult_charge >= 100.0 else "%d%%" % int(player.ult_charge),
	]


func _cd(value: float) -> String:
	return "READY" if value <= 0.0 else "%.1f" % value


func _score_text() -> String:
	if match_ref.fighters.is_empty():
		return ""
	var best_other := 0
	var mine := 0
	if match_ref.local_player != null:
		mine = match_ref.local_player.kills
	for fighter in match_ref.fighters:
		if fighter != match_ref.local_player:
			best_other = max(best_other, fighter.kills)
	return "%d   FIRST TO 10   %d" % [mine, best_other]


func _board_text() -> String:
	var lines: Array[String] = ["SCOREBOARD"]
	var ordered: Array = match_ref.fighters.duplicate()
	ordered.sort_custom(func(a, b): return a.kills > b.kills)
	for fighter in ordered:
		lines.append("%s    %d ELIM    %d DOWN" % [fighter.display_name, fighter.kills, fighter.deaths])
	return "\n".join(lines)


func _plate(from: Vector2, to: Vector2) -> void:
	var plate := ColorRect.new()
	plate.color = Color(0.05, 0.05, 0.05, 0.55)
	plate.anchor_left = from.x
	plate.anchor_top = from.y
	plate.anchor_right = to.x
	plate.anchor_bottom = to.y
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(plate)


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
	label.offset_top = -20
	label.offset_bottom = 80
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(label)
	return label


func _style_label(label: Label, size: int, title: bool) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.04))
	label.add_theme_constant_override("outline_size", 8)
	if title and font_title:
		label.add_theme_font_override("font", font_title)
	elif font_body:
		label.add_theme_font_override("font", font_body)


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 240)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.9, 0.88, 0.82, 0.96)
	style.border_color = Color(0.05, 0.05, 0.05)
	style.set_border_width_all(3)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)
	_center(panel)
	return panel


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
