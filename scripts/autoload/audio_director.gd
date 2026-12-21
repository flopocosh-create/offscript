extends Node

const MAX_VOICES := 28
const FOOTSTEPS := ["footstep", "footstep_a", "footstep_b", "footstep_c"]

var _streams: Dictionary = {}
var _music: AudioStreamPlayer
var _ui: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _voices := 0


func _ready() -> void:
	for name in [
		"gunshot", "gun_tommy", "gun_scatter", "gun_needle", "gun_sprayer",
		"ricochet", "impact", "reload", "hit", "headshot", "elim",
		"footstep", "footstep_a", "footstep_b", "footstep_c",
		"dash", "ui", "ui_hover", "ui_confirm", "pickup", "ult", "empty",
		"jump", "land", "melee", "hitmark", "headshot_mark",
		"music_menu", "music_match", "ambience", "ambience_range"
	]:
		var path := "res://assets/audio/%s.wav" % name
		if ResourceLoader.exists(path):
			_streams[name] = load(path)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	_ui = AudioStreamPlayer.new()
	_ui.bus = "SFX"
	add_child(_ui)
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = "SFX"
	_ambience.volume_db = -12.0
	add_child(_ambience)


func play_ambience() -> void:
	var bed := "ambience"
	if Game.mode == Game.Mode.RANGE and _streams.has("ambience_range"):
		bed = "ambience_range"
	if not _streams.has(bed):
		return
	var stream: AudioStream = _streams[bed]
	_arm_loop(stream)
	if _ambience.playing and _ambience.stream == stream:
		return
	_ambience.stream = stream
	_ambience.play()


func stop_ambience() -> void:
	if _ambience:
		_ambience.stop()
		_ambience.stream = null


func play_music(name: String) -> void:
	if not _streams.has(name):
		return
	var stream: AudioStream = _streams[name]
	_arm_loop(stream)
	if _music.stream == stream and _music.playing:
		return
	_music.stream = stream
	_music.play()


func stop_music() -> void:
	if _music:
		_music.stop()
		_music.stream = null


func shutdown() -> void:
	stop_music()
	stop_ambience()
	if _ambience:
		_ambience.stream = null
	if _ui:
		_ui.stop()
		_ui.stream = null
	for child in get_children():
		if child is AudioStreamPlayer:
			(child as AudioStreamPlayer).stop()
			(child as AudioStreamPlayer).stream = null
		elif child is AudioStreamPlayer3D:
			(child as AudioStreamPlayer3D).stop()
			(child as AudioStreamPlayer3D).stream = null


func _exit_tree() -> void:
	shutdown()


func play(name: String, pitch := 1.0, volume_db := 0.0) -> void:
	_play_2d(_resolve(name), pitch, volume_db)


func play_ui() -> void:
	play("ui", randf_range(0.96, 1.04), -3.0)


func play_ui_confirm() -> void:
	play("ui_confirm", randf_range(0.98, 1.02), -2.0)


func play_weapon(gun_name: String, at: Vector3, local_shot: bool) -> void:
	var key := "gun_%s" % gun_name
	if not _streams.has(key):
		key = "gunshot"
	var pitch := randf_range(0.95, 1.05)
	if local_shot:
		play(key, pitch, 0.0)
	else:
		play_at(key, at, pitch, -1.0)


func play_footstep(at: Vector3, local_step: bool) -> void:
	var key: String = FOOTSTEPS[randi() % FOOTSTEPS.size()]
	var pitch := randf_range(0.9, 1.12)
	if local_step:
		play(key, pitch, -7.0)
	else:
		play_at(key, at, pitch, -3.5)


func play_at(name: String, at: Vector3, pitch := 1.0, volume_db := 0.0) -> void:
	var key := _resolve(name)
	if not _streams.has(key):
		return
	if _voices >= MAX_VOICES and key.begins_with("footstep"):
		return
	var player := AudioStreamPlayer3D.new()
	player.bus = "SFX"
	player.stream = _streams[key]
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.unit_size = 7.5
	player.max_distance = 52.0
	player.attenuation_filter_cutoff_hz = 4200.0
	var host := get_tree().current_scene
	if host == null:
		host = self
	host.add_child(player)
	player.global_position = at
	_voices += 1
	_release_when_done(player, player.stream)
	player.play()


func loaded_names() -> PackedStringArray:
	var names := PackedStringArray()
	for key in _streams.keys():
		names.append(str(key))
	names.sort()
	return names


func missing_from(required: PackedStringArray) -> PackedStringArray:
	var missing := PackedStringArray()
	for name in required:
		if not _streams.has(name) or _streams[name] == null:
			missing.append(name)
	return missing


func _play_2d(name: String, pitch: float, volume_db: float) -> void:
	if not _streams.has(name):
		return
	if _voices >= MAX_VOICES and name.begins_with("footstep"):
		return
	var player := AudioStreamPlayer.new()
	player.bus = "SFX"
	player.stream = _streams[name]
	player.pitch_scale = pitch
	player.volume_db = volume_db
	add_child(player)
	_voices += 1
	_release_when_done(player, player.stream)
	player.play()


func _resolve(name: String) -> String:
	if _streams.has(name):
		return name
	if name.begins_with("gun_") and _streams.has("gunshot"):
		return "gunshot"
	if name.begins_with("footstep") and _streams.has("footstep"):
		return "footstep"
	return name


func _release_when_done(player: Node, stream: AudioStream) -> void:
	var id := player.get_instance_id()
	var finish := _finish_voice.bind(id)
	if player.has_signal("finished"):
		player.finished.connect(finish)
	var pitch := 1.0
	if player.get("pitch_scale") != null:
		pitch = float(player.get("pitch_scale"))
	var length := 0.45
	if stream != null:
		length = maxf(stream.get_length(), 0.05) / maxf(pitch, 0.1) + 0.08
	get_tree().create_timer(length).timeout.connect(finish)


func _finish_voice(id: int) -> void:
	var player := instance_from_id(id)
	if player == null or not is_instance_valid(player):
		return
	if player.has_meta("released"):
		return
	player.set_meta("released", true)
	_voices = maxi(0, _voices - 1)
	player.queue_free()


func _arm_loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = -1
