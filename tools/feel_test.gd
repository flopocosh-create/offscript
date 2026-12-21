extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	await process_frame
	var ticks := int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second"))
	print("FEEL_TICKS ", ticks, " runtime=", Engine.physics_ticks_per_second)
	if ticks != 60 or Engine.physics_ticks_per_second != 60:
		_fail("physics tick is not 60 Hz")
	var game = root.get_node("Game")
	game.mode = game.Mode.RANGE
	game.hero = "Racket"
	change_scene_to_file("res://scenes/match.tscn")
	await process_frame
	await create_timer(0.9).timeout
	var match_node := current_scene
	if match_node == null or match_node.local_player == null:
		_fail("range did not load")
		_finish()
		return
	var player = match_node.local_player
	var settings = root.get_node("Settings")
	settings.camera_shake = true
	settings.fov_motion = true
	settings.fov = 88.0
	player.camera.fov = 88.0
	player.fov_shown = 88.0

	await _test_fire_tick(player)
	await _test_inertia(player)
	await _test_spring_recoil(player)
	await _test_crosshair(match_node, player)
	await _test_fov(player, settings)
	await _test_shake(player, settings)
	await _test_hit_marker(match_node, player)
	await _test_frame_pace()
	_finish()


func _test_fire_tick(player: Node) -> void:
	player.ammo = player.MAG_SIZE
	player.reloading = 0.0
	player.fire_cd = 0.0
	player.want_fire = false
	await physics_frame
	await physics_frame
	var before: int = player.ammo
	Input.action_press("fire")
	var fired_on := -1
	for i in 4:
		await physics_frame
		if player.ammo < before:
			fired_on = i + 1
			break
	Input.action_release("fire")
	await physics_frame
	print("FEEL_FIRE fired_on=", fired_on, " ammo=", player.ammo)
	if fired_on != 1:
		_fail("fire press waited past the existing tick, frame=%d" % fired_on)
	else:
		print("FIRE_TICK_OK")


func _test_inertia(player: Node) -> void:
	player.velocity = Vector3.ZERO
	player.look_delta = Vector2.ZERO
	player.gun_inertia = Vector2.ZERO
	player.gun_inertia_vel = Vector2.ZERO
	for i in 8:
		await process_frame
	var rest: Vector3 = player.view_gun.position
	player.look_delta = Vector2(40.0, -18.0)
	var kicked := Vector2.ZERO
	var moved: Vector3 = rest
	for i in 8:
		player.look_delta = Vector2(40.0, -18.0)
		await process_frame
		if player.gun_inertia.length() > kicked.length():
			kicked = player.gun_inertia
			moved = player.view_gun.position
	player.look_delta = Vector2.ZERO
	for i in 24:
		await process_frame
	var settled: Vector2 = player.gun_inertia
	print("FEEL_INERTIA rest=", rest, " moved=", moved, " kick=", kicked, " settled=", settled)
	if kicked.length() < 0.004:
		_fail("weapon inertia did not lag the look, %.4f" % kicked.length())
	elif settled.length() >= kicked.length():
		_fail("weapon inertia did not settle, kick=%.4f settled=%.4f" % [kicked.length(), settled.length()])
	else:
		print("INERTIA_OK")


func _test_spring_recoil(player: Node) -> void:
	player.pitch = 0.0
	player.yaw = 0.0
	player.recoil_pitch = 0.0
	player.recoil_yaw = 0.0
	player.recoil_pitch_vel = 0.0
	player.recoil_yaw_vel = 0.0
	player.shot_index = 0
	player.ammo = player.MAG_SIZE
	player.reloading = 0.0
	player.fire_cd = 0.0
	player.want_fire = false
	player._fire()
	var kicked := rad_to_deg(player.pitch)
	player.want_fire = false
	await physics_frame
	await physics_frame
	var mid := rad_to_deg(player.pitch)
	var vel: float = player.recoil_pitch_vel
	for i in 28:
		await physics_frame
	var recovered := rad_to_deg(player.pitch)
	print("FEEL_SPRING kick=", kicked, " mid=", mid, " vel=", vel, " recovered=", recovered)
	if kicked < 1.0:
		_fail("spring recoil kick too small, %.2f" % kicked)
	elif abs(vel) < 0.01:
		_fail("recoil recovery has no spring velocity")
	elif recovered > kicked * 0.45:
		_fail("spring recoil did not recover, pitch=%.2f" % recovered)
	else:
		print("SPRING_OK")


func _test_crosshair(match_node: Node, player: Node) -> void:
	var hud = match_node.hud
	player.velocity = Vector3.ZERO
	player.gun_kick = 0.0
	for i in 4:
		await process_frame
	var idle_gap: float = hud.crosshair_gap
	Input.action_press("move_forward")
	for i in 16:
		await physics_frame
	await process_frame
	var move_gap: float = hud.crosshair_gap
	Input.action_release("move_forward")
	print("FEEL_CROSS idle=", idle_gap, " move=", move_gap, " speed=", Vector2(player.velocity.x, player.velocity.z).length())
	if move_gap <= idle_gap + 4.0:
		_fail("crosshair did not open while moving, idle=%.2f move=%.2f" % [idle_gap, move_gap])
	else:
		print("CROSSHAIR_GAP_OK")


