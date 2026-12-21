extends Control

const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")
const Heroes := preload("res://scripts/combat/heroes.gd")
const UiKit := preload("res://scripts/ui/ui_kit.gd")

var font_body: Font
var font_title: Font
var settings_panel: PanelContainer
var settings_dim: ColorRect
var screen := "home"
var flicker := 0.0
var address_field: LineEdit

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	UiKit.fonts()
	font_body = UiKit.font_body
	font_title = UiKit.font_title
	theme = UiKit.make_theme()
	AudioDirector.play_music("music_menu")
	_rebuild()


func _process(delta: float) -> void:
	flicker += delta
	var art := get_node_or_null("KeyArt")
	if art:
		var pulse := 0.94 + sin(flicker * 17.0) * 0.012 + sin(flicker * 3.1) * 0.016
		art.modulate = Color(pulse, pulse, pulse * 0.98)


func _rebuild() -> void:
	for child in get_children():
		child.queue_free()
	settings_panel = null
	settings_dim = null
	_backdrop()
	match screen:
		"play":
			_play_screen()
		"heroes":
			_heroes_screen()
		"multi":
			_multi_screen()
		_:
			_home_screen()


func _backdrop() -> void:
	var bg := TextureRect.new()
	bg.name = "KeyArt"
	bg.texture = load("res://assets/art/keyart.jpg")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.02, 0.22)
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var right := ColorRect.new()
	right.color = Color(0.03, 0.025, 0.02, 0.42)
	right.anchor_left = 0.52
	right.anchor_right = 1.0
	right.anchor_top = 0.0
	right.anchor_bottom = 1.0
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(right)

	var vignette := TextureRect.new()
	vignette.texture = load("res://assets/ui/vignette.png")
	vignette.set_anchors_preset(PRESET_FULL_RECT)
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)

	var grain := ColorRect.new()
	grain.set_anchors_preset(PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grain_mat := ShaderMaterial.new()
	grain_mat.shader = load("res://shaders/grain.gdshader")
	grain.material = grain_mat
	grain.visible = Settings.film_grain
	add_child(grain)
	add_child(UiKit.broadcast_overlay())

	_curtain(true)
	_curtain(false)
	_film_bar(true)
	_film_bar(false)


func _curtain(left: bool) -> void:
	var cloth := TextureRect.new()
	cloth.texture = load("res://assets/ui/curtain_left.png" if left else "res://assets/ui/curtain_right.png")
	cloth.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cloth.stretch_mode = TextureRect.STRETCH_SCALE
	cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cloth.anchor_top = 0.0
	cloth.anchor_bottom = 1.0
	if left:
		cloth.anchor_left = 0.0
		cloth.anchor_right = 0.0
		cloth.offset_right = 180
	else:
		cloth.anchor_left = 1.0
		cloth.anchor_right = 1.0
		cloth.offset_left = -180
	add_child(cloth)


func _film_bar(top: bool) -> void:
	var strip := TextureRect.new()
	strip.texture = load("res://assets/ui/cinema_bar.png")
	strip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	strip.stretch_mode = TextureRect.STRETCH_SCALE
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.anchor_left = 0.0
	strip.anchor_right = 1.0
	if top:
		strip.anchor_top = 0.0
		strip.anchor_bottom = 0.0
		strip.offset_bottom = 22
	else:
		strip.anchor_top = 1.0
		strip.anchor_bottom = 1.0
		strip.offset_top = -22
	add_child(strip)


func _home_screen() -> void:
	var studio := _label("CHARKOAL STUDIOS PRESENTS", 16, false)
	studio.anchor_left = 0.58
	studio.anchor_right = 0.94
	studio.anchor_top = 0.08
	studio.offset_bottom = 28
	studio.add_theme_color_override("font_color", UiKit.BRASS)
	add_child(studio)

	var title := _label("OFFSCRIPT", 72, true)
	title.anchor_left = 0.58
	title.anchor_right = 0.96
	title.anchor_top = 0.11
	title.offset_bottom = 84
	title.add_theme_color_override("font_color", Color(0.86, 0.70, 0.36))
	title.add_theme_constant_override("outline_size", 10)
	add_child(title)

	var tag := _label("THE HERO SHOOTER", 18, false)
	tag.anchor_left = 0.58
	tag.anchor_right = 0.96
	tag.anchor_top = 0.11
	tag.offset_top = 78
	tag.offset_bottom = 108
	tag.add_theme_color_override("font_color", UiKit.CREAM)
	add_child(tag)

	var reel := TextureRect.new()
	reel.texture = load("res://assets/ui/film_reel.png")
	reel.anchor_left = 0.50
	reel.anchor_top = 0.34
	reel.offset_right = 150
	reel.offset_bottom = 150
	reel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	reel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	reel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(reel)

	var card := TextureRect.new()
	card.texture = load("res://assets/ui/title_card.png")
	card.anchor_left = 0.58
	card.anchor_top = 0.30
	card.offset_right = 400
	card.offset_bottom = 500
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_SCALE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)

	var nav := VBoxContainer.new()
	nav.anchor_left = 0.60
	nav.anchor_top = 0.36
	nav.offset_right = 320
	nav.offset_bottom = 280
	nav.add_theme_constant_override("separation", 8)
	add_child(nav)
	nav.add_child(UiKit.card_button("PLAY", func(): _go("play"), true))
	nav.add_child(UiKit.card_button("HEROES", func(): _go("heroes")))
	nav.add_child(UiKit.card_button("SETTINGS", _open_settings))
	nav.add_child(UiKit.card_button("EXIT", func(): get_tree().quit()))

	var kit: Dictionary = Heroes.kit(Game.hero)
	var cast_row := HBoxContainer.new()
	cast_row.anchor_left = 0.60
	cast_row.anchor_top = 0.68
	cast_row.offset_right = 320
	cast_row.offset_bottom = 84
	cast_row.add_theme_constant_override("separation", 10)
	add_child(cast_row)
	var ring_wrap := Control.new()
	ring_wrap.custom_minimum_size = Vector2(72, 72)
	cast_row.add_child(ring_wrap)
	var portrait := UiKit.circle_portrait(Game.hero, 56)
	portrait.position = Vector2(8, 8)
	ring_wrap.add_child(portrait)
	var ring := TextureRect.new()
	ring.texture = load("res://assets/ui/portrait_ring.png")
	ring.set_anchors_preset(PRESET_FULL_RECT)
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.stretch_mode = TextureRect.STRETCH_SCALE
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring_wrap.add_child(ring)
	var cast := Label.new()
	cast.text = "NOW CASTING\n%s  ·  %s" % [Game.hero.to_upper(), str(kit.role).to_upper()]
	UiKit.style_label(cast, 15, false, true)
	cast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cast_row.add_child(cast)


