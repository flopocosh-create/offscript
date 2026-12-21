extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	await process_frame
	var game = root.get_node_or_null("Game")
	if game == null:
		_fail("Game autoload missing")
		_finish()
		return
	game.mode = game.Mode.RANGE
	game.hero = "Racket"
	var err := change_scene_to_file("res://scenes/match.tscn")
	if err != OK:
		_fail("match scene failed to open")
		_finish()
		return
	await process_frame
	await process_frame
	await create_timer(1.2).timeout
	var match_node := current_scene
	if match_node == null:
		_fail("match did not load")
		_finish()
		return
	var player = match_node.local_player
	if player == null:
		_fail("no local player")
		_finish()
		return
	var near = _find(match_node, "NEAR")
	var hidden = _find(match_node, "BEHIND_WALL")
	if near == null or hidden == null:
		_fail("practice targets missing")
		_finish()
		return

	# Body shot from a known stance.
	player.global_position = Vector3(0, 0.2, 0)
	player.yaw = 0.0
	player.pitch = _pitch_to(player, near, 1.05)
	player.ammo = player.MAG_SIZE
	player.reloading = 0.0
	player.fire_cd = 0.0
	var before: float = near.health
	player._fire()
	await physics_frame
	var body_drop: float = before - near.health
	if abs(body_drop - player.BODY_DAMAGE) > 0.2:
		_fail("body shot dealt %.2f, expected %.2f" % [body_drop, player.BODY_DAMAGE])
	else:
		print("BODY_OK ", body_drop)

	# Head shot.
	near.health = near.MAX_HEALTH
	player.fire_cd = 0.0
	player.pitch = _pitch_to(player, near, 1.68)
	before = near.health
	player._fire()
	await physics_frame
	var head_drop: float = before - near.health
	var expect_head: float = player.BODY_DAMAGE * player.HEAD_MULT
	if abs(head_drop - expect_head) > 0.3:
		_fail("headshot dealt %.2f, expected %.2f" % [head_drop, expect_head])
	else:
		print("HEAD_OK ", head_drop)

	# Wall blocks the hidden target.
	player.global_position = Vector3(-6, 0.2, 2)
	player.yaw = 0.0
	player.pitch = _pitch_to(player, hidden, 1.1)
	player.fire_cd = 0.0
	before = hidden.health
	player._fire()
	await physics_frame
	if hidden.health < before - 0.1:
		_fail("shot through wall damaged the hidden target")
	else:
		print("WALL_OK")

	# Ammo and reload.
	player.ammo = 1
	player.reloading = 0.0
	player.fire_cd = 0.0
	player._fire()
	if player.ammo != 0:
		_fail("ammo did not decrement")
	player._combat()
	if player.reloading <= 0.0:
		_fail("empty magazine did not start reload")
	player.reloading = 0.02
	player._tick_timers(0.05)
	if player.ammo != player.MAG_SIZE:
		_fail("reload did not refill, ammo=%d" % player.ammo)
	else:
		print("RELOAD_OK")

	# Reload interrupt with a round left.
	player.ammo = 4
	player._begin_reload()
	player.want_fire = true
	player.fire_cd = 0.0
	player._combat()
	if player.reloading > 0.0:
		_fail("reload was not interrupted by firing")
	else:
		print("INTERRUPT_OK")

	# A click released before the next physics tick still has to fire.
	player.ammo = player.MAG_SIZE
	player.reloading = 0.0
	player.fire_cd = 0.0
	player.shot_index = 0
	await physics_frame
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	# physics_frame resumes before the tick, so wait until that tick has fired.
	await physics_frame
	await physics_frame
	if player.ammo != player.MAG_SIZE - 1:
		_fail("short fire click did not shoot, ammo=%d" % player.ammo)
	else:
		print("CLICK_OK")

	# Fire rate gate.
	player.ammo = 10
	player.reloading = 0.0
	player.fire_cd = 0.0
	player.want_fire = true
	player._combat()
	var ammo_after: int = player.ammo
	player._combat()
	if player.ammo != ammo_after:
		_fail("second shot ignored fire interval")
	else:
		print("RATE_OK")

	_finish()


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
		print("GUNPLAY_OK")
		quit(0)
	else:
		print("GUNPLAY_FAIL ", failures)
		quit(1)
