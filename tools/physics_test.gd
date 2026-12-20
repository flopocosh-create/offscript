extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	await process_frame
	_check_engine()
	await _open_range()
	var match_node := current_scene
	if match_node == null or match_node.local_player == null:
		_fail("range did not load")
		_finish()
		return
	await _test_crosshair(match_node)
	await _test_jump(match_node)
	await _test_stairs(match_node)
	await _test_slope(match_node)
	await _test_platform(match_node)
	await _test_ride(match_node)
	await _test_destructible(match_node)
	await _test_recoil(match_node)
	var dist_60 := await _test_move_distance(match_node)
	await _benchmark_ticks(match_node, dist_60)
	_finish()


func _check_engine() -> void:
	var engine := str(ProjectSettings.get_setting("physics/3d/physics_engine"))
	var ticks := int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second"))
	var interp := bool(ProjectSettings.get_setting("physics/common/physics_interpolation"))
	print("JOLT engine=", engine, " ticks=", ticks, " interp=", interp, " runtime_ticks=", Engine.physics_ticks_per_second)
	if engine != "Jolt Physics":
		_fail("Jolt is not the 3D physics engine: %s" % engine)
	if ticks != 60 or Engine.physics_ticks_per_second != 60:
		_fail("physics tick is not 60 Hz")
	if not interp:
		_fail("physics interpolation is off")
	else:
		print("ENGINE_OK")


func _open_range() -> void:
	var game = root.get_node("Game")
	game.mode = game.Mode.RANGE
	game.hero = "Racket"
	var err := change_scene_to_file("res://scenes/match.tscn")
	if err != OK:
		_fail("match scene failed")
		return
	await process_frame
	await process_frame
	await create_timer(1.0).timeout


func _test_crosshair(match_node: Node) -> void:
	var player = match_node.local_player
	var near = _find(match_node, "NEAR")
	player.global_position = Vector3(0, 0.2, 0)
	player.yaw = 0.0
	player.pitch = _pitch_to(player, near, 1.05)
	player._apply_look(0.0)
	await physics_frame
	var cam_dir: Vector3 = -player.camera.global_transform.basis.z
	var aim: Vector3 = player.aim_direction()
	var align := cam_dir.dot(aim)
	player.ammo = player.MAG_SIZE
	player.fire_cd = 0.0
	player.shot_index = 0
	var before: float = near.health
	player._fire()
	await physics_frame
	var drop: float = before - near.health
	print("CROSSHAIR align=", align, " drop=", drop)
	if align < 0.999:
		_fail("camera and shot aim diverged, dot=%.4f" % align)
	elif abs(drop - player.BODY_DAMAGE) > 0.25:
		_fail("crosshair shot missed body, drop=%.2f" % drop)
	else:
		print("CROSSHAIR_OK")


func _test_jump(match_node: Node) -> void:
	var player = match_node.local_player
	player.global_position = Vector3(0, 0.2, 8)
	player.velocity = Vector3.ZERO
	await physics_frame
	await physics_frame
	var start_y: float = player.global_position.y
	Input.action_press("jump")
	await physics_frame
	Input.action_release("jump")
	var peak := start_y
	for i in 24:
		await physics_frame
		peak = max(peak, player.global_position.y)
	print("JUMP start=", start_y, " peak=", peak)
	if peak < start_y + 0.7:
		_fail("jump height too small, peak=%.2f" % peak)
	else:
		print("JUMP_OK")


func _test_stairs(match_node: Node) -> void:
	var player = match_node.local_player
	player.global_position = Vector3(12.5, 0.25, 6.3)
	player.yaw = 0.0
	player.velocity = Vector3.ZERO
	player._apply_look(0.0)
	var start_y: float = player.global_position.y
	var peak := start_y
	Input.action_press("move_forward")
	for i in 50:
		await physics_frame
		peak = max(peak, player.global_position.y)
	Input.action_release("move_forward")
	print("STAIRS y=", player.global_position.y, " peak=", peak, " pos=", player.global_position)
	if peak < start_y + 0.35:
		_fail("stairs did not raise the player, peak=%.2f" % peak)
	else:
		print("STAIRS_OK")


func _test_slope(match_node: Node) -> void:
	var player = match_node.local_player
	player.global_position = Vector3(-13.0, 0.3, 6.4)
	player.yaw = 0.0
	player.velocity = Vector3.ZERO
	var peak: float = player.global_position.y
	Input.action_press("move_forward")
	for i in 45:
		await physics_frame
		peak = max(peak, player.global_position.y)
	Input.action_release("move_forward")
	print("SLOPE y=", player.global_position.y, " peak=", peak, " pos=", player.global_position, " floor=", player.is_on_floor())
	if peak < 0.45:
		_fail("slope did not raise the player, peak=%.2f" % peak)
	elif not player.is_on_floor():
		_fail("player left the slope")
	else:
		print("SLOPE_OK")


func _test_platform(match_node: Node) -> void:
	var lift = match_node.world.moving_platform
	if lift == null:
		_fail("moving platform missing")
		return
	var start: Vector3 = lift.global_position
	await create_timer(0.6).timeout
	var moved: float = lift.global_position.distance_to(start)
	print("PLATFORM moved=", moved, " pos=", lift.global_position)
	if moved < 0.25:
		_fail("moving platform stayed still")
	else:
		print("PLATFORM_OK")


