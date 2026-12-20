extends PanelContainer

signal closed

func _ready() -> void:
	custom_minimum_size = Vector2(520, 460)
	_build()


func _build() -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	margin.add_child(col)

	var title := Label.new()
	title.text = "PROJECTION SETTINGS"
	title.add_theme_font_size_override("font_size", 28)
	col.add_child(title)

	_slider(col, "Mouse sensitivity", Settings.mouse_sensitivity, 0.04, 0.35, func(v): Settings.mouse_sensitivity = v)
	_slider(col, "Field of view", Settings.fov, 70.0, 110.0, func(v): Settings.fov = v)
	_slider(col, "Master volume", Settings.master_volume, 0.0, 1.0, func(v): Settings.master_volume = v)
	_slider(col, "Sound effects", Settings.sfx_volume, 0.0, 1.0, func(v): Settings.sfx_volume = v)
	_slider(col, "Music", Settings.music_volume, 0.0, 1.0, func(v): Settings.music_volume = v)
	_check(col, "Fullscreen", Settings.fullscreen, func(v): Settings.fullscreen = v)
	_check(col, "Invert vertical look", Settings.invert_y, func(v): Settings.invert_y = v)
	_check(col, "Film grain", Settings.film_grain, func(v): Settings.film_grain = v)
	_check(col, "Show frame rate", Settings.show_fps, func(v): Settings.show_fps = v)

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


func _check(parent: Control, label: String, value: bool, setter: Callable) -> void:
	var box := CheckBox.new()
	box.text = label
	box.button_pressed = value
	box.toggled.connect(func(v):
		setter.call(v)
		Settings.apply()
	)
	parent.add_child(box)
