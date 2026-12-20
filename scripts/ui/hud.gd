extends CanvasLayer

const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")
const UiKit := preload("res://scripts/ui/ui_kit.gd")
const Heroes := preload("res://scripts/combat/heroes.gd")

var match_ref: Node
var root: Control
var health_label: Label
var ammo_label: Label
var mag_label: Label
var score_label: Label
var timer_label: Label
var feed_box: VBoxContainer
var status_label: Label
var toast_label: Label
var respawn_label: Label
var fps_label: Label
var hit_label: Label
var hurt: ColorRect
var hero_portrait: TextureRect
var hero_name_label: Label
var pip_row: HBoxContainer
var pips: Array[ColorRect] = []
var ult_fill: ColorRect
var ult_label: Label
var ability_slots: Array[Dictionary] = []
var scoreboard_root: Control
var scoreboard_body: VBoxContainer
var pause_panel: PanelContainer
var result_panel: PanelContainer
var grain: ColorRect
var crosshair: TextureRect
var vignette: TextureRect
var last_feed := ""
var pip_count := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	UiKit.fonts()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiKit.make_theme()
	add_child(root)
	_build()


func _build() -> void:
	hurt = ColorRect.new()
	hurt.color = Color(0.42, 0.05, 0.04, 0.0)
	hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hurt)

	vignette = TextureRect.new()
	vignette.texture = load("res://assets/ui/vignette.png")
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.modulate = Color(1, 1, 1, 0.55)
	root.add_child(vignette)

	grain = ColorRect.new()
	grain.set_anchors_preset(Control.PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grain_mat := ShaderMaterial.new()
	grain_mat.shader = load("res://shaders/grain.gdshader")
	grain.material = grain_mat
	root.add_child(grain)

	crosshair = TextureRect.new()
	crosshair.texture = load("res://assets/ui/crosshair.png")
	crosshair.anchor_left = 0.5
	crosshair.anchor_right = 0.5
	crosshair.anchor_top = 0.5
	crosshair.anchor_bottom = 0.5
	crosshair.offset_left = -18
	crosshair.offset_right = 18
	crosshair.offset_top = -18
	crosshair.offset_bottom = 18
	crosshair.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crosshair.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(crosshair)

	hit_label = _anchored_label("", 18, Vector2(0.5, 0.56), true)

	_build_objective()
	_build_status()
	_build_feed()
	_build_health()
	_build_abilities()
	_build_ammo()
	_build_scoreboard()

	toast_label = _anchored_label("", 26, Vector2(0.5, 0.18), true)
	respawn_label = _anchored_label("", 26, Vector2(0.5, 0.46), true)
	fps_label = _anchored_label("", 13, Vector2(0.92, 0.06), false)

	pause_panel = _paper_panel()
	pause_panel.visible = false
	var pause_col := VBoxContainer.new()
	pause_col.add_theme_constant_override("separation", 10)
	pause_panel.add_child(pause_col)
	var pause_kicker := Label.new()
	pause_kicker.text = "PROJECTION PAUSED"
	UiKit.style_label(pause_kicker, 13, false, true)
	pause_kicker.add_theme_color_override("font_color", UiKit.RED)
	pause_col.add_child(pause_kicker)
	var pause_title := Label.new()
	pause_title.text = "INTERMISSION"
	UiKit.style_label(pause_title, 32, true, true)
	pause_col.add_child(pause_title)
	pause_col.add_child(UiKit.paper_button("RESUME", func(): match_ref.resume_from_pause()))
	pause_col.add_child(UiKit.paper_button("SETTINGS", func(): _open_settings()))
	pause_col.add_child(UiKit.paper_button("LEAVE THE FRAME", func(): match_ref.leave_to_menu()))

	result_panel = _paper_panel()
	result_panel.visible = false


func _build_objective() -> void:
	var banner := TextureRect.new()
	banner.texture = load("res://assets/ui/objective_banner.png")
	banner.anchor_left = 0.5
	banner.anchor_right = 0.5
	banner.anchor_top = 0.0
	banner.offset_left = -250
	banner.offset_right = 250
	banner.offset_top = 10
	banner.offset_bottom = 74
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_SCALE
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(banner)
	score_label = _anchored_label("", 22, Vector2(0.5, 0.038), true)
	timer_label = _anchored_label("", 14, Vector2(0.5, 0.078), true)


func _build_status() -> void:
	var plate := PanelContainer.new()
	plate.anchor_left = 0.02
	plate.anchor_top = 0.055
	plate.anchor_right = 0.02
	plate.anchor_bottom = 0.055
	plate.offset_right = 420
	plate.offset_bottom = 52
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", UiKit.ink_panel())
	root.add_child(plate)
	status_label = Label.new()
	UiKit.style_label(status_label, 14, false, false)
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(status_label)


func _build_feed() -> void:
	feed_box = VBoxContainer.new()
	feed_box.anchor_left = 0.68
	feed_box.anchor_right = 0.98
	feed_box.anchor_top = 0.08
	feed_box.anchor_bottom = 0.08
	feed_box.offset_bottom = 180
	feed_box.add_theme_constant_override("separation", 4)
	feed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(feed_box)


func _build_health() -> void:
	var plate := PanelContainer.new()
	plate.anchor_left = 0.02
	plate.anchor_top = 0.80
	plate.anchor_right = 0.02
	plate.anchor_bottom = 0.80
	plate.offset_right = 390
	plate.offset_bottom = 150
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", UiKit.ink_panel())
	root.add_child(plate)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(row)
	hero_portrait = TextureRect.new()
	hero_portrait.custom_minimum_size = Vector2(84, 84)
	hero_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hero_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(hero_portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	hero_name_label = Label.new()
	UiKit.style_label(hero_name_label, 14, false, false)
	hero_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(hero_name_label)
	health_label = Label.new()
	UiKit.style_label(health_label, 32, true, false)
	health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	health_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(health_label)
	pip_row = HBoxContainer.new()
	pip_row.add_theme_constant_override("separation", 3)
	pip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(pip_row)


func _build_abilities() -> void:
	var wrap := VBoxContainer.new()
	wrap.anchor_left = 0.5
	wrap.anchor_right = 0.5
	wrap.anchor_top = 1.0
	wrap.anchor_bottom = 1.0
	wrap.offset_left = -230
	wrap.offset_right = 230
	wrap.offset_top = -176
	wrap.offset_bottom = -18
	wrap.add_theme_constant_override("separation", 8)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(wrap)

	var ult_row := HBoxContainer.new()
	ult_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ult_row.add_theme_constant_override("separation", 8)
	ult_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(ult_row)
	var f_chip := _key_chip("F")
	ult_row.add_child(f_chip)
	var ult_track := ColorRect.new()
	ult_track.color = Color(0.05, 0.045, 0.04, 0.85)
	ult_track.custom_minimum_size = Vector2(260, 16)
	ult_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ult_row.add_child(ult_track)
	ult_fill = ColorRect.new()
	ult_fill.color = Color(0.72, 0.16, 0.12, 0.95)
	ult_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	ult_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ult_track.add_child(ult_fill)
	ult_label = Label.new()
	UiKit.style_label(ult_label, 13, false, false)
	ult_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ult_row.add_child(ult_label)

	var slots := HBoxContainer.new()
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	slots.add_theme_constant_override("separation", 10)
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(slots)
	for key in ["Q", "E", "SHIFT"]:
		slots.add_child(_ability_slot(key))


func _ability_slot(key: String) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(104, 92)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/ability_slot.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(bg)
	var cd_fill := ColorRect.new()
	cd_fill.color = Color(0.02, 0.02, 0.02, 0.62)
	cd_fill.anchor_left = 0.08
	cd_fill.anchor_right = 0.92
	cd_fill.anchor_top = 0.08
	cd_fill.anchor_bottom = 0.08
	cd_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(cd_fill)
	var name := Label.new()
	name.anchor_left = 0.08
	name.anchor_right = 0.92
	name.anchor_top = 0.22
	name.anchor_bottom = 0.70
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.style_label(name, 12, false, false)
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(name)
	var cd := Label.new()
	cd.anchor_left = 0.08
	cd.anchor_right = 0.92
	cd.anchor_top = 0.68
	cd.anchor_bottom = 0.92
	cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.style_label(cd, 12, true, false)
	cd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(cd)
	var chip := _key_chip(key)
	chip.position = Vector2(4, 4)
	slot.add_child(chip)
	ability_slots.append({"root": slot, "name": name, "cd": cd, "fill": cd_fill, "bg": bg})
	return slot


func _key_chip(text: String) -> Control:
	var chip := Control.new()
	chip.custom_minimum_size = Vector2(34, 24)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/key_chip.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(bg)
	var label := Label.new()
	label.text = text
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.style_label(label, 11, false, true)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(label)
	return chip


func _build_ammo() -> void:
	var plate := PanelContainer.new()
	plate.anchor_left = 0.98
	plate.anchor_right = 0.98
	plate.anchor_top = 0.82
	plate.anchor_bottom = 0.82
	plate.offset_left = -210
	plate.offset_right = 0
	plate.offset_bottom = 128
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", UiKit.ink_panel())
	root.add_child(plate)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(col)
	var cap := Label.new()
	cap.text = "MAGAZINE"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiKit.style_label(cap, 12, false, false)
	cap.add_theme_color_override("font_color", UiKit.BRASS)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(cap)
	ammo_label = Label.new()
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiKit.style_label(ammo_label, 40, true, false)
	ammo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(ammo_label)
	mag_label = Label.new()
	mag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiKit.style_label(mag_label, 14, false, false)
	mag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(mag_label)


func _build_scoreboard() -> void:
	scoreboard_root = Control.new()
	scoreboard_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	scoreboard_root.visible = false
	scoreboard_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(scoreboard_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.02, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scoreboard_root.add_child(dim)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -520
	panel.offset_right = 520
	panel.offset_top = -250
	panel.offset_bottom = 250
	panel.add_theme_stylebox_override("panel", UiKit.paper_panel())
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scoreboard_root.add_child(panel)
	scoreboard_body = VBoxContainer.new()
	scoreboard_body.add_theme_constant_override("separation", 6)
	scoreboard_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(scoreboard_body)


func _ensure_pips(max_health: float) -> void:
	var wanted := int(ceil(max_health / 25.0))
	wanted = clampi(wanted, 4, 16)
	if wanted == pip_count:
		return
	for child in pip_row.get_children():
		child.queue_free()
	pips.clear()
	pip_count = wanted
	for i in wanted:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(18, 20)
		pip.color = Color(0.93, 0.89, 0.78, 0.95)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip_row.add_child(pip)
		pips.append(pip)


func _process(_delta: float) -> void:
	if match_ref == null:
		return
	grain.visible = Settings.film_grain
	fps_label.visible = Settings.show_fps
	if Settings.show_fps:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	status_label.text = match_ref.status_text
	_refresh_feed()
	toast_label.text = match_ref.toast_text if match_ref.toast_left > 0.0 else ""
	hurt.color.a = 0.28 if match_ref.hurt_marker > 0.0 else 0.0
	hit_label.text = "HEADLINE" if match_ref.hit_marker > 0.0 and match_ref.hit_was_head else ("HIT" if match_ref.hit_marker > 0.0 else "")
	crosshair.modulate = Color(1.2, 0.85, 0.55) if match_ref.hit_marker > 0.0 else Color.WHITE
	var mins := int(match_ref.elapsed) / 60
	var secs := int(match_ref.elapsed) % 60
	timer_label.text = "%d:%02d" % [mins, secs]

	var player = match_ref.local_player
	if player == null:
		return
	var hero := str(player.get("hero_name")) if player.get("hero_name") != null else Game.hero
	hero_portrait.texture = UiKit.portrait(hero)
	hero_name_label.text = "%s  ·  %s" % [hero.to_upper(), str(Heroes.kit(hero).role).to_upper()]
	health_label.text = "%d" % int(player.health)
	_ensure_pips(player.MAX_HEALTH)
	var ratio: float = clampf(player.health / max(player.MAX_HEALTH, 1.0), 0.0, 1.0)
	var lit := ratio * float(pips.size())
	for i in pips.size():
		if float(i) + 1.0 <= lit:
			pips[i].color = Color(0.93, 0.89, 0.78, 0.95)
		elif float(i) < lit:
			pips[i].color = Color(0.93, 0.89, 0.78, 0.45)
		else:
			pips[i].color = Color(0.18, 0.16, 0.14, 0.8)
	if ratio <= 0.3:
		health_label.add_theme_color_override("font_color", Color(0.92, 0.38, 0.28))
	else:
		health_label.add_theme_color_override("font_color", Color(0.97, 0.94, 0.86))

	ammo_label.text = "%d" % player.ammo
	if player.reloading > 0.0:
		mag_label.text = "REELING"
	else:
		mag_label.text = "%d / %d" % [player.ammo, player.MAG_SIZE]

	_refresh_abilities(player)
	score_label.text = _score_text()
	ult_fill.anchor_right = clampf(player.ult_charge / 100.0, 0.0, 1.0)
	ult_label.text = "READY" if player.ult_charge >= 100.0 else "%d%%" % int(player.ult_charge)
	var wait: float = match_ref.respawn_left(player)
	if not player.alive and wait > 0.0:
		respawn_label.text = "BACK IN %.1f" % wait
	elif match_ref.waiting_for_peer:
		respawn_label.text = match_ref.status_text
	else:
		respawn_label.text = ""
	var show_board: bool = Input.is_action_pressed("scoreboard") and not match_ref.paused_match
	scoreboard_root.visible = show_board
	if show_board:
		_refresh_scoreboard()


func _refresh_feed() -> void:
	var joined := "\n".join(match_ref.kill_feed)
	if joined == last_feed:
		return
	last_feed = joined
	for child in feed_box.get_children():
		child.queue_free()
	for line in match_ref.kill_feed:
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override("panel", UiKit.ink_panel())
		var label := Label.new()
		label.text = str(line)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UiKit.style_label(label, 13, false, false)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(label)
		feed_box.add_child(chip)


func _refresh_abilities(player: Node) -> void:
	var kit: Dictionary = player.kit
	var names := [str(kit.q), str(kit.e), str(kit.shift)]
	var cds := [
		player.cd_q,
		player.cd_e if player.cooked_left <= 0.0 else -1.0,
		player.cd_shift if player.getaway_left <= 0.0 else -1.0,
	]
	for i in ability_slots.size():
		var slot: Dictionary = ability_slots[i]
		slot.name.text = names[i].to_upper()
		var value: float = cds[i]
		if value < 0.0:
			slot.cd.text = "ON"
			slot.fill.anchor_bottom = 0.08
			slot.bg.modulate = Color(1.15, 1.05, 0.7)
		elif value <= 0.0:
			slot.cd.text = "READY"
			slot.fill.anchor_bottom = 0.08
			slot.bg.modulate = Color.WHITE
		else:
			slot.cd.text = "%.1f" % value
			slot.fill.anchor_bottom = 0.08 + clampf(value / 8.0, 0.08, 0.84)
			slot.bg.modulate = Color(0.75, 0.75, 0.75)


func _refresh_scoreboard() -> void:
	for child in scoreboard_body.get_children():
		child.queue_free()
	var title := Label.new()
	title.text = "SCOREBOARD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.style_label(title, 28, true, true)
	scoreboard_body.add_child(title)
	var sub := Label.new()
	sub.text = match_ref.status_text
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.style_label(sub, 14, false, true)
	scoreboard_body.add_child(sub)
	var ordered: Array = match_ref.fighters.duplicate()
	ordered.sort_custom(func(a, b): return a.kills > b.kills)
	if Game.mode == Game.Mode.TEAM:
		var columns := HBoxContainer.new()
		columns.add_theme_constant_override("separation", 28)
		columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scoreboard_body.add_child(columns)
		columns.add_child(_board_team_column(ordered, 0, "INK"))
		columns.add_child(_board_team_column(ordered, 1, "REEL"))
	else:
		scoreboard_body.add_child(_board_header())
		for fighter in ordered:
			scoreboard_body.add_child(_board_row(fighter, false))


func _board_header() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for pair in [["PLAYER", 180], ["HERO", 120], ["ELIMS", 70], ["CUTS", 70]]:
		var label := Label.new()
		label.text = pair[0]
		label.custom_minimum_size = Vector2(pair[1], 0)
		UiKit.style_label(label, 13, true, true)
		label.add_theme_color_override("font_color", UiKit.RED)
		row.add_child(label)
	return row


func _board_team_column(ordered: Array, team: int, title: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head := Label.new()
	head.text = title
	UiKit.style_label(head, 18, true, true)
	head.add_theme_color_override("font_color", UiKit.RED if team == 0 else UiKit.REEL)
	col.add_child(head)
	col.add_child(_board_header())
	for fighter in ordered:
		if int(fighter.team) == team:
			col.add_child(_board_row(fighter, true))
	return col


func _board_row(fighter: Node, _team_mode: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hero := "—"
	if fighter.get("hero_name") != null:
		hero = str(fighter.hero_name).to_upper()
	elif match_ref.practice:
		hero = "TARGET"
	var local: bool = match_ref.local_player != null and fighter == match_ref.local_player
	var values := [
		[str(fighter.display_name), 180],
		[hero, 120],
		["%d" % int(fighter.kills), 70],
		["%d" % int(fighter.deaths), 70],
	]
	for pair in values:
		var label := Label.new()
		label.text = pair[0]
		label.custom_minimum_size = Vector2(pair[1], 0)
		UiKit.style_label(label, 15, false, true)
		if local:
			label.add_theme_color_override("font_color", UiKit.RED)
		row.add_child(label)
	return row


func show_intro(text: String) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.paper_panel())
	var label := Label.new()
	label.text = text
	UiKit.style_label(label, 22, true, true)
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
	UiKit.style_label(title, 34, true, true)
	col.add_child(title)
	var line := Label.new()
	line.text = "%s TAKES THE REEL" % winner
	UiKit.style_label(line, 20, false, true)
	col.add_child(line)
	var stats := Label.new()
	if match_ref.local_player != null:
		stats.text = "%d ELIMINATIONS    %d TIMES CUT" % [match_ref.local_player.kills, match_ref.local_player.deaths]
	UiKit.style_label(stats, 16, false, true)
	col.add_child(stats)
	col.add_child(UiKit.paper_button("RETURN TO MENU", func(): match_ref.leave_to_menu()))
	_center(result_panel)


func _open_settings() -> void:
	var panel: PanelContainer = SettingsPanel.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	root.add_child(panel)
	panel.closed.connect(panel.queue_free)
	call_deferred("_center_settings", panel)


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


func _anchored_label(text: String, size: int, anchor: Vector2, center: bool) -> Label:
	var label := Label.new()
	label.text = text
	UiKit.style_label(label, size, center, false)
	label.anchor_left = anchor.x
	label.anchor_right = anchor.x
	label.anchor_top = anchor.y
	label.anchor_bottom = anchor.y
	label.offset_left = -220 if center else 0
	label.offset_right = 220 if center else 280
	label.offset_top = -16
	label.offset_bottom = 28
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(label)
	return label


func _paper_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 240)
	panel.add_theme_stylebox_override("panel", UiKit.paper_panel())
	root.add_child(panel)
	_center(panel)
	return panel


func _center_settings(panel: Control) -> void:
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -310
	panel.offset_right = 310
	panel.offset_top = -390
	panel.offset_bottom = 390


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
