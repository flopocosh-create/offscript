extends Control

const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")

var font_body: Font
var font_title: Font
var address_field: LineEdit
var settings_panel: PanelContainer
var status: Label

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	font_body = load("res://assets/fonts/SpecialElite-Regular.ttf")
	font_title = load("res://assets/fonts/Rye-Regular.ttf")
	AudioDirector.play_music("music_menu")
	_build()


func _build() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/art/keyart.jpg")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.75, 0.75, 0.75)
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.05, 0.05, 0.28)
	shade.set_anchors_preset(PRESET_FULL_RECT)
	add_child(shade)

	var grain := ColorRect.new()
	grain.set_anchors_preset(PRESET_FULL_RECT)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grain_mat := ShaderMaterial.new()
	grain_mat.shader = load("res://shaders/grain.gdshader")
	grain.material = grain_mat
	add_child(grain)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(PRESET_LEFT_WIDE)
	panel.offset_left = 36
	panel.offset_top = 28
	panel.offset_right = 520
	panel.offset_bottom = -28
	panel.anchor_right = 0
	panel.anchor_bottom = 1
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.91, 0.89, 0.83, 0.94)
	style.border_color = Color(0.05, 0.05, 0.05)
	style.set_border_width_all(4)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scroll.add_child(col)

	var studio := Label.new()
	studio.text = "CHARKOAL STUDIOS"
	_style(studio, 16, false)
	col.add_child(studio)

	var title := Label.new()
	title.text = "OFFSCRIPT"
	_style(title, 52, true)
	col.add_child(title)

	var tag := Label.new()
	tag.text = "You were never supposed to leave the frame."
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style(tag, 18, false)
	col.add_child(tag)

	var blurb := Label.new()
	blurb.text = "Racket is loose in Pleasantville. First to 10 eliminations keeps the reel."
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style(blurb, 16, false)
	col.add_child(blurb)

	col.add_child(_button("PLAY THE DUEL", func(): Game.start_duel()))
	col.add_child(_button("NEIGHBORHOOD BRAWL", func(): Game.start_brawl()))
	col.add_child(_button("HOST A 1V1", func(): Game.host_lan()))

	address_field = LineEdit.new()
	address_field.placeholder_text = "Rival address, for example 127.0.0.1"
	address_field.text = "127.0.0.1"
	address_field.custom_minimum_size = Vector2(0, 36)
	col.add_child(address_field)
	col.add_child(_button("JOIN A 1V1", func(): Game.join_lan(address_field.text)))
	col.add_child(_button("SETTINGS", _open_settings))
	col.add_child(_button("QUIT", func(): get_tree().quit()))

	status = Label.new()
	status.text = "WASD move   ·   mouse aim   ·   click fire   ·   R reload\nQ sidestep   ·   E cooked books   ·   Shift getaway   ·   F ultimate\nV melee   ·   Tab scoreboard   ·   Esc pause"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style(status, 14, false)
	col.add_child(status)

	var footer := Label.new()
	footer.text = "Vertical slice  ·  Pleasantville  ·  Racket"
	footer.set_anchors_preset(PRESET_BOTTOM_LEFT)
	footer.position = Vector2(52, -48)
	footer.anchor_top = 1.0
	footer.anchor_bottom = 1.0
	footer.offset_top = -46
	footer.offset_bottom = -16
	_style(footer, 16, false)
	footer.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	add_child(footer)


func _open_settings() -> void:
	if settings_panel != null:
		return
	settings_panel = SettingsPanel.new()
	settings_panel.set_anchors_preset(PRESET_CENTER)
	add_child(settings_panel)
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


func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 42)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if font_body:
		button.add_theme_font_override("font", font_body)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color(0.08, 0.08, 0.08))
	button.add_theme_color_override("font_hover_color", Color(0.08, 0.08, 0.08))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.82, 0.8, 0.74)
	normal.border_color = Color(0.08, 0.08, 0.08)
	normal.set_border_width_all(2)
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover := normal.duplicate()
	hover.bg_color = Color(0.72, 0.68, 0.62)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.pressed.connect(func():
		AudioDirector.play_ui()
		callback.call()
	)
	return button


func _style(label: Label, size: int, title: bool) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.07, 0.07, 0.07))
	if title and font_title:
		label.add_theme_font_override("font", font_title)
	elif font_body:
		label.add_theme_font_override("font", font_body)
