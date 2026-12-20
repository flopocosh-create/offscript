extends SceneTree

## Windowed practice-range pass. Saves measured screenshots and frame timing.

const OUT := "/cursor/stores/bc-457d7853-a34c-479d-8c52-2d94aed08313/media/physics"


func _initialize() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(OUT)
	var game = root.get_node("Game")
	game.mode = game.Mode.RANGE
	game.hero = "Racket"
	var err := change_scene_to_file("res://scenes/match.tscn")
	if err != OK:
		push_error("match scene failed")
		quit(1)
		return
	await _settle(1.2)
	var match_node := current_scene
	var player = match_node.local_player
	_save("01-range-spawn.png")
	await _profile("spawn")

	player.global_position = Vector3(12.5, 0.25, 6.3)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-8.0)
	player.velocity = Vector3.ZERO
	player._apply_look(0.0)
	Input.action_press("move_forward")
	var stair_peak: float = player.global_position.y
	for i in 50:
		await physics_frame
		stair_peak = max(stair_peak, player.global_position.y)
	Input.action_release("move_forward")
	player.global_position = Vector3(12.5, 0.25, 7.1)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-16.0)
	player.velocity = Vector3.ZERO
	player._apply_look(0.0)
	await _settle(0.2)
	print("PLAY_STAIRS peak=", stair_peak, " pos=", player.global_position)
	_save("02-stairs.png")

	player.global_position = Vector3(-13.0, 0.3, 6.4)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-6.0)
	player.velocity = Vector3.ZERO
	player._apply_look(0.0)
	Input.action_press("move_forward")
	var slope_peak: float = player.global_position.y
	for i in 45:
		await physics_frame
		slope_peak = max(slope_peak, player.global_position.y)
	Input.action_release("move_forward")
	player.yaw = PI
	player.pitch = deg_to_rad(-22.0)
	player._apply_look(0.0)
	await _settle(0.2)
	print("PLAY_SLOPE peak=", slope_peak, " pos=", player.global_position, " floor=", player.is_on_floor())
	_save("03-slope.png")

	var lift = match_node.world.moving_platform
	player.global_position = lift.global_position + Vector3(0, 0.3, 0)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-28.0)
	player.velocity = Vector3.ZERO
	player._apply_look(0.0)
	var ride_start: Vector3 = player.global_position
	for i in 36:
		await physics_frame
	print("PLAY_RIDE dx=", player.global_position.x - ride_start.x, " lift_x=", lift.global_position.x, " floor=", player.is_on_floor())
	_save("04-platform.png")

	var crate = match_node.world.get_node_or_null("CRATE")
	player.global_position = Vector3(-16.5, 0.2, 6.0)
	player.yaw = 0.0
	player.pitch = _pitch_to(player, crate, 0.45)
	player._apply_look(0.0)
	player.ammo = player.MAG_SIZE
	player.reloading = 0.0
	for i in 4:
		player.fire_cd = 0.0
		player._fire()
		await physics_frame
	await _settle(0.25)
	var debris_live := 0
	if match_node.world.debris_pool != null:
		debris_live = match_node.world.debris_pool.live_count()
	print("PLAY_PROP broken=", crate.broken, " debris=", debris_live)
	_save("05-destructible.png")

	var near = _find(match_node, "NEAR")
	player.global_position = Vector3(0, 0.2, 0)
	player.yaw = 0.0
	player.pitch = _pitch_to(player, near, 1.05)
	player._apply_look(0.0)
	player.ammo = player.MAG_SIZE
	player.fire_cd = 0.0
	player.shot_index = 0
	var before: float = near.health
	player._fire()
	await physics_frame
	print("PLAY_SHOT drop=", before - near.health, " pitch=", player.pitch)
	_save("06-crosshair-shot.png")
	await _profile("range")
	print("PLAY_OK")
	quit(0)


func _settle(seconds: float) -> void:
	await process_frame
	await create_timer(seconds).timeout
	for i in 6:
		await process_frame


func _save(name: String) -> void:
	var image := root.get_viewport().get_texture().get_image()
	var path := OUT.path_join(name)
	image.save_png(path)
	print("WROTE ", path, " size=", image.get_width(), "x", image.get_height())


func _profile(label: String) -> void:
	var fps_sum := 0.0
	var process_sum := 0.0
	var physics_sum := 0.0
	var samples := 30
	for i in samples:
		await process_frame
		fps_sum += Engine.get_frames_per_second()
		process_sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		physics_sum += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	print(
		"PROFILE ", label,
		" fps=", fps_sum / float(samples),
		" process_ms=", process_sum / float(samples),
		" physics_ms=", physics_sum / float(samples),
		" draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" objects=", Performance.get_monitor(Performance.OBJECT_COUNT),
		" ticks=", Engine.physics_ticks_per_second,
		" interp=", ProjectSettings.get_setting("physics/common/physics_interpolation")
	)


func _pitch_to(player: Node, target: Node, height: float) -> float:
	var from: Vector3 = player.eye_position()
	var to: Vector3 = target.global_position + Vector3(0, height, 0)
	var delta: Vector3 = to - from
	return atan2(delta.y, Vector2(delta.x, delta.z).length())


func _find(match_node: Node, target_name: String) -> Node:
	for fighter in match_node.fighters:
		if str(fighter.name) == target_name or str(fighter.display_name).replace(" ", "_") == target_name:
			return fighter
	return null