func _play_screen() -> void:
	_heading("PLAY")
	var note_plate := PanelContainer.new()
	note_plate.position = Vector2(52, 158)
	note_plate.custom_minimum_size = Vector2(420, 40)
	note_plate.add_theme_stylebox_override("panel", UiKit.ink_panel())
	add_child(note_plate)
	var note := _label("Pick a reel. Offline matches stay on this machine.", 15, false)
	note_plate.add_child(note)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(52, 214)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	add_child(grid)
	grid.add_child(_mode_card("FINAL CUT  ·  6V6", "Hold the town square. First to 50.", func(): Game.start_team()))
	grid.add_child(_mode_card("DUEL", "Pleasantville 1v1. First to 10.", func(): Game.start_duel()))
	grid.add_child(_mode_card("NEIGHBORHOOD BRAWL", "Free-for-all on the block. First to 10.", func(): Game.start_brawl()))
	grid.add_child(_mode_card("PRACTICE RANGE", "Targets, a moving dummy, and a wall.", func(): Game.start_range()))
	grid.add_child(_mode_card("MULTIPLAYER", "Host or join a LAN 1v1 on port 7777.", func(): _go("multi")))
	var back := UiKit.nav_button("BACK", func(): _go("home"))
	back.position = Vector2(52, 740)
	add_child(back)


