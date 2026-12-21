extends PanelContainer

const UiKit := preload("res://scripts/ui/ui_kit.gd")

signal closed

func _ready() -> void:
	custom_minimum_size = Vector2(680, 860)
	theme = UiKit.chrome_theme()
	add_theme_stylebox_override("panel", UiKit.chrome_panel_card())
	_build()


func _build() -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	margin.add_child(col)

	var kicker := Label.new()
	kicker.text = "CHARKOAL STUDIOS  ·  PROJECTION BOOTH"
	UiKit.style_label(kicker, 13, false, true)
	kicker.add_theme_color_override("font_color", UiKit.RED)
	col.add_child(kicker)

	var title := Label.new()
	title.text = "PROJECTION SETTINGS"
	UiKit.style_label(title, 26, true, true)
	col.add_child(title)

	var scroll := ScrollContainer.new()
	scroll.name = "SettingsScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	col.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 3)
	scroll.add_child(body)

	_section(body, "CONTROLS")
	_slider(body, "Mouse sensitivity", Settings.mouse_sensitivity, 0.04, 0.35, func(v): Settings.mouse_sensitivity = v, false)
	_slider(body, "Field of view", Settings.fov, 70.0, 110.0, func(v): Settings.fov = v, true)
	_check(body, "Invert vertical look", Settings.invert_y, func(v): Settings.invert_y = v)
	_choice(body, "Difficulty", ["Easy", "Normal", "Hard"], Settings.difficulty, func(v): Settings.difficulty = v)

	_section(body, "AUDIO")
	_slider(body, "Master volume", Settings.master_volume, 0.0, 1.0, func(v): Settings.master_volume = v, false)
	_slider(body, "Sound effects", Settings.sfx_volume, 0.0, 1.0, func(v): Settings.sfx_volume = v, false)
	_slider(body, "Music", Settings.music_volume, 0.0, 1.0, func(v): Settings.music_volume = v, false)
	_slider(body, "Voice", Settings.voice_volume, 0.0, 1.0, func(v): Settings.voice_volume = v, false)

	_section(body, "PICTURE")
	_choice(body, "Graphics", ["Low", "High"], Settings.graphics_quality, func(v): Settings.graphics_quality = v)
	var picture := GridContainer.new()
	picture.columns = 2
	picture.add_theme_constant_override("h_separation", 18)
	picture.add_theme_constant_override("v_separation", 2)
	body.add_child(picture)
	_check(picture, "Fullscreen", Settings.fullscreen, func(v): Settings.fullscreen = v)
	_check(picture, "Film grain", Settings.film_grain, func(v): Settings.film_grain = v)
	_check(picture, "Show frame rate", Settings.show_fps, func(v): Settings.show_fps = v)
	_check(picture, "Camera shake", Settings.camera_shake, func(v): Settings.camera_shake = v)
	_check(picture, "FOV motion", Settings.fov_motion, func(v): Settings.fov_motion = v)

	var close := UiKit.chrome_menu_button("APPLY AND CLOSE", func():
		Settings.apply()
		closed.emit()
	, true)
	close.custom_minimum_size = Vector2(320, 48)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_child(close)


func _section(parent: Control, text: String) -> void:
	var label := Label.new()
	label.text = text
	UiKit.style_label(label, 16, true, true)
	label.add_theme_color_override("font_color", UiKit.RED)
	parent.add_child(label)


func _slider(parent: Control, label: String, value: float, lo: float, hi: float, setter: Callable, whole: bool) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	var head := HBoxContainer.new()
	var caption := Label.new()
	caption.text = label
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.style_label(caption, 15, false, true)
	head.add_child(caption)
	var readout := Label.new()
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.custom_minimum_size = Vector2(72, 0)
	UiKit.style_label(readout, 15, false, true)
	head.add_child(readout)
	row.add_child(head)
	var slider := HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = 1.0 if whole else (0.01 if hi <= 1.0 else 0.5)
	slider.value = value
	slider.custom_minimum_size = Vector2(0, 18)
	_write_readout(readout, value, hi, whole)
	slider.value_changed.connect(func(v):
		setter.call(v)
		_write_readout(readout, v, hi, whole)
		Settings.apply()
	)
	row.add_child(slider)
	parent.add_child(row)


func _write_readout(label: Label, value: float, hi: float, whole: bool) -> void:
	if whole:
		label.text = "%d" % int(round(value))
	elif hi <= 1.0:
		label.text = "%d%%" % int(round(value * 100.0))
	else:
		label.text = "%.2f" % value


func _choice(parent: Control, label: String, options: Array, value: int, setter: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var caption := Label.new()
	caption.text = label
	caption.custom_minimum_size = Vector2(140, 0)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.style_label(caption, 15, false, true)
	row.add_child(caption)
	var box := OptionButton.new()
	box.custom_minimum_size = Vector2(180, 40)
	box.size_flags_horizontal = Control.SIZE_SHRINK_END
	for option in options:
		box.add_item(option)
	box.selected = clamp(value, 0, options.size() - 1)
	box.item_selected.connect(func(index):
		setter.call(index)
		Settings.apply()
	)
	row.add_child(box)
	parent.add_child(row)


func _check(parent: Control, label: String, value: bool, setter: Callable) -> void:
	var box := CheckBox.new()
	box.text = label
	box.button_pressed = value
	box.toggled.connect(func(v):
		setter.call(v)
		Settings.apply()
	)
	parent.add_child(box)
