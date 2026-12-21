extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	await process_frame
	_check_engine()
	await _open_range()
	var match_node := current_scene
	if match_node == null or match_node.local_player == null:
		_fail("range did not load")
		await _finish()
		return
	await _test_crosshair(match_node)
	await _test_surface_impacts(match_node)
	await _test_jump(match_node)
	await _test_bay_roof(match_node)
	await _test_stairs(match_node)
	await _test_slope(match_node)
	await _test_platform(match_node)
	await _test_ride(match_node)
	await _test_destructible(match_node)
	await _test_recoil(match_node)
	await _test_reload_motion(match_node)
	await _test_reload_held_fire(match_node)
	await _test_hose(match_node)
	await _test_move_sway(match_node)
	await _test_air_control(match_node)
	await _test_hero_move(match_node)
	await _test_ragdoll(match_node)
	var dist_60 := await _test_move_distance(match_node)
	await _benchmark_ticks(match_node, dist_60)
	await _finish()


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


func _test_surface_impacts(match_node: Node) -> void:
	var player = match_node.local_player
	var floor_hit := await _shoot_surface(player, Vector3(2.0, 0.2, 4.0), Vector3(2.0, 0.0, 1.2), "floor", "ImpactFloor")
	var wood_hit := await _shoot_surface(player, Vector3(-6.0, 0.2, -1.2), Vector3(-6.0, 1.4, -4.0), "wood", "ImpactWood")
	var glass_hit := await _shoot_surface(player, Vector3(-15.4, 0.2, 1.6), Vector3(-15.82, 1.68, -1.4), "glass", "ImpactGlass")
	var near = _find(match_node, "NEAR")
	player.global_position = Vector3(0, 0.2, 0)
	player.yaw = 0.0
	player.pitch = _pitch_to(player, near, 1.05)
	player._apply_look(0.0)
	player.ammo = player.MAG_SIZE
	player.fire_cd = 0.0
	player.shot_index = 0
	player.reloading = 0.0
	var before: float = near.health
	player._fire()
	await physics_frame
	var drop: float = before - near.health
	var cam_dir: Vector3 = -player.camera.global_transform.basis.z
	var align := cam_dir.dot(player.aim_direction())
	print("SURFACE floor=", floor_hit, " wood=", wood_hit, " glass=", glass_hit, " crosshair_drop=", drop, " align=", align)
	if not floor_hit.ok or not wood_hit.ok or not glass_hit.ok:
		_fail("surface impact missing or misaligned")
	elif abs(drop - player.BODY_DAMAGE) > 0.25 or align < 0.999:
		_fail("crosshair hit moved after surface shots, drop=%.2f align=%.4f" % [drop, align])
	else:
		print("SURFACE_OK")