func _test_destructible(match_node: Node) -> void:
	var player = match_node.local_player
	var crate = match_node.world.get_node_or_null("CRATE")
	if crate == null:
		_fail("crate missing")
		return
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
	var debris_live := 0
	if match_node.world.debris_pool != null:
		debris_live = match_node.world.debris_pool.live_count()
	print("PROP broken=", crate.broken, " debris=", debris_live)
	if not crate.broken:
		_fail("crate did not break")
	elif debris_live <= 0 or debris_live > 24:
		_fail("debris pool out of range, live=%d" % debris_live)
	else:
		print("PROP_OK")


func _test_ride(match_node: Node) -> void:
	var player = match_node.local_player
	var lift = match_node.world.moving_platform
	if lift == null:
		_fail("moving platform missing for ride")
		return
	player.global_position = lift.global_position + Vector3(0, 0.28, 0)
	player.velocity = Vector3.ZERO
	await physics_frame
	await physics_frame
	var start_x: float = player.global_position.x
	var lift_start: float = lift.global_position.x
	for i in 28:
		await physics_frame
	var player_dx: float = player.global_position.x - start_x
	var lift_dx: float = lift.global_position.x - lift_start
	print("RIDE player_dx=", player_dx, " lift_dx=", lift_dx, " y=", player.global_position.y, " floor=", player.is_on_floor())
	if abs(lift_dx) < 0.15:
		_fail("platform did not carry during ride")
	elif abs(player_dx - lift_dx) > 0.35:
		_fail("player did not ride the platform, player_dx=%.2f lift_dx=%.2f" % [player_dx, lift_dx])
	else:
		print("RIDE_OK")


func _test_recoil(match_node: Node) -> void:
	var player = match_node.local_player
	player.global_position = Vector3(0, 0.2, 0)
	player.yaw = 0.0
	player.pitch = 0.0
	player.recoil_pitch = 0.0
	player.recoil_yaw = 0.0
	player.shot_index = 0
	player.ammo = player.MAG_SIZE
	player.reloading = 0.0
	player.fire_cd = 0.0
	player._apply_look(0.0)
	player._fire()
	var kicked: float = player.pitch
	print("RECOIL pitch_after_shot=", kicked, " yaw=", player.yaw)
	if kicked <= 0.001:
		_fail("shot did not kick the camera")
		return
	player.want_fire = false
	for i in 24:
		await physics_frame
	print("RECOIL recovered_pitch=", player.pitch)
	if player.pitch > kicked * 0.45:
		_fail("recoil did not recover, pitch=%.4f" % player.pitch)
	else:
		print("RECOIL_OK")


func _test_move_distance(match_node: Node) -> float:
	var player = match_node.local_player
	player.global_position = Vector3(0, 0.2, 8)
	player.yaw = 0.0
	player.pitch = 0.0
	player.velocity = Vector3.ZERO
	player.wish = Vector2.ZERO
	await physics_frame
	var start: Vector3 = player.global_position
	var t0 := Time.get_ticks_msec()
	Input.action_press("move_forward")
	for i in 30:
		await physics_frame
	Input.action_release("move_forward")
	var moved: float = player.global_position.distance_to(start)
	print("MOVE_60HZ dist=", moved, " ticks=", Engine.physics_ticks_per_second, " elapsed_ms=", Time.get_ticks_msec() - t0, " speed=", Vector2(player.velocity.x, player.velocity.z).length())
	if moved < 2.0:
		_fail("60 Hz movement too short, dist=%.2f" % moved)
	else:
		print("MOVE_OK")
	return moved


func _benchmark_ticks(match_node: Node, dist_60: float) -> void:
	var player = match_node.local_player
	Engine.physics_ticks_per_second = 120
	await physics_frame
	await physics_frame
	print("BENCH ticks_now=", Engine.physics_ticks_per_second, " delta=", 1.0 / float(Engine.physics_ticks_per_second))
	player.global_position = Vector3(0, 0.2, 8)
	player.velocity = Vector3.ZERO
	player.wish = Vector2.ZERO
	await physics_frame
	var start: Vector3 = player.global_position
	var t0 := Time.get_ticks_msec()
	Input.action_press("move_forward")
	for i in 60:
		await physics_frame
	Input.action_release("move_forward")
	var elapsed_ms := Time.get_ticks_msec() - t0
	var moved_120: float = player.global_position.distance_to(start)
	print("MOVE_120HZ elapsed_ms=", elapsed_ms)
	var ticks_during := Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = 60
	print("MOVE_120HZ dist=", moved_120, " ticks=", ticks_during, " vs_60=", dist_60)
	# Half a second at 120 Hz should cover a similar distance to 30 frames at 60 Hz.
	if moved_120 < 2.0:
		_fail("120 Hz movement too short, dist=%.2f" % moved_120)
	elif abs(moved_120 - dist_60) > 0.35:
		_fail("movement changed with physics tick, 60Hz=%.2f 120Hz=%.2f" % [dist_60, moved_120])
	else:
		print("TICK_BENCH_OK")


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


func _fail(message: String) -> void:
	failures.append(message)
	push_error(message)


func _finish() -> void:
	if failures.is_empty():
		print("PHYSICS_OK")
		quit(0)
	else:
		print("PHYSICS_FAIL ", failures)
		quit(1)
