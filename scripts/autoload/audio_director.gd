extends Node

var _streams: Dictionary = {}
var _music: AudioStreamPlayer
var _ui: AudioStreamPlayer
var _ambience: AudioStreamPlayer

func _ready() -> void:
	for name in [
		"gunshot", "ricochet", "reload", "hit", "headshot", "elim", "footstep",
		"dash", "ui", "pickup", "ult", "empty", "jump", "land", "hitmark", "music_menu", "music_match", "ambience"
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
	_ambience.volume_db = -10.0
	add_child(_ambience)


func play_ambience() -> void:
	if not _streams.has("ambience"):
		return
	var stream: AudioStream = _streams["ambience"]
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = stream.data.size() / 2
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
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = stream.data.size() / 2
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


func play(name: String, pitch := 1.0) -> void:
	if not _streams.has(name):
		return
	var player := AudioStreamPlayer.new()
	player.bus = "SFX"
	player.stream = _streams[name]
	player.pitch_scale = pitch
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func play_ui() -> void:
	play("ui", randf_range(0.96, 1.04))


func play_at(name: String, at: Vector3, pitch := 1.0) -> void:
	if not _streams.has(name):
		return
	var player := AudioStreamPlayer3D.new()
	player.bus = "SFX"
	player.stream = _streams[name]
	player.pitch_scale = pitch
	player.unit_size = 8.0
	player.max_distance = 48.0
	var host := get_tree().current_scene
	if host == null:
		host = self
	host.add_child(player)
	player.global_position = at
	player.finished.connect(player.queue_free)
	player.play()
