extends Control

const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")
const Heroes := preload("res://scripts/combat/heroes.gd")

var font_body: Font
var font_title: Font
var settings_panel: PanelContainer
var screen := "home"
var flicker := 0.0
var address_field: LineEdit

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	font_body = load("res://assets/fonts/SpecialElite-Regular.ttf")
	font_title = load("res://assets/fonts/Rye-Regular.ttf")
	AudioDirector.play_music("music_menu")
	_rebuild()


func _process(delta: float) -> void:
	flicker += delta
	var art := get_node_or_null("KeyArt")
	if art:
		var pulse := 0.92 + sin(flicker * 17.0) * 0.015 + sin(flicker * 3.1) * 0.02
		art.modulate = Color(pulse, pulse, pulse * 0.98)


func _rebuild() -> void:
	for child in get_children():
		child.queue_free()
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
	shade.color = Color(0.02, 0.02, 0.02, 0.28)
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var grain := ColorRect.new()
	grain.set_anchors_preset(PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grain_mat := ShaderMaterial.new()
	grain_mat.shader = load("res://shaders/grain.gdshader")
	grain.material = grain_mat
	add_child(grain)


func _home_screen() -> void:
	var studio := _label("CHARKOAL STUDIOS", 18, false)
	studio.position = Vector2(860, 48)
	add_child(studio)

	var title := _label("OFFSCRIPT", 78, true)
	title.position = Vector2(848, 78)
	title.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86))
	title.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.04))
	title.add_theme_constant_override("outline_size", 14)
	add_child(title)

	var tag := _label("You were never supposed to leave the frame.", 20, false)
	tag.position = Vector2(860, 178)
	tag.add_theme_color_override("font_color", Color(0.93, 0.9, 0.82))
	add_child(tag)

	var nav := VBoxContainer.new()
	nav.position = Vector2(860, 250)
	nav.add_theme_constant_override("separation", 6)
	add_child(nav)
	nav.add_child(_nav("PLAY", func(): _go("play")))
	nav.add_child(_nav("HEROES", func(): _go("heroes")))
	nav.add_child(_nav("SETTINGS", _open_settings))
	nav.add_child(_nav("EXIT", func(): get_tree().quit()))

	var cast := _label("NOW CASTING   %s" % Game.hero.to_upper(), 18, false)
	cast.position = Vector2(860, 620)
	cast.add_theme_color_override("font_color", Color(0.9, 0.86, 0.78))
	add_child(cast)


func _play_screen() -> void:
	_heading("PLAY")
	var nav := VBoxContainer.new()
	nav.position = Vector2(68, 220)
	nav.add_theme_constant_override("separation", 6)
	add_child(nav)
	nav.add_child(_nav("FINAL CUT  ·  6V6", func(): Game.start_team()))
	nav.add_child(_nav("DUEL", func(): Game.start_duel()))
	nav.add_child(_nav("NEIGHBORHOOD BRAWL", func(): Game.start_brawl()))
	nav.add_child(_nav("PRACTICE RANGE", func(): Game.start_range()))
	nav.add_child(_nav("MULTIPLAYER", func(): _go("multi")))
	nav.add_child(_nav("BACK", func(): _go("home")))


func _heroes_screen() -> void:
	_heading("HEROES")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.position = Vector2(68, 200)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for hero_name in Heroes.ORDER:
		var kit: Dictionary = Heroes.kit(hero_name)
		var button := _nav("%s\n%s" % [hero_name.to_upper(), kit.role], func():
			Game.hero = hero_name
			_rebuild()
		)
		button.custom_minimum_size = Vector2(220, 72)
		if Game.hero == hero_name:
			button.modulate = Color(1.0, 0.86, 0.82)
		grid.add_child(button)
	var kit: Dictionary = Heroes.kit(Game.hero)
	var blurb := _label("%s\n%s\nQ %s    E %s    SHIFT %s    F %s" % [Game.hero.to_upper(), kit.blurb, kit.q, kit.e, kit.shift, kit.ult], 18, false)
	blurb.position = Vector2(68, 560)
	blurb.add_theme_color_override("font_color", Color(0.94, 0.91, 0.84))
	add_child(blurb)
	var back := _nav("BACK", func(): _go("home"))
	back.position = Vector2(68, 680)
	add_child(back)


func _multi_screen() -> void:
	_heading("LAN 1V1")
	var note := _label("Host authoritative. Same network only. No online matchmaking.", 18, false)
	note.position = Vector2(68, 190)
	note.add_theme_color_override("font_color", Color(0.92, 0.88, 0.8))
	add_child(note)
	var host := _nav("HOST", func(): Game.host_lan())
	host.position = Vector2(68, 250)
	add_child(host)
	address_field = LineEdit.new()
	address_field.text = Game.join_address
	address_field.position = Vector2(68, 320)
	address_field.custom_minimum_size = Vector2(280, 40)
	if font_body:
		address_field.add_theme_font_override("font", font_body)
	add_child(address_field)
	var join := _nav("JOIN", func(): Game.join_lan(address_field.text))
	join.position = Vector2(68, 376)
	add_child(join)
	var back := _nav("BACK", func(): _go("play"))
	back.position = Vector2(68, 450)
	add_child(back)


func _heading(text: String) -> void:
	var title := _label(text, 64, true)
	title.position = Vector2(62, 72)
	title.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86))
	title.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.03))
	title.add_theme_constant_override("outline_size", 12)
	add_child(title)


func _go(next: String) -> void:
	screen = next
	_rebuild()


func _open_settings() -> void:
	if settings_panel != null:
		return
	settings_panel = SettingsPanel.new()
	add_child(settings_panel)
	settings_panel.set_anchors_preset(PRESET_CENTER)
	settings_panel.closed.connect(func():
		settings_panel.queue_free()
		settings_panel = null
	)
	await get_tree().process_frame
	var size := settings_panel.get_combined_minimum_size()
	settings_panel.offset_left = -size.x * 0.5
	settings_panel.offset_right = size.x * 0.5
	settings_panel.offset_top = -size.y * 0.5
	settings_panel.offset_bottom = size.y * 0.5


func _nav(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(320, 48)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if font_title:
		button.add_theme_font_override("font", font_title)
	button.add_theme_font_size_override("font_size", 26)
	button.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84))
	button.add_theme_color_override("font_hover_color", Color(0.08, 0.07, 0.06))
	button.add_theme_color_override("font_pressed_color", Color(0.08, 0.07, 0.06))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.05, 0.05, 0.05, 0.0)
	normal.content_margin_left = 8
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.93, 0.89, 0.8, 0.92)
	hover.content_margin_left = 16
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", normal)
	button.pressed.connect(func():
		AudioDirector.play_ui()
		callback.call()
	)
	return button


func _label(text: String, size: int, title: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84))
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02))
	label.add_theme_constant_override("outline_size", 8)
	if title and font_title:
		label.add_theme_font_override("font", font_title)
	elif font_body:
		label.add_theme_font_override("font", font_body)
	return label
