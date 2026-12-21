extends Node

const PATH := "user://offscript_settings.cfg"

var mouse_sensitivity := 0.12
var fov := 88.0
var master_volume := 0.85
var sfx_volume := 0.9
var music_volume := 0.55
var voice_volume := 0.8
var fullscreen := false
var invert_y := false
var film_grain := true
var show_fps := false
var camera_shake := true
var fov_motion := true
var difficulty := 1
var graphics_quality := 0

func _ready() -> void:
	_ensure_inputs()
	_ensure_buses()
	load_settings()
	apply()


func _ensure_buses() -> void:
	for bus_name in ["SFX", "Music", "Voice"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")


func _ensure_inputs() -> void:
	_key("move_forward", KEY_W)
	_key("move_back", KEY_S)
	_key("move_left", KEY_A)
	_key("move_right", KEY_D)
	_key("jump", KEY_SPACE)
	_key("reload", KEY_R)
	_key("ability_q", KEY_Q)
	_key("ability_e", KEY_E)
	_key("ability_shift", KEY_SHIFT)
	_key("ultimate", KEY_F)
	_key("melee", KEY_V)
	_key("scoreboard", KEY_TAB)
	_key("pause", KEY_ESCAPE)
	_mouse("fire", MOUSE_BUTTON_LEFT)


func _key(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for existing in InputMap.action_get_events(action):
		if existing is InputEventKey and existing.physical_keycode == keycode:
			return
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)


func _mouse(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for existing in InputMap.action_get_events(action):
		if existing is InputEventMouseButton and existing.button_index == button:
			return
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity))
	fov = float(cfg.get_value("video", "fov", fov))
	fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))
	invert_y = bool(cfg.get_value("controls", "invert_y", invert_y))
	film_grain = bool(cfg.get_value("video", "film_grain", film_grain))
	show_fps = bool(cfg.get_value("video", "show_fps", show_fps))
	camera_shake = bool(cfg.get_value("video", "camera_shake", camera_shake))
	fov_motion = bool(cfg.get_value("video", "fov_motion", fov_motion))
	graphics_quality = int(cfg.get_value("video", "graphics_quality", graphics_quality))
	difficulty = int(cfg.get_value("game", "difficulty", difficulty))
	master_volume = float(cfg.get_value("audio", "master", master_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx", sfx_volume))
	music_volume = float(cfg.get_value("audio", "music", music_volume))
	voice_volume = float(cfg.get_value("audio", "voice", voice_volume))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "film_grain", film_grain)
	cfg.set_value("video", "show_fps", show_fps)
	cfg.set_value("video", "camera_shake", camera_shake)
	cfg.set_value("video", "fov_motion", fov_motion)
	cfg.set_value("video", "graphics_quality", graphics_quality)
	cfg.set_value("game", "difficulty", difficulty)
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "voice", voice_volume)
	cfg.save(PATH)


func apply() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(max(master_volume, 0.0001)))
	_bus("SFX", sfx_volume)
	_bus("Music", music_volume)
	_bus("Voice", voice_volume)
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	save_settings()


func _bus(bus_name: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index != -1:
		AudioServer.set_bus_volume_db(index, linear_to_db(max(value, 0.0001)))