func _heroes_screen() -> void:
	_heading("HEROES")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.position = Vector2(48, 168)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	add_child(grid)
	for hero_name in Heroes.ORDER:
		grid.add_child(_hero_card(hero_name))

	var dossier := PanelContainer.new()
	dossier.anchor_left = 1.0
	dossier.anchor_right = 1.0
	dossier.anchor_top = 0.18
	dossier.anchor_bottom = 0.78
	dossier.offset_left = -460
	dossier.offset_right = -40
	dossier.add_theme_stylebox_override("panel", UiKit.paper_panel())
	add_child(dossier)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	dossier.add_child(col)
	var kit: Dictionary = Heroes.kit(Game.hero)
	var name := Label.new()
	name.text = Game.hero.to_upper()
	UiKit.style_label(name, 32, true, true)
	col.add_child(name)
	var role := Label.new()
	role.text = str(kit.role).to_upper()
	UiKit.style_label(role, 16, false, true)
	role.add_theme_color_override("font_color", UiKit.RED)
	col.add_child(role)
	var blurb := Label.new()
	blurb.text = str(kit.blurb)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiKit.style_label(blurb, 16, false, true)
	col.add_child(blurb)
	for pair in [["Q", kit.q], ["E", kit.e], ["SHIFT", kit.shift], ["F", kit.ult]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var icon := TextureRect.new()
		icon.texture = UiKit.ability_icon(str(pair[1]))
		icon.custom_minimum_size = Vector2(28, 28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var label := Label.new()
		label.text = "%s    %s" % [pair[0], pair[1]]
		UiKit.style_label(label, 16, false, true)
		row.add_child(label)
		col.add_child(row)

	var back := UiKit.nav_button("BACK", func(): _go("home"))
	back.position = Vector2(48, 740)
	add_child(back)


func _multi_screen() -> void:
	_heading("LAN 1V1")
	var plate := PanelContainer.new()
	plate.position = Vector2(52, 180)
	plate.custom_minimum_size = Vector2(520, 360)
	plate.add_theme_stylebox_override("panel", UiKit.paper_panel())
	add_child(plate)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	plate.add_child(col)
	var note := Label.new()
	note.text = "Host authoritative. Same network only. No online matchmaking."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiKit.style_label(note, 16, false, true)
	col.add_child(note)
	col.add_child(UiKit.paper_button("HOST", func(): Game.host_lan()))
	address_field = LineEdit.new()
	address_field.text = Game.join_address
	address_field.placeholder_text = "127.0.0.1"
	address_field.custom_minimum_size = Vector2(280, 42)
	col.add_child(address_field)
	col.add_child(UiKit.paper_button("JOIN", func(): Game.join_lan(address_field.text)))
	var back := UiKit.nav_button("BACK", func(): _go("play"))
	back.position = Vector2(52, 740)
	add_child(back)


func _mode_card(title: String, blurb: String, callback: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(340, 118)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text = "%s\n%s" % [title, blurb]
	if font_title:
		button.add_theme_font_override("font", font_title)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", UiKit.INK)
	button.add_theme_color_override("font_hover_color", UiKit.RED)
	button.add_theme_color_override("font_pressed_color", UiKit.RED)
	button.add_theme_stylebox_override("normal", UiKit.paper_panel())
	button.add_theme_stylebox_override("hover", UiKit.paper_panel())
	button.add_theme_stylebox_override("pressed", UiKit.paper_panel())
	button.add_theme_stylebox_override("focus", UiKit.paper_panel())
	button.pressed.connect(func():
		AudioDirector.play_ui()
		callback.call()
	)
	return button


func _hero_card(hero_name: String) -> Button:
	var kit: Dictionary = Heroes.kit(hero_name)
	var button := Button.new()
	button.custom_minimum_size = Vector2(168, 188)
	button.clip_contents = true
	button.flat = true
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("focus", empty)
	var frame := TextureRect.new()
	frame.texture = load("res://assets/ui/ornate_frame_hot.png" if Game.hero == hero_name else "res://assets/ui/ornate_frame.png")
	frame.set_anchors_preset(PRESET_FULL_RECT)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(frame)
	var portrait := TextureRect.new()
	portrait.texture = UiKit.portrait(hero_name)
	portrait.set_anchors_preset(PRESET_FULL_RECT)
	portrait.offset_left = 16
	portrait.offset_top = 16
	portrait.offset_right = -16
	portrait.offset_bottom = -16
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(portrait)
	button.tooltip_text = "%s  ·  %s" % [hero_name, kit.role]
	button.pressed.connect(func():
		AudioDirector.play_ui()
		Game.hero = hero_name
		_rebuild()
	)
	return button


func _heading(text: String) -> void:
	var title := _label(text, 56, true)
	title.position = Vector2(52, 56)
	title.add_theme_constant_override("outline_size", 12)
	add_child(title)
	var rule := TextureRect.new()
	rule.texture = load("res://assets/ui/logo_rule.png")
	rule.position = Vector2(52, 128)
	rule.size = Vector2(280, 16)
	rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rule.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rule)


func _go(next: String) -> void:
	screen = next
	_rebuild()


func _open_settings() -> void:
	if settings_panel != null:
		return
	settings_dim = ColorRect.new()
	settings_dim.color = Color(0.02, 0.02, 0.02, 0.55)
	settings_dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(settings_dim)
	settings_panel = SettingsPanel.new()
	add_child(settings_panel)
	settings_panel.set_anchors_preset(PRESET_CENTER)
	settings_panel.closed.connect(func():
		settings_panel.queue_free()
		settings_panel = null
		if settings_dim:
			settings_dim.queue_free()
			settings_dim = null
	)
	await get_tree().process_frame
	settings_panel.offset_left = -310
	settings_panel.offset_right = 310
	settings_panel.offset_top = -390
	settings_panel.offset_bottom = 390


func _label(text: String, size: int, title: bool) -> Label:
	var label := Label.new()
	label.text = text
	UiKit.style_label(label, size, title, false)
	return label
