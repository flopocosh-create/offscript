extends Control

const UiKit := preload("res://scripts/ui/ui_kit.gd")
const MATCH_SCENE := "res://scenes/match.tscn"

var progress_bar: ProgressBar
var status_label: Label
var started := false
var finished := false
var shown_for := 0.0
const MIN_SHOW := 1.4


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	theme = UiKit.chrome_theme()
	_build()
	var err := ResourceLoader.load_threaded_request(MATCH_SCENE)
	if err != OK:
		status_label.text = "Could not start the reel."
		return
	started = true


func _process(delta: float) -> void:
	if not started or finished:
		return
	shown_for += delta
	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(MATCH_SCENE, progress)
	if progress.size() > 0:
		progress_bar.value = float(progress[0]) * 100.0
	var loaded := float(progress[0]) if progress.size() > 0 else 0.0
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		loaded = 1.0
	# The reel can finish before the painting has been on screen. Keep the bar
	# moving with the time the loading screen is actually up, and never ahead of the load.
	var shown := clampf(shown_for / MIN_SHOW, 0.0, 1.0)
	var amount := minf(loaded, shown)
	progress_bar.value = amount * 100.0
	status_label.text = "Loading the reel.  %d%%" % int(round(amount * 100.0))
	match status:
		ResourceLoader.THREAD_LOAD_LOADED:
			if shown_for < MIN_SHOW:
				return
			finished = true
			var packed: PackedScene = ResourceLoader.load_threaded_get(MATCH_SCENE)
			get_tree().change_scene_to_packed(packed)
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			finished = true
			status_label.text = "The reel did not load."


func _build() -> void:
	var painting := TextureRect.new()
	painting.texture = load("res://assets/art/pleasantville_loading.jpg")
	painting.set_anchors_preset(PRESET_FULL_RECT)
	painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	painting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	painting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(painting)

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.015, 0.01, 0.28)
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var vignette := TextureRect.new()
	vignette.texture = load("res://assets/ui/vignette.png")
	vignette.set_anchors_preset(PRESET_FULL_RECT)
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)

	var title := Label.new()
	title.text = "OFFSCRIPT"
	UiKit.style_label(title, 88, true, false)
	title.add_theme_color_override("font_color", Color(0.90, 0.74, 0.38))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_left = 0.2
	title.anchor_right = 0.8
	title.anchor_top = 0.06
	title.offset_bottom = 100
	add_child(title)

	var kicker := Label.new()
	kicker.text = "NOW SHOWING  ·  PLEASANTVILLE"
	UiKit.style_label(kicker, 24, false, false)
	kicker.add_theme_color_override("font_color", UiKit.BRASS)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker.anchor_left = 0.2
	kicker.anchor_right = 0.8
	kicker.anchor_top = 0.06
	kicker.offset_top = 96
	kicker.offset_bottom = 132
	add_child(kicker)

	var plate := PanelContainer.new()
	plate.anchor_left = 0.5
	plate.anchor_right = 0.5
	plate.anchor_top = 1.0
	plate.anchor_bottom = 1.0
	plate.offset_left = -320
	plate.offset_right = 320
	plate.offset_top = -148
	plate.offset_bottom = -36
	plate.add_theme_stylebox_override("panel", UiKit.chrome_panel_card())
	add_child(plate)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	plate.add_child(col)

	status_label = Label.new()
	status_label.text = "Loading the reel."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.style_label(status_label, 28, false, true)
	if UiKit.font_number:
		status_label.add_theme_font_override("font", UiKit.font_number)
	col.add_child(status_label)

	progress_bar = ProgressBar.new()
	progress_bar.min_value = 0.0
	progress_bar.max_value = 100.0
	progress_bar.value = 0.0
	progress_bar.show_percentage = false
	progress_bar.custom_minimum_size = Vector2(0, 22)
	progress_bar.add_theme_stylebox_override("background", UiKit.chrome_nine("bar_slider_track.png", 4, 3, 4, 3, Vector4(2, 2, 2, 2)))
	progress_bar.add_theme_stylebox_override("fill", UiKit.chrome_nine("bar_slider_fill.png", 4, 3, 4, 3, Vector4(2, 2, 2, 2)))
	col.add_child(progress_bar)
