extends PanelContainer

const UiKit := preload("res://scripts/ui/ui_kit.gd")

signal closed

var section := "GRAPHICS"
var body: VBoxContainer
var opened := {}


func _ready() -> void:
	custom_minimum_size = Vector2(1180, 800)
	theme = UiKit.chrome_theme()
	add_theme_stylebox_override("panel", UiKit.chrome_panel_card())
	opened = _snapshot()
	_build()


func _build() -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)

	var title := Label.new()
	title.text = "SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.style_label(title, 52, true, true)
	title.add_theme_color_override("font_color", Color(0.45, 0.30, 0.10))
	col.add_child(title)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)

	var tabs := VBoxContainer.new()
	tabs.custom_minimum_size = Vector2(230, 0)
	tabs.add_theme_constant_override("separation", 8)
	row.add_child(tabs)
	for label in ["GRAPHICS", "CONTROLS", "AUDIO", "ACCESSIBILITY"]:
		tabs.add_child(_tab(label))

	var scroll := ScrollContainer.new()
	scroll.name = "SettingsScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	_fill()

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	col.add_child(actions)
	var apply := UiKit.chrome_menu_button("APPLY", func():
		Settings.apply()
		closed.emit()
	, true)
	apply.custom_minimum_size = Vector2(220, 64)
	actions.add_child(apply)
	var cancel := UiKit.chrome_menu_button("CANCEL", func():
		_restore(opened)
		Settings.apply()
		closed.emit()
	)
	cancel.custom_minimum_size = Vector2(220, 64)
	actions.add_child(cancel)
	var reset := UiKit.chrome_menu_button("RESTORE DEFAULTS", func():
		_restore(_defaults())
		Settings.apply()
		_rebuild_body()
	)
	reset.custom_minimum_size = Vector2(300, 64)
	actions.add_child(reset)


func _tab(label: String) -> Button:
	var active := section == label
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(230, 60)
	button.focus_mode = Control.FOCUS_NONE
	if UiKit.font_number:
		button.add_theme_font_override("font", UiKit.font_number)
	button.add_theme_font_size_override("font_size", 28)
	button.add_theme_color_override("font_color", UiKit.CREAM if active else UiKit.INK)
	button.add_theme_color_override("font_hover_color", UiKit.CREAM)
	button.add_theme_color_override("font_pressed_color", UiKit.INK)
	var style := UiKit.chrome_menu_gold() if active else UiKit.chrome_menu_ivory()
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", UiKit.chrome_menu_gold())
	button.add_theme_stylebox_override("pressed", UiKit.chrome_menu_ivory())
	button.add_theme_stylebox_override("focus", style)
	button.pressed.connect(func():
		AudioDirector.play_ui()
		section = label
		_rebuild_body()
		_refresh_tabs()
	)
	return button


func _refresh_tabs() -> void:
	# The tab row is the first child of the settings row.
	var margin := get_child(0)
	var col := margin.get_child(0)
	var row := col.get_child(1)
	var tabs := row.get_child(0)
	var index := 0
	for label in ["GRAPHICS", "CONTROLS", "AUDIO", "ACCESSIBILITY"]:
		var button := tabs.get_child(index) as Button
		var active: bool = section == label
		button.add_theme_color_override("font_color", UiKit.CREAM if active else UiKit.INK)
		var style := UiKit.chrome_menu_gold() if active else UiKit.chrome_menu_ivory()
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("focus", style)
		index += 1


func _rebuild_body() -> void:
	for child in body.get_children():
		child.queue_free()
	_fill()