func _shoot_surface(player: Node, stand: Vector3, aim_at: Vector3, expect_surface: String, expect_mark: String) -> Dictionary:
	player.global_position = stand
	player.velocity = Vector3.ZERO
	var from: Vector3 = player.eye_position()
	var delta: Vector3 = aim_at - from
	player.yaw = atan2(-delta.x, -delta.z)
	player.pitch = atan2(delta.y, Vector2(delta.x, delta.z).length())
	player._apply_look(0.0)
	player.ammo = player.MAG_SIZE
	player.reloading = 0.0
	player.fire_cd = 0.0
	player.shot_index = 0
	await physics_frame
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var origin: Vector3 = player.muzzle_origin()
	var dir: Vector3 = player.aim_direction()
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * 40.0)
	query.collision_mask = 1 | 2 | 4
	query.exclude = [player.get_rid(), player.head_body.get_rid()]
	var probe := space.intersect_ray(query)
	player._fire()
	await physics_frame
	var mark: Node = null
	var host: Node = player.match_ref
	for child in host.get_children():
		if str(child.name).begins_with("Impact"):
			mark = child
	var surface := ""
	var hit_point := Vector3.ZERO
	var off_ray := 999.0
	if not probe.is_empty():
		hit_point = probe.position
		var collider = probe.collider
		surface = preload("res://scripts/combat/impact_fx.gd").surface_of(collider)
		var to_hit: Vector3 = hit_point - origin
		off_ray = (to_hit - dir * to_hit.dot(dir)).length()
	var mark_name := str(mark.name) if mark != null else ""
	var mark_dist := 999.0
	if mark != null:
		mark_dist = mark.global_position.distance_to(hit_point)
	var ok: bool = surface == expect_surface and mark_name.begins_with(expect_mark) and off_ray < 0.02 and mark_dist < 0.08
	print("IMPACT expect=", expect_surface, " surface=", surface, " mark=", mark_name, " off_ray=", off_ray, " mark_dist=", mark_dist, " point=", hit_point)
	if mark != null:
		mark.queue_free()
	return {"ok": ok, "surface": surface, "mark": mark_name, "off_ray": off_ray, "point": hit_point}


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
		return
	Input.action_release("jump")
	for i in 40:
		await physics_frame
		if player.is_on_floor():
			break
	player.global_position = Vector3(0, 0.2, 8)
	player.velocity = Vector3.ZERO
	for i in 8:
		await physics_frame
	player.global_position.y = 0.22
	player.velocity = Vector3(0, 1.2, 0)
	await physics_frame
	var left_floor: bool = not player.is_on_floor()
	var coyote_before: float = player.coyote_left
	Input.action_press("jump")
	var coyote_vy := -999.0
	for i in 4:
		await physics_frame
		coyote_vy = max(coyote_vy, player.velocity.y)
		if coyote_vy > 4.0:
			break
	Input.action_release("jump")
	print("COYOTE left_floor=", left_floor, " coyote=", coyote_before, " vy=", coyote_vy)
	if not left_floor:
		_fail("coyote test never left the floor")
	elif coyote_vy < 4.0:
		_fail("coyote jump did not fire, vy=%.2f" % coyote_vy)
	else:
		print("JUMP_OK")
		print("COYOTE_OK")


func _test_bay_roof(match_node: Node) -> void:
	var player = match_node.local_player
	player.global_position = Vector3(0, 0.2, 8.2)
	player.yaw = PI
	player.velocity = Vector3.ZERO
	player._apply_look(0.0)
	for i in 8:
		await physics_frame
	Input.action_press("move_forward")
	for i in 28:
		await physics_frame
	Input.action_release("move_forward")
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(player.global_position + Vector3(0, 0.2, 0), player.global_position + Vector3(0, 3.4, 0))
	query.collision_mask = 1
	var hit: Dictionary = space.intersect_ray(query)
	Input.action_press("jump")
	await physics_frame
	await physics_frame
	Input.action_release("jump")
	var peak: float = player.global_position.y
	var cam_peak: float = player.camera.global_position.y
	for i in 24:
		await physics_frame
		peak = max(peak, player.global_position.y)
		cam_peak = max(cam_peak, player.camera.global_position.y)
	var top: float = peak + 1.38
	print("BAY_ROOF under=", player.global_position, " ray=", not hit.is_empty(), " peak=", peak, " top=", top, " cam=", cam_peak)
	if hit.is_empty():
		_fail("bay roof has no collision")
	elif top > 2.81:
		_fail("jump passed through the bay roof, top=%.2f" % top)
	elif cam_peak >= 2.81:
		_fail("camera passed through the bay roof, cam=%.2f" % cam_peak)
	else:
		print("BAY_ROOF_OK")


