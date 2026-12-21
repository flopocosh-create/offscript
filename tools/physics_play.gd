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
	await _save("01-range-spawn.png")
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
	await _save("02-stairs.png")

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
	await _save("03-slope.png")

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
	await _save("04-platform.png")

	player.global_position = Vector3(-16.2, 0.2, 5.4)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-10.0)
	player._apply_look(0.0)
	await _settle(0.15)
	await _save("11-props.png")

	var crate = match_node.world.get_node_or_null("CRATE")
	player.global_position = Vector3(-16.5, 0.2, 6.0)
	player.yaw = 0.0
	player.pitch = _pitch_to(player, crate, 0.0)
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
	await _save("05-destructible.png")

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
	await _save("06-crosshair-shot.png")
	player.pitch = 0.0
	player.yaw = 0.0
	player.shot_index = 0
	player.recoil_pitch = 0.0
	player._apply_look(0.0)
	player.set_physics_process(false)
	player._fire()
	player._apply_look(0.0)
	print("PLAY_KICK pitch_deg=", rad_to_deg(player.pitch), " gun_rot=", player.view_gun.rotation_degrees)
	await _save("07-recoil-kick.png")
	player.set_physics_process(true)
	player.pitch = 0.0
	player.yaw = 0.0
	player.recoil_pitch = 0.0
	player.recoil_yaw = 0.0
	player.shot_index = 0
	player.ammo = player.MAG_SIZE
	player.want_fire = false
	player.fire_cd = 0.0
	player._apply_look(0.0)
	for i in 6:
		player.fire_cd = 0.0
		player._fire()
	player._apply_look(0.0)
	print("PLAY_BURST climb_deg=", rad_to_deg(player.pitch), " yaw_deg=", rad_to_deg(player.yaw))
	await _save("18-recoil-burst.png")
	for i in 48:
		await physics_frame
	player.want_fire = false
	player._apply_look(0.0)
	print("PLAY_RECOVER pitch_deg=", rad_to_deg(player.pitch), " yaw_deg=", rad_to_deg(player.yaw))
	await _save("19-recoil-recover.png")
	player.pitch = 0.0
	player.yaw = 0.0
	player.recoil_pitch = 0.0
	player.recoil_yaw = 0.0
	player.set_physics_process(false)
	player._apply_look(0.0)
	player.ammo = 3
	player.muzzle_left = 0.0
	player._begin_reload()
	player.reloading = player.RELOAD_TIME * 0.5
	player._apply_look(0.016)
	player._update_muzzle_flash()
	var flash = player.view_gun.get_node_or_null("Muzzle")
	var flash_visible: bool = flash != null and flash.visible
	var flash_card: bool = flash is Sprite3D
	print("PLAY_RELOAD gun_pitch=", player.view_gun.rotation_degrees.x, " flash_visible=", flash_visible, " flash_card=", flash_card)
	await _save("08-reload.png")
	player.reloading = 0.0
	player.ammo = player.MAG_SIZE
	player.set_physics_process(true)
	player._apply_look(0.0)
	var stretch_target = _find(match_node, "NEAR")
	var rest_target = _find(match_node, "MID")
	if stretch_target != null:
		var stretch_figure := stretch_target.get_node_or_null("Figure") as Node3D
		if stretch_figure:
			stretch_figure.scale = Vector3(0.78, 1.38, 0.78)
	if rest_target != null:
		var rest_figure := rest_target.get_node_or_null("Figure") as Node3D
		if rest_figure:
			rest_figure.scale = Vector3.ONE
	player.global_position = Vector3(1.6, 0.2, -4.6)
	player.yaw = deg_to_rad(-18.0)
	player.pitch = _pitch_to(player, stretch_target, 1.35)
	player.velocity = Vector3.ZERO
	player._hose(Vector3(0.78, 1.38, 0.78))
	player._apply_look(0.0)
	await _settle(0.12)
	print("PLAY_STRETCH near_scale=", stretch_target.get_node("Figure").scale if stretch_target else Vector3.ZERO, " hose=", player.hose)
	await _save("09-jump-stretch.png")
	if stretch_target != null:
		var reset_figure := stretch_target.get_node_or_null("Figure") as Node3D
		if reset_figure:
			reset_figure.scale = Vector3.ONE
	player._hose(Vector3.ONE)
	player.global_position = Vector3(0, 0.2, 0)
	player.yaw = 0.0
	player.pitch = 0.0
	player._apply_look(0.0)
	var victim = _find(match_node, "NEAR")
	if victim != null and victim.has_method("apply_damage"):
		victim.apply_damage(999.0, player, false)
		await physics_frame
		await physics_frame
	var ragdolls := 0
	var loose_parts := 0
	for child in match_node.get_children():
		if str(child.name).begins_with("Ragdoll"):
			ragdolls += 1
			for part in child.get_children():
				if part is RigidBody3D:
					loose_parts += 1
	print("PLAY_RAGDOLL count=", ragdolls, " loose_parts=", loose_parts)
	player.global_position = Vector3(2.5, 0.25, -6.6)
	var fallen := Vector3(0.0, 0.45, -8.0)
	var look: Vector3 = fallen - player.eye_position()
	player.yaw = atan2(-look.x, -look.z)
	player.pitch = atan2(look.y, Vector2(look.x, look.z).length())
	player._apply_look(0.0)
	await _settle(0.45)
	await _save("10-ragdoll.png")

	player.global_position = Vector3(0, 0.2, 8)
	player.yaw = 0.0
	player.pitch = 0.0
	player.velocity = Vector3.ZERO
	player.move_sway = Vector2.ZERO
	player._apply_look(0.0)
	await _settle(0.2)
	var idle_gun: Vector3 = player.view_gun.position
	await _save("12-sway-idle.png")
	Input.action_press("move_right")
	for i in 16:
		await physics_frame
	player._apply_look(0.016)
	var sway_gun: Vector3 = player.view_gun.position
	print("PLAY_SWAY idle=", idle_gun, " move=", sway_gun, " delta=", idle_gun.distance_to(sway_gun), " move_sway=", player.move_sway)
	await _save("13-sway-move.png")
	Input.action_release("move_right")
	for i in 12:
		await physics_frame

	player.global_position = Vector3(0, 0.2, 6)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-6.0)
	player.velocity = Vector3.ZERO
	player._apply_look(0.0)
	Input.action_press("jump")
	await physics_frame
	Input.action_release("jump")
	for i in 5:
		await physics_frame
	var air_start: Vector3 = player.global_position
	Input.action_press("move_right")
	for i in 12:
		await physics_frame
	Input.action_release("move_right")
	player._apply_look(0.016)
	print("PLAY_AIR dx=", player.global_position.x - air_start.x, " y=", player.global_position.y, " floor=", player.is_on_floor(), " move_sway=", player.move_sway)
	await _save("14-air-strafe.png")
	Input.action_release("move_right")
	for i in 30:
		await physics_frame
		if player.is_on_floor():
			break
	player.global_position = Vector3(0, 0.2, 6)
	player.yaw = 0.0
	player.pitch = deg_to_rad(-8.0)
	player.velocity = Vector3.ZERO
	player._apply_look(0.0)
	for i in 10:
		await physics_frame
	player.global_position.y = 0.22
	player.velocity = Vector3(0, 1.2, 0)
	await physics_frame
	Input.action_press("jump")
	var coyote_vy := -999.0
	for i in 4:
		await physics_frame
		coyote_vy = max(coyote_vy, player.velocity.y)
		if coyote_vy > 4.0:
			break
	Input.action_release("jump")
	player._apply_look(0.0)
	print("PLAY_COYOTE vy=", coyote_vy, " y=", player.global_position.y, " floor=", player.is_on_floor())
	await _save("20-coyote-jump.png")
	for i in 40:
		await physics_frame
		if player.is_on_floor():
			break
	await _capture_impact(player, Vector3(2.0, 0.2, 2.3), Vector3(2.0, 0.0, 1.15), "15-impact-floor.png")
	await _capture_impact(player, Vector3(-6.0, 0.2, -2.3), Vector3(-6.0, 1.35, -4.0), "16-impact-wood.png")
	await _capture_impact(player, Vector3(-15.82, 0.2, 0.15), Vector3(-15.82, 1.68, -1.4), "17-impact-glass.png")
	await _profile("range")
	print("PLAY_OK")
	quit(0)