func _fill() -> void:
	match section:
		"CONTROLS":
			_slider(body, "Mouse sensitivity", Settings.mouse_sensitivity, 0.04, 0.35, func(v): Settings.mouse_sensitivity = v, false)
			_check(body, "Invert vertical look", Settings.invert_y, func(v): Settings.invert_y = v)
			_choice(body, "Difficulty", ["Easy", "Normal", "Hard"], Settings.difficulty, func(v): Settings.difficulty = v)
		"AUDIO":
			_slider(body, "Master volume", Settings.master_volume, 0.0, 1.0, func(v): Settings.master_volume = v, false)
			_slider(body, "Sound effects", Settings.sfx_volume, 0.0, 1.0, func(v): Settings.sfx_volume = v, false)
			_slider(body, "Music", Settings.music_volume, 0.0, 1.0, func(v): Settings.music_volume = v, false)
			_slider(body, "Voice", Settings.voice_volume, 0.0, 1.0, func(v): Settings.voice_volume = v, false)
		"ACCESSIBILITY":
			_check(body, "Show frame rate", Settings.show_fps, func(v): Settings.show_fps = v)
			_check(body, "Camera shake", Settings.camera_shake, func(v): Settings.camera_shake = v)
			_check(body, "FOV motion", Settings.fov_motion, func(v): Settings.fov_motion = v)
			_check(body, "Film grain", Settings.film_grain, func(v): Settings.film_grain = v)
		_:
			_choice(body, "Display mode", ["Windowed", "Fullscreen"], 1 if Settings.fullscreen else 0, func(v): Settings.fullscreen = v == 1)
			_choice(body, "Graphics", ["Low", "High"], Settings.graphics_quality, func(v): Settings.graphics_quality = v)
			_slider(body, "Field of view", Settings.fov, 70.0, 110.0, func(v): Settings.fov = v, true)


func _slider(parent: Control, label: String, value: float, lo: float, hi: float, setter: Callable, whole: bool) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	var head := HBoxContainer.new()
	var caption := Label.new()
	caption.text = label
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.style_label(caption, 24, false, true)
	head.add_child(caption)
	var readout := Label.new()
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.custom_minimum_size = Vector2(72, 0)
	UiKit.style_label(readout, 24, false, true)
	if UiKit.font_number:
		readout.add_theme_font_override("font", UiKit.font_number)
	head.add_child(readout)
	row.add_child(head)
	var slider := HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = 1.0 if whole else (0.01 if hi <= 1.0 else 0.5)
	slider.value = value
	slider.custom_minimum_size = Vector2(0, 22)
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
	caption.custom_minimum_size = Vector2(180, 0)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiKit.style_label(caption, 24, false, true)
	row.add_child(caption)
	var box := OptionButton.new()
	box.custom_minimum_size = Vector2(240, 48)
	box.add_theme_font_size_override("font_size", 22)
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
	box.add_theme_font_size_override("font_size", 24)
	box.button_pressed = value
	box.toggled.connect(func(v):
		setter.call(v)
		Settings.apply()
	)
	parent.add_child(box)


func _snapshot() -> Dictionary:
	return {
		"mouse_sensitivity": Settings.mouse_sensitivity,
		"fov": Settings.fov,
		"invert_y": Settings.invert_y,
		"difficulty": Settings.difficulty,
		"master_volume": Settings.master_volume,
		"sfx_volume": Settings.sfx_volume,
		"music_volume": Settings.music_volume,
		"voice_volume": Settings.voice_volume,
		"fullscreen": Settings.fullscreen,
		"graphics_quality": Settings.graphics_quality,
		"film_grain": Settings.film_grain,
		"show_fps": Settings.show_fps,
		"camera_shake": Settings.camera_shake,
		"fov_motion": Settings.fov_motion,
	}


func _defaults() -> Dictionary:
	return {
		"mouse_sensitivity": 0.12,
		"fov": 88.0,
		"invert_y": false,
		"difficulty": 1,
		"master_volume": 0.85,
		"sfx_volume": 0.9,
		"music_volume": 0.55,
		"voice_volume": 0.8,
		"fullscreen": false,
		"graphics_quality": 0,
		"film_grain": true,
		"show_fps": false,
		"camera_shake": true,
		"fov_motion": true,
	}


func _restore(values: Dictionary) -> void:
	Settings.mouse_sensitivity = float(values.mouse_sensitivity)
	Settings.fov = float(values.fov)
	Settings.invert_y = bool(values.invert_y)
	Settings.difficulty = int(values.difficulty)
	Settings.master_volume = float(values.master_volume)
	Settings.sfx_volume = float(values.sfx_volume)
	Settings.music_volume = float(values.music_volume)
	Settings.voice_volume = float(values.voice_volume)
	Settings.fullscreen = bool(values.fullscreen)
	Settings.graphics_quality = int(values.graphics_quality)
	Settings.film_grain = bool(values.film_grain)
	Settings.show_fps = bool(values.show_fps)
	Settings.camera_shake = bool(values.camera_shake)
	Settings.fov_motion = bool(values.fov_motion)