func _test_stairs(match_node: Node) -> void:
	var player = match_node.local_player
	player.global_position = Vector3(12.5, 0.25, 6.3)
	player.yaw = 0.0
	player.velocity = Vector3.ZERO
	player._apply_look(0.0)
	var start_y: float = player.global_position.y
	var peak := start_y
	var climb_min := 99.0
	var zero_ticks := 0
	var saw_step := false
	Input.action_press("move_forward")
	for i in 50:
		await physics_frame
		peak = max(peak, player.global_position.y)
		if player.global_position.y > start_y + 0.12:
			saw_step = true
		if saw_step and player.global_position.y < peak - 0.02:
			continue
		if saw_step:
			var spd: float = Vector2(player.velocity.x, player.velocity.z).length()
			climb_min = min(climb_min, spd)
			if spd < 1.0:
				zero_ticks += 1
	Input.action_release("move_forward")
	print("STAIRS y=", player.global_position.y, " peak=", peak, " pos=", player.global_position, " climb_min=", climb_min, " zero_ticks=", zero_ticks)
	if peak < start_y + 0.35:
		_fail("stairs did not raise the player, peak=%.2f" % peak)
	elif zero_ticks > 0 or climb_min < 6.4:
		_fail("stair climb dropped walk speed, min=%.2f zero_ticks=%d" % [climb_min, zero_ticks])
	else:
		print("STAIRS_OK")
	await _test_stair_rail(match_node)


func _test_stair_rail(match_node: Node) -> void:
	var player = match_node.local_player
	player.global_position = Vector3(12.5, 0.3, 3.4)
	player.yaw = -PI * 0.5
	player.velocity = Vector3.ZERO
	player._apply_look(0.0)
	for i in 10:
		await physics_frame
	Input.action_press("move_forward")
	var peak: float = player.global_position.y
	var max_x: float = player.global_position.x
	for i in 28:
		await physics_frame
		peak = max(peak, player.global_position.y)
		max_x = max(max_x, player.global_position.x)
	Input.action_release("move_forward")
	print("STAIR_RAIL peak=", peak, " max_x=", max_x, " end=", player.global_position, " floor=", player.is_on_floor())
	if max_x > 13.45 or peak > 1.05 or not player.is_on_floor():
		_fail("stair rail did not keep the player on the stairs, x=%.2f peak=%.2f" % [max_x, peak])
	else:
		print("STAIR_RAIL_OK")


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
	player.pitch = _pitch_to(player, crate, 0.0)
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
	var kicked_deg := rad_to_deg(kicked)
	print("RECOIL pitch_deg=", kicked_deg, " yaw_deg=", rad_to_deg(player.yaw), " gun_kick=", player.gun_kick)
	if kicked_deg < 1.0:
		_fail("camera kick too small to read, %.2f deg" % kicked_deg)
		return
	player.want_fire = false
	await physics_frame
	var mid_deg := rad_to_deg(player.pitch)
	for i in 28:
		await physics_frame
	var recovered_deg := rad_to_deg(player.pitch)
	print("RECOIL mid_deg=", mid_deg, " recovered_deg=", recovered_deg)
	if recovered_deg > kicked_deg * 0.45:
		_fail("recoil did not recover, pitch=%.2f deg" % recovered_deg)
		return
	player.pitch = 0.0
	player.yaw = 0.0
	player.recoil_pitch = 0.0
	player.recoil_yaw = 0.0
	player.shot_index = 0
	player.fire_cd = 0.0
	player.ammo = player.MAG_SIZE
	player.want_fire = false
	for i in 6:
		player.fire_cd = 0.0
		player._fire()
	var climbed := rad_to_deg(player.pitch)
	var burst_ticks := -1
	for i in 48:
		await physics_frame
		if abs(player.pitch) < deg_to_rad(0.35) and abs(player.yaw) < deg_to_rad(0.25):
			burst_ticks = i + 1
			break
	print("RECOIL burst_climb_deg=", climbed, " burst_recover_ticks=", burst_ticks, " end_pitch=", rad_to_deg(player.pitch))
	if climbed < 8.0:
		_fail("burst recoil did not climb, pitch=%.2f deg" % climbed)
	elif burst_ticks < 0:
		_fail("burst recoil stayed off the aim, pitch=%.2f deg" % rad_to_deg(player.pitch))
	else:
		player.pitch = deg_to_rad(84.2)
		player.yaw = 0.0
		player.recoil_pitch = 0.0
		player.recoil_yaw = 0.0
		player.shot_index = 0
		player.ammo = player.MAG_SIZE
		player.reloading = 0.0
		player.want_fire = false
		var aim_before: float = player.pitch
		for s in 3:
			player.fire_cd = 0.0
			player._fire()
		for i in 50:
			await physics_frame
		var drift := rad_to_deg(player.pitch - aim_before)
		print("RECOIL clamp_drift_deg=", drift, " pitch=", rad_to_deg(player.pitch))
		if abs(drift) > 0.2:
			_fail("upward clamp recoil drifted the aim, drift=%.2f deg" % drift)
		else:
			print("RECOIL_OK")