func _capture_impact(player: Node, stand: Vector3, aim_at: Vector3, shot_name: String) -> void:
	player.global_position = stand
	player.velocity = Vector3.ZERO
	# Settle onto the floor before aiming. A shot fired from the spawn height
	# lands above the crosshair once the camera drops.
	for i in 12:
		await physics_frame
		if player.is_on_floor() and abs(player.global_position.y) < 0.05:
			break
	await physics_frame
	var from: Vector3 = player.eye_position()
	var delta: Vector3 = aim_at - from
	player.yaw = atan2(-delta.x, -delta.z)
	player.pitch = atan2(delta.y, Vector2(delta.x, delta.z).length())
	player._apply_look(0.0)
	player.ammo = player.MAG_SIZE
	player.reloading = 0.0
	player.fire_cd = 0.0
	player.shot_index = 0
	player.recoil_pitch = 0.0
	player.recoil_yaw = 0.0
	await physics_frame
	player._fire()
	# Hold the aim on the mark. Recoil would lift the crosshair off the hit.
	player.pitch = atan2(delta.y, Vector2(delta.x, delta.z).length())
	player.recoil_pitch = 0.0
	player._apply_look(0.0)
	await physics_frame
	var mark := ""
	for child in player.match_ref.get_children():
		if str(child.name).begins_with("Impact"):
			mark = str(child.name)
	print("PLAY_IMPACT ", shot_name, " mark=", mark, " pitch=", player.pitch)
	await _save(shot_name)


func _settle(seconds: float) -> void:
	await process_frame
	await create_timer(seconds).timeout
	for i in 6:
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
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