func _test_fov(player: Node, settings: Node) -> void:
	settings.fov_motion = true
	settings.fov = 88.0
	player.gun_kick = 0.0
	player.getaway_left = 0.0
	player.dash_left = 0.0
	for i in 20:
		await process_frame
	var base: float = player.camera.fov
	settings.fov = 100.0
	await process_frame
	var early: float = player.camera.fov
	for i in 24:
		await process_frame
	var eased: float = player.camera.fov
	print("FEEL_FOV base=", base, " early=", early, " eased=", eased)
	if early >= 99.0 or early <= base + 0.2:
		_fail("FOV snapped instead of easing, early=%.2f" % early)
	elif abs(eased - 100.0) > 1.5:
		_fail("FOV did not reach the setting, eased=%.2f" % eased)
	else:
		settings.fov_motion = false
		settings.fov = 84.0
		player.gun_kick = 1.2
		player.getaway_left = 1.0
		await process_frame
		await physics_frame
		var locked: float = player.camera.fov
		print("FEEL_FOV_OFF cam=", locked)
		if abs(locked - 84.0) > 0.05:
			_fail("disabled FOV motion still changed the view, fov=%.2f" % locked)
		else:
			print("FOV_OK")
	settings.fov_motion = true
	settings.fov = 88.0
	player.gun_kick = 0.0
	player.getaway_left = 0.0


func _test_shake(player: Node, settings: Node) -> void:
	settings.camera_shake = true
	player.shake_pitch = 0.0
	player.shake_yaw = 0.0
	player.shake_pitch_vel = 0.0
	player.shake_yaw_vel = 0.0
	player.shot_index = 0
	player.fire_cd = 0.0
	player.ammo = player.MAG_SIZE
	player._fire()
	var shaken := 0.0
	for i in 8:
		await process_frame
		shaken = max(shaken, abs(player.camera.rotation.x) + abs(player.camera.rotation.y))
	print("FEEL_SHAKE on=", shaken, " rot=", player.camera.rotation, " pitch=", player.shake_pitch)
	settings.camera_shake = false
	player.fire_cd = 0.0
	player._fire()
	var quiet := 0.0
	for i in 8:
		await process_frame
		quiet = max(quiet, abs(player.camera.rotation.x) + abs(player.camera.rotation.y))
	print("FEEL_SHAKE off=", quiet, " rot=", player.camera.rotation)
	if shaken < 0.003:
		_fail("camera shake did not move the view, %.4f" % shaken)
	elif quiet > 0.0001:
		_fail("disabled camera shake still moved the view, %.4f" % quiet)
	else:
		print("SHAKE_OK")
	settings.camera_shake = true


func _test_hit_marker(match_node: Node, player: Node) -> void:
	var near = _find(match_node, "NEAR")
	if near == null:
		_fail("NEAR target missing")
		return
	player.global_position = Vector3(0, 0.2, 0)
	player.yaw = 0.0
	player.pitch = _pitch_to(player, near, 1.05)
	player.ammo = player.MAG_SIZE
	player.reloading = 0.0
	player.fire_cd = 0.0
	player.recoil_pitch = 0.0
	player.recoil_yaw = 0.0
	near.health = near.MAX_HEALTH
	player._fire()
	await physics_frame
	await process_frame
	var hud = match_node.hud
	print("FEEL_HIT text=", hud.hit_label.text, " visible=", hud.hit_label.visible, " marker=", match_node.hit_marker, " drop=", near.MAX_HEALTH - near.health)
	if hud.hit_label.text != "HIT" or not hud.hit_label.visible:
		_fail("hit marker was not readable")
	else:
		print("HITMARK_OK")


func _test_frame_pace() -> void:
	var frames := 0
	var t0 := Time.get_ticks_usec()
	for i in 90:
		await process_frame
		frames += 1
	var elapsed := (Time.get_ticks_usec() - t0) / 1000.0
	var avg := elapsed / float(maxi(frames, 1))
	print("FEEL_FRAME frames=", frames, " elapsed_ms=", elapsed, " avg_ms=", avg, " fps=", Engine.get_frames_per_second())
	if avg > 45.0:
		_fail("frame pace slipped, avg_ms=%.2f" % avg)
	else:
		print("FRAME_OK")


func _pitch_to(player: Node, target: Node, height: float) -> float:
	var aim: Vector3 = target.global_position + Vector3(0, height, 0)
	var eye: Vector3 = player.eye_position()
	var flat := Vector2(aim.x - eye.x, aim.z - eye.z).length()
	return atan2(aim.y - eye.y, flat)


func _find(node: Node, label: String) -> Node:
	if str(node.get("label_text")) == label or node.name == label:
		return node
	for child in node.get_children():
		var found := _find(child, label)
		if found != null:
			return found
	return null


func _fail(text: String) -> void:
	failures.append(text)
	print("FEEL_FAIL ", text)


func _finish() -> void:
	if failures.is_empty():
		print("FEEL_OK")
		quit(0)
	else:
		print("FEEL_FAILS ", failures)
		quit(1)