func _test_reload_motion(match_node: Node) -> void:
	var player = match_node.local_player
	player.ammo = 4
	player.reloading = 0.0
	player._begin_reload()
	player.reloading = player.RELOAD_TIME * 0.5
	player._apply_look(0.016)
	var gun_pitch: float = player.view_gun.rotation_degrees.x
	var drum = player.view_gun.get_node_or_null("Drum")
	var drum_y := 0.0
	if drum:
		drum_y = drum.position.y
	print("RELOAD gun_pitch=", gun_pitch, " drum_y=", drum_y)
	var flash = player.view_gun.get_node_or_null("Muzzle")
	var flash_card: bool = flash is Sprite3D
	var flash_on: bool = flash != null and flash.visible
	print("RELOAD flash_card=", flash_card, " flash_visible=", flash_on)
	player.reloading = 0.0
	player.ammo = player.MAG_SIZE
	player._apply_look(0.016)
	if gun_pitch < 30.0:
		_fail("reload did not tip the weapon, pitch=%.1f" % gun_pitch)
	elif drum != null and drum_y > -0.12:
		_fail("reload did not drop the drum, y=%.3f" % drum_y)
	elif flash_card and _flash_corner_opaque(flash):
		_fail("reload muzzle is still a textured card")
	elif flash_on:
		_fail("reload left the muzzle flash visible")
	else:
		print("RELOAD_MOTION_OK")


func _test_reload_held_fire(match_node: Node) -> void:
	var player = match_node.local_player
	player.ammo = 0
	player.reloading = 0.0
	player.fire_cd = 0.0
	player.pitch = 0.0
	player.recoil_pitch = 0.0
	player._begin_reload()
	Input.action_press("fire")
	var filled := -1
	var fired := -1
	for i in 100:
		await physics_frame
		# The held shot can leave on the same tick the magazine fills, so ammo
		# may already be one short when this sample runs.
		if player.reloading <= 0.0 and player.ammo == player.MAG_SIZE - 1:
			filled = i + 1
			fired = i + 1
			break
		if filled < 0 and player.ammo == player.MAG_SIZE:
			filled = i + 1
		elif filled > 0 and player.ammo < player.MAG_SIZE:
			fired = i + 1
			break
	Input.action_release("fire")
	var delay := fired - filled
	print("RELOAD_FIRE filled=", filled, " fired=", fired, " delay=", delay, " ammo=", player.ammo)
	if filled < 0 or fired < 0:
		_fail("held fire did not shoot after the empty reload")
	elif delay > 0:
		_fail("held fire waited after the magazine filled, delay=%d" % delay)
	else:
		print("RELOAD_FIRE_OK")


func _test_hose(match_node: Node) -> void:
	var player = match_node.local_player
	player.global_position = Vector3(0, 0.2, 8)
	player.velocity = Vector3.ZERO
	player.hose = Vector3.ONE
	await physics_frame
	Input.action_press("jump")
	await physics_frame
	Input.action_release("jump")
	var jump_scale: Vector3 = player.hose
	var peak_stretch := jump_scale.y
	for i in 24:
		await physics_frame
		peak_stretch = max(peak_stretch, player.hose.y)
	var landed: Vector3 = player.hose
	var capsule: CapsuleShape3D = player.body_shape.shape
	print("HOSE jump=", jump_scale, " peak_y=", peak_stretch, " after=", landed, " capsule_r=", capsule.radius, " capsule_h=", capsule.height)
	if peak_stretch < 1.08 and jump_scale.y < 1.08:
		_fail("jump did not stretch the body, y=%.2f" % peak_stretch)
	elif abs(capsule.radius - 0.34) > 0.001 or abs(capsule.height - 1.38) > 0.001:
		_fail("hose changed the hitbox")
	elif player.body_shape.scale != Vector3.ONE:
		_fail("hose scaled the body collision shape")
	else:
		print("HOSE_OK")


