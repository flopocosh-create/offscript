extends PanelContainer

signal closed

func _ready() -> void:
	custom_minimum_size = Vector2(540, 640)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.9, 0.87, 0.78, 0.97)
	style.border_color = Color(0.06, 0.06, 0.06)
	style.set_border_width_all(2)
	add_theme_stylebox_override("panel", style)
	_build()


func _build() -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)

	var title := Label.new()
	title.text = "PROJECTION SETTINGS"
	title.add_theme_font_size_override("font_size", 26)
	col.add_child(title)

	_slider(col, "Mouse sensitivity", Settings.mouse_sensitivity, 0.04, 0.35, func(v): Settings.mouse_sensitivity = v)
	_slider(col, "Field of view", Settings.fov, 70.0, 110.0, func(v): Settings.fov = v)
	_slider(col, "Master volume", Settings.master_volume, 0.0, 1.0, func(v): Settings.master_volume = v)
	_slider(col, "Sound effects", Settings.sfx_volume, 0.0, 1.0, func(v): Settings.sfx_volume = v)
	_slider(col, "Music", Settings.music_volume, 0.0, 1.0, func(v): Settings.music_volume = v)
	_slider(col, "Voice", Settings.voice_volume, 0.0, 1.0, func(v): Settings.voice_volume = v)
	_choice(col, "Difficulty", ["Easy", "Normal", "Hard"], Settings.difficulty, func(v): Settings.difficulty = v)
	_choice(col, "Graphics", ["Low", "High"], Settings.graphics_quality, func(v): Settings.graphics_quality = v)
	_check(col, "Fullscreen", Settings.fullscreen, func(v): Settings.fullscreen = v)
	_check(col, "Invert vertical look", Settings.invert_y, func(v): Settings.invert_y = v)
	_check(col, "Film grain", Settings.film_grain, func(v): Settings.film_grain = v)
	_check(col, "Show frame rate", Settings.show_fps, func(v): Settings.show_fps = v)
	_check(col, "Camera shake", Settings.camera_shake, func(v): Settings.camera_shake = v)
	_check(col, "FOV motion", Settings.fov_motion, func(v): Settings.fov_motion = v)

	var close := Button.new()
	close.text = "APPLY AND CLOSE"
	close.pressed.connect(func():
		Settings.apply()
		AudioDirector.play_ui()
		closed.emit()
	)
	col.add_child(close)


func _slider(parent: Control, label: String, value: float, lo: float, hi: float, setter: Callable) -> void:
	var row := VBoxContainer.new()
	var caption := Label.new()
	caption.text = label
	row.add_child(caption)
	var slider := HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = 0.01 if hi <= 1.0 else 0.5
	slider.value = value
	slider.value_changed.connect(func(v):
		setter.call(v)
		Settings.apply()
	)
	row.add_child(slider)
	parent.add_child(row)


func _choice(parent: Control, label: String, options: Array, value: int, setter: Callable) -> void:
	var row := HBoxContainer.new()
	var caption := Label.new()
	caption.text = label
	caption.custom_minimum_size = Vector2(140, 0)
	row.add_child(caption)
	var box := OptionButton.new()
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
