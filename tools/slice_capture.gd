extends SceneTree

## Launch the vertical slice, walk a few steps, fire, and save viewport shots.

const OUT_DIR := "/cursor/stores/bc-457d7853-a34c-479d-8c52-2d94aed08313/media/day-shift/slice"

var match_node: Node
var frames := 0
var stage := 0
var ammo_before := -1


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	DisplayServer.window_set_size(Vector2i(1440, 860))
	var game := root.get_node("Game")
	game.hero = "Racket"
	game.mode = game.Mode.SLICE
	change_scene_to_file("res://scenes/match.tscn")


func _process(_delta: float) -> bool:
	frames += 1
	if match_node == null:
		match_node = current_scene
		if match_node == null or match_node.get("local_player") == null:
			match_node = null
			return false
	var player = match_node.local_player
	if player == null:
		return false

	if stage == 0 and frames > 48:
		_shot("01-street-spawn.png")
		print("RENDERER ", RenderingServer.get_current_rendering_method(), " ", RenderingServer.get_video_adapter_name())
		print("GUN ", player.kit.gun, " HERO ", player.hero_name)
		var gun: Node = player.get_node_or_null("HeadPivot/Camera3D/ViewGun/Weapon")
		print("VIEWMODEL ", gun.scene_file_path if gun else "missing")
		stage = 1
	elif stage == 1 and frames > 56:
		# Sidewalk facade pass. Look along the left walk so the blue door,
		# timber front, and shop windows share the frame with the tiled walk.
		player.global_position = Vector3(-7.15, 0.12, 7.4)
		player.yaw = deg_to_rad(58.0)
		player.pitch = deg_to_rad(3.0)
		stage = 2
	elif stage == 2 and frames > 64:
		_shot("06-facade.png")
		print("FACADE_POS ", player.global_position)
		player.global_position = Vector3(0.0, 0.12, 15.5)
		player.yaw = 0.0
		player.pitch = 0.0
		stage = 3
	elif stage == 3 and frames > 72:
		ammo_before = player.ammo
		Input.action_press("fire")
		stage = 4
	elif stage == 4 and frames > 82:
		Input.action_release("fire")
		print("SHOT_AMMO before=", ammo_before, " after=", player.ammo)
		_shot("02-fire-feedback.png")
		stage = 5
		Input.action_press("move_forward")
	elif stage == 5 and frames > 116:
		Input.action_release("move_forward")
		player.yaw = deg_to_rad(28.0)
		player.pitch = deg_to_rad(-4.0)
		print("WALK_POS ", player.global_position)
		_shot("03-walk-street.png")
		stage = 6
	elif stage == 6 and frames > 126:
		player.yaw = deg_to_rad(-36.0)
		player.pitch = deg_to_rad(6.0)
		_shot("04-lamp-shadows.png")
		stage = 7
	elif stage == 7 and frames > 136:
		player.yaw = 0.0
		player.pitch = deg_to_rad(-8.0)
		# Look toward a stand-in so the imported Racket body is in frame.
		player.yaw = deg_to_rad(8.0)
		_shot("05-racket-targets.png")
		stage = 8
	elif stage == 8 and frames > 146:
		print("SLICE_CAPTURE_OK fps=", Engine.get_frames_per_second())
		quit()
		return true
	return false


func _shot(filename: String) -> void:
	var image := get_root().get_viewport().get_texture().get_image()
	var path := OUT_DIR.path_join(filename)
	image.save_png(path)
	print("WROTE ", path)