func _test_move_sway(match_node: Node) -> void:
	var player = match_node.local_player
	player.global_position = Vector3(0, 0.2, 8)
	player.yaw = 0.0
	player.pitch = 0.0
	player.velocity = Vector3.ZERO
	player.wish = Vector2.ZERO
	player.move_sway = Vector2.ZERO
	for i in 8:
		await physics_frame
	player._apply_look(0.016)
	var idle_pos: Vector3 = player.view_gun.position
	var idle_rot: Vector3 = player.view_gun.rotation_degrees
	Input.action_press("move_right")
	for i in 18:
		await physics_frame
	player._apply_look(0.016)
	Input.action_release("move_right")
	var move_pos: Vector3 = player.view_gun.position
	var move_rot: Vector3 = player.view_gun.rotation_degrees
	var pos_delta: float = idle_pos.distance_to(move_pos)
	var rot_delta: float = abs(move_rot.z - idle_rot.z) + abs(move_rot.y - idle_rot.y)
	print("SWAY idle_pos=", idle_pos, " move_pos=", move_pos, " pos_delta=", pos_delta, " rot_delta=", rot_delta, " move_sway=", player.move_sway)
	if pos_delta < 0.03 and rot_delta < 6.0:
		_fail("moving did not sway the weapon, pos=%.3f rot=%.2f" % [pos_delta, rot_delta])
	else:
		print("SWAY_OK")


func _test_air_control(match_node: Node) -> void:
	var player = match_node.local_player
	player.global_position = Vector3(0, 0.2, 8)
	player.yaw = 0.0
	player.velocity = Vector3.ZERO
	player.wish = Vector2.ZERO
	for i in 8:
		await physics_frame
	Input.action_press("jump")
	await physics_frame
	Input.action_release("jump")
	for i in 4:
		await physics_frame
	var air_start: Vector3 = player.global_position
	var airborne: bool = not player.is_on_floor()
	Input.action_press("move_right")
	for i in 12:
		await physics_frame
	Input.action_release("move_right")
	var air_strafe: float = abs(player.global_position.x - air_start.x)
	var still_air: bool = not player.is_on_floor()
	print("AIR strafe=", air_strafe, " airborne_start=", airborne, " still_air=", still_air, " y=", player.global_position.y)
	for i in 30:
		await physics_frame
		if player.is_on_floor():
			break
	player.global_position = Vector3(0, 0.2, 8)
	player.velocity = Vector3.ZERO
	for i in 8:
		await physics_frame
	Input.action_press("jump")
	await physics_frame
	Input.action_release("jump")
	for i in 4:
		await physics_frame
	var drift_start: Vector3 = player.global_position
	for i in 12:
		await physics_frame
	var air_drift: float = abs(player.global_position.x - drift_start.x)
	print("AIR drift=", air_drift, " y=", player.global_position.y)
	if not airborne:
		_fail("air control test never left the floor")
	elif air_strafe < 0.45:
		_fail("air strafe was too weak, dx=%.2f" % air_strafe)
	elif air_strafe < air_drift + 0.35:
		_fail("air strafe did not beat idle drift, strafe=%.2f drift=%.2f" % [air_strafe, air_drift])
	else:
		print("AIR_OK")


func _apply_hero_move(player: Node, hero: String) -> void:
	var Heroes = load("res://scripts/combat/heroes.gd")
	player.hero_name = hero
	player.kit = Heroes.kit(hero)
	player.WALK_SPEED = float(player.kit.speed)


func _hero_walk(player: Node, hero: String) -> float:
	_apply_hero_move(player, hero)
	player.global_position = Vector3(0, 0.2, 8)
	player.yaw = 0.0
	player.velocity = Vector3.ZERO
	player.wish = Vector2.ZERO
	for i in 10:
		await physics_frame
	var start: Vector3 = player.global_position
	Input.action_press("move_forward")
	for i in 30:
		await physics_frame
	Input.action_release("move_forward")
	return player.global_position.distance_to(start)


func _test_hero_move(match_node: Node) -> void:
	var player = match_node.local_player
	var racket := await _hero_walk(player, "Racket")
	var brute := await _hero_walk(player, "Brute")
	var hush := await _hero_walk(player, "Hush")
	_apply_hero_move(player, "Racket")
	print("HERO_MOVE racket=", racket, " brute=", brute, " hush=", hush)
	if brute >= racket - 0.25:
		_fail("Brute did not move shorter than Racket, brute=%.2f racket=%.2f" % [brute, racket])
	elif hush <= racket + 0.08:
		_fail("Hush did not move farther than Racket, hush=%.2f racket=%.2f" % [hush, racket])
	else:
		print("HERO_MOVE_OK")


func _test_ragdoll(match_node: Node) -> void:
	var player = match_node.local_player
	var figure: Node3D = player.figure
	var before := 0
	for child in match_node.get_children():
		if str(child.name).begins_with("Ragdoll"):
			before += 1
	player._spawn_ragdoll(null)
	var ragdoll: Node = null
	for child in match_node.get_children():
		if str(child.name).begins_with("Ragdoll"):
			ragdoll = child
	var loose_parts := 0
	var pins := 0
	var intact := false
	if ragdoll != null:
		intact = ragdoll.find_child("Head", true, false) != null and ragdoll.find_child("Torso", true, false) != null
		for child in ragdoll.get_children():
			if child is RigidBody3D:
				loose_parts += 1
			elif child is PinJoint3D:
				pins += 1
	var still_has_head := figure.find_child("Head", true, false) != null
	print("RAGDOLL intact=", intact, " loose_parts=", loose_parts, " pins=", pins, " figure_kept=", still_has_head)
	if ragdoll == null or not intact:
		_fail("death body did not stay one readable figure")
	elif loose_parts > 0 or pins > 0:
		_fail("loose part ragdoll is still active, parts=%d pins=%d" % [loose_parts, pins])
	elif not still_has_head:
		_fail("ragdoll stripped the living figure")
	else:
		print("RAGDOLL_OK")
	if ragdoll != null:
		ragdoll.queue_free()
	player.figure.visible = false


func _test_move_distance(match_node: Node) -> float:
	var player = match_node.local_player
	player.global_position = Vector3(0, 0.2, 8)
	player.yaw = 0.0
	player.pitch = 0.0
	player.velocity = Vector3.ZERO
	player.wish = Vector2.ZERO
	player.hose = Vector3.ONE
	for i in 20:
		await physics_frame
		if player.is_on_floor() and player.global_position.y < 0.05:
			break
	var start: Vector3 = player.global_position
	var t0 := Time.get_ticks_msec()
	Input.action_press("move_forward")
	for i in 30:
		await physics_frame
	Input.action_release("move_forward")
	var moved: float = player.global_position.distance_to(start)
	print("MOVE_60HZ dist=", moved, " ticks=", Engine.physics_ticks_per_second, " elapsed_ms=", Time.get_ticks_msec() - t0, " speed=", Vector2(player.velocity.x, player.velocity.z).length(), " start=", start, " end=", player.global_position, " floor=", player.is_on_floor(), " slow=", player.slow_left)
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
	for i in 4:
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


func _flash_corner_opaque(flash: Node) -> bool:
	if flash == null or not (flash is Sprite3D) or flash.texture == null:
		return true
	var image: Image = flash.texture.get_image()
	if image == null:
		return true
	return image.get_pixel(2, 2).a > 0.05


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
	var audio = root.get_node_or_null("AudioDirector")
	if audio != null:
		audio.shutdown()
		print("AUDIO_SHUTDOWN music=", audio._music.playing, " ambience=", audio._ambience.playing)
	if current_scene != null:
		current_scene.queue_free()
		current_scene = null
	await process_frame
	await process_frame
	if failures.is_empty():
		print("PHYSICS_OK")
		quit(0)
	else:
		print("PHYSICS_FAIL ", failures)
		quit(1)
