extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")
	settings.difficulty = 1
	await _test_falloff()
	await _test_bind_slow()
	await _test_respawn()
	await _test_movement()
	await _test_walk_forward_survival()
	await _test_square_contest()
	await _test_fountain_route()
	await _test_match_progress()
	await _test_full_roster()
	await _test_hit_leaves_target_clear()
	await _test_spawn_protect_feedback()
	await _test_ally_pass_through()
	await _test_bind_respects_protect()
	await _test_dummy_corpse_passthrough()
	await _test_walk_chip_ignored()
	await _test_house_pathing()
	_finish()


func _test_falloff() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.RANGE, "Racket")
	if match_node == null:
		return
	var player = match_node.local_player
	var far = _find(match_node, "FAR")
	var near = _find(match_node, "NEAR")
	if player == null or far == null or near == null:
		_fail("falloff targets missing")
		return
	player.global_position = Vector3(-3, 0.2, 0)
	player.yaw = 0.0
	player.pitch = _pitch_to(player, far, 1.05)
	player.ammo = player.MAG_SIZE
	player.reloading = 0.0
	player.fire_cd = 0.0
	player.shot_index = 0
	var before: float = far.health
	player._fire()
	await physics_frame
	var drop: float = before - far.health
	if drop <= 0.4:
		_fail("far shot missed, drop=%.2f" % drop)
	elif drop > 13.0:
		_fail("far shot falloff was too weak, dealt %.2f" % drop)
	else:
		print("FALLOFF_OK ", drop)
	near.health = near.MAX_HEALTH
	player.global_position = Vector3(0, 0.2, 0)
	player.pitch = _pitch_to(player, near, 1.05)
	player.fire_cd = 0.0
	player.shot_index = 0
	before = near.health
	player._fire()
	await physics_frame
	var close_drop: float = before - near.health
	if abs(close_drop - player.BODY_DAMAGE) > 0.25:
		_fail("close shot dealt %.2f, expected %.2f" % [close_drop, player.BODY_DAMAGE])
	else:
		print("CLOSE_OK ", close_drop)


func _test_bind_slow() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.DUEL, "Hex")
	if match_node == null:
		return
	var player = match_node.local_player
	var rival = null
	for fighter in match_node.fighters:
		if fighter != player:
			rival = fighter
	if player == null or rival == null:
		_fail("duel fighters missing for bind")
		return
	rival.set_physics_process(false)
	# The fountain statue occupies the square center. These checks need a clear lane.
	player.global_position = Vector3(8, 0.2, 4)
	rival.global_position = Vector3(8, 0.2, -2)
	player.yaw = 0.0
	player.pitch = 0.0
	player.protect_left = 0.0
	rival.protect_left = 0.0
	player.cd_e = 0.0
	await physics_frame
	player._use_e()
	if rival.slow_left <= 0.0 or rival.slow_mult >= 0.99:
		_fail("Hex Bind did not slow the rival, slow=%.2f mult=%.2f" % [rival.slow_left, rival.slow_mult])
	else:
		print("BIND_OK slow=", rival.slow_left, " mult=", rival.slow_mult)


func _test_respawn() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.DUEL, "Racket")
	if match_node == null:
		return
	var player = match_node.local_player
	if player == null:
		_fail("no player for respawn")
		return
	player.protect_left = 0.0
	player.apply_damage(999.0, null, false)
	if player.alive:
		_fail("lethal damage did not eliminate the player")
		return
	await create_timer(5.4).timeout
	if not player.alive or player.health < player.MAX_HEALTH - 0.1:
		_fail("player did not respawn, alive=%s health=%.1f" % [player.alive, player.health])
	else:
		print("RESPAWN_OK")


func _test_walk_forward_survival() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.TEAM, "Racket")
	if match_node == null:
		return
	var player = match_node.local_player
	if player == null:
		_fail("no player for walk-forward")
		return
	Input.action_press("move_forward")
	await create_timer(5.5).timeout
	Input.action_release("move_forward")
	if not player.alive or player.deaths > 0:
		_fail("walk-forward player was deleted on normal, hp=%.1f deaths=%d" % [player.health, player.deaths])
	elif player.health < 190.0:
		_fail("walk-forward player took chip damage, hp=%.1f" % player.health)
	else:
		print("WALK_OK hp=", player.health, " pos=", player.global_position)


func _test_square_contest() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.TEAM, "Racket")
	if match_node == null:
		return
	var ink_seen := 0
	var reel_seen := 0
	var contested := 0
	var t := 0.0
	while t < 8.0:
		await create_timer(0.25).timeout
		t += 0.25
		var counts := [0, 0]
		for fighter in match_node.fighters:
			if not fighter.alive:
				continue
			if Vector2(fighter.global_position.x, fighter.global_position.z).length() <= 7.6:
				counts[fighter.team] += 1
		ink_seen = max(ink_seen, counts[0])
		reel_seen = max(reel_seen, counts[1])
		if counts[0] > 0 and counts[1] > 0:
			contested += 1
	if ink_seen < 2 or reel_seen < 2:
		_fail("bots did not occupy the square, ink=%d reel=%d contested=%d" % [ink_seen, reel_seen, contested])
	elif contested < 2:
		_fail("square was never contested, ink=%d reel=%d" % [ink_seen, reel_seen])
	else:
		print("CONTEST_OK ink=", ink_seen, " reel=", reel_seen, " contested_samples=", contested)


func _test_movement() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.TEAM, "Racket")
	if match_node == null:
		return
	var player = match_node.local_player
	if player == null:
		_fail("no player for movement")
		return
	var start: Vector3 = player.global_position
	Input.action_press("move_forward")
	for i in 24:
		await physics_frame
	Input.action_release("move_forward")
	var moved: float = player.global_position.distance_to(start)
	if moved < 1.0:
		_fail("player movement was too short, moved=%.2f" % moved)
	else:
		print("MOVE_OK ", moved)


func _test_fountain_route() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.TEAM, "Racket")
	if match_node == null:
		return
	var jammed := 0
	var reached := 0
	var t := 0.0
	while t < 5.5:
		await create_timer(0.25).timeout
		t += 0.25
		var on_square := 0
		for fighter in match_node.fighters:
			if not fighter.alive or not fighter.is_bot:
				continue
			var flat := Vector2(fighter.global_position.x, fighter.global_position.z)
			if flat.length() <= 7.6:
				on_square += 1
			var speed := Vector2(fighter.velocity.x, fighter.velocity.z).length()
			if flat.length() < 3.5 and speed < 0.45:
				jammed += 1
		reached = max(reached, on_square)
	if reached < 6:
		_fail("bots did not route onto the square, reached=%d jammed=%d" % [reached, jammed])
	elif jammed > 0:
		_fail("bots jammed on the fountain, jammed_samples=%d" % jammed)
	else:
		print("FOUNTAIN_OK reached=", reached, " jammed=", jammed)


func _test_match_progress() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.TEAM, "Racket")
	if match_node == null:
		return
	for fighter in match_node.fighters:
		fighter.set_physics_process(false)
		if fighter.team == 0:
			fighter.global_position = Vector3(randf_range(-2.0, 2.0), 0.2, randf_range(-2.0, 2.0))
		else:
			fighter.global_position = Vector3(18, 0.2, -18)
	await create_timer(1.2).timeout
	if match_node.team_scores[0] < 1:
		_fail("holding the square did not advance the match, score=%s" % str(match_node.team_scores))
	elif match_node.team_scores[1] != 0:
		_fail("empty team scored during match progress check")
	else:
		print("PROGRESS_OK score=", match_node.team_scores[0])


func _test_full_roster() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.TEAM, "Racket")
	if match_node == null:
		return
	var seen := {}
	for fighter in match_node.fighters:
		seen[str(fighter.hero_name)] = true
	for hero_name in ["Patch", "Hex", "Static"]:
		if not seen.has(hero_name):
			_fail("6v6 never spawned %s, roster=%s" % [hero_name, str(seen.keys())])
			return
	if match_node.fighters.size() != 12:
		_fail("expected 12 fighters after roster fill, got %d" % match_node.fighters.size())
		return
	print("ROSTER_OK ", seen.keys())


func _test_hit_leaves_target_clear() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.RANGE, "Racket")
	if match_node == null:
		return
	var player = match_node.local_player
	var near = _find(match_node, "NEAR")
	if player == null or near == null:
		_fail("range target missing for hit fx")
		return
	player.global_position = Vector3(0, 0.2, 0)
	player.yaw = 0.0
	player.pitch = _pitch_to(player, near, 1.05)
	var flash = player.view_gun.get_node_or_null("Muzzle") if player.view_gun != null else null
	if flash == null or flash.texture == null or flash.texture.get_image() == null:
		_fail("local muzzle flash missing")
		return
	var flash_image: Image = flash.texture.get_image()
	if flash_image.get_pixel(2, 2).a > 0.05:
		_fail("muzzle flash still has an opaque black backing")
		return
	player.ammo = player.MAG_SIZE
	player.reloading = 0.0
	player.fire_cd = 0.0
	player.shot_index = 0
	var before: float = near.health
	player._fire()
	await physics_frame
	await process_frame
	if near.health >= before - 0.2:
		_fail("hit fx test missed the target")
		return
	var covering := 0
	var aim: Vector3 = near.global_position + Vector3(0, 1.05, 0)
	for child in match_node.get_children():
		if child is MeshInstance3D and child.mesh is QuadMesh:
			var quad: QuadMesh = child.mesh
			var span: float = max(quad.size.x, quad.size.y) * max(child.scale.x, child.scale.y)
			if child.global_position.distance_to(aim) < 1.1 and span > 0.2:
				covering += 1
	if covering > 0:
		_fail("successful shot left %d square(s) covering the target" % covering)
	else:
		print("HITFX_OK")


func _test_spawn_protect_feedback() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.DUEL, "Racket")
	if match_node == null:
		return
	var player = match_node.local_player
	var rival = match_node.fighters[1]
	if player == null or rival == null:
		_fail("duel fighters missing for protect feedback")
		return
	rival.set_physics_process(false)
	player.set_physics_process(false)
	# The fountain statue occupies the square center. These checks need a clear lane.
	player.global_position = Vector3(8, 0.2, 4)
	rival.global_position = Vector3(8, 0.2, -2)
	player.yaw = 0.0
	player.pitch = _pitch_to(player, rival, 1.05)
	rival.protect_left = 1.0
	player.protect_left = 0.0
	player.fire_cd = 0.0
	player.shot_index = 0
	match_node.hit_marker = 0.0
	await physics_frame
	await physics_frame
	var before: float = rival.health
	player._fire()
	await physics_frame
	if rival.health < before - 0.1:
		_fail("spawn protection did not block damage")
	elif match_node.hit_marker > 0.0:
		_fail("protected hit still showed a hit marker")
	else:
		print("PROTECT_OK")


func _test_ally_pass_through() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.TEAM, "Racket")
	if match_node == null:
		return
	var player = match_node.local_player
	var ally = null
	var enemy = null
	for fighter in match_node.fighters:
		fighter.set_physics_process(false)
		if fighter != player and fighter.team == player.team and ally == null:
			ally = fighter
		elif fighter.team != player.team and enemy == null:
			enemy = fighter
	if player == null or ally == null or enemy == null:
		_fail("team fighters missing for ally pass-through")
		return
	player.global_position = Vector3(8, 0.2, 6)
	ally.global_position = Vector3(8, 0.2, 2)
	enemy.global_position = Vector3(8, 0.2, -2)
	player.yaw = 0.0
	player.pitch = _pitch_to(player, enemy, 1.05)
	player.protect_left = 0.0
	ally.protect_left = 0.0
	enemy.protect_left = 0.0
	player.fire_cd = 0.0
	player.shot_index = 0
	await physics_frame
	await physics_frame
	var ally_hp: float = ally.health
	var enemy_hp: float = enemy.health
	player._fire()
	await physics_frame
	if ally.health < ally_hp - 0.1:
		_fail("shot damaged an ally")
	elif enemy.health >= enemy_hp - 0.2:
		_fail("ally blocked the shot, enemy hp %.1f" % enemy.health)
	else:
		print("ALLY_OK enemy_drop=", enemy_hp - enemy.health)


func _test_bind_respects_protect() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.DUEL, "Hex")
	if match_node == null:
		return
	var player = match_node.local_player
	var rival = match_node.fighters[1]
	if player == null or rival == null:
		_fail("duel fighters missing for protected bind")
		return
	rival.set_physics_process(false)
	# The fountain statue occupies the square center. These checks need a clear lane.
	player.global_position = Vector3(8, 0.2, 4)
	rival.global_position = Vector3(8, 0.2, -2)
	player.yaw = 0.0
	rival.protect_left = 1.0
	player.cd_e = 0.0
	await physics_frame
	player._use_e()
	if rival.slow_left > 0.0:
		_fail("Hex Bind slowed a spawn-protected rival")
	else:
		print("BIND_PROTECT_OK")


func _test_dummy_corpse_passthrough() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.RANGE, "Racket")
	if match_node == null:
		return
	var player = match_node.local_player
	var near = _find(match_node, "NEAR")
	var mid = _find(match_node, "MID")
	if player == null or near == null or mid == null:
		_fail("range targets missing for corpse pass-through")
		return
	near.apply_damage(999.0, player, false)
	if near.alive:
		_fail("dummy did not die for corpse test")
		return
	# MID is off to the side, so line NEAR up with a shot past the corpse toward open space
	# and confirm the corpse is no longer hittable.
	if near.body != null and near.body.collision_layer != 0:
		_fail("dead dummy body still hittable")
		return
	player.global_position = Vector3(0, 0.2, 0)
	player.yaw = 0.0
	player.pitch = _pitch_to(player, near, 1.05)
	player.fire_cd = 0.0
	player.shot_index = 0
	match_node.hit_marker = 0.0
	var mid_hp: float = mid.health
	player._fire()
	await physics_frame
	if match_node.hit_marker > 0.0:
		_fail("shot registered a hit on a dead dummy")
	elif mid.health < mid_hp - 0.1:
		_fail("corpse test accidentally hit MID")
	else:
		print("CORPSE_OK")


func _test_walk_chip_ignored() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.TEAM, "Racket")
	if match_node == null:
		return
	var player = match_node.local_player
	var enemy = null
	for fighter in match_node.fighters:
		fighter.set_physics_process(false)
		if enemy == null and fighter.team != player.team and fighter.is_bot:
			enemy = fighter
	if player == null or enemy == null:
		_fail("team fighters missing for walk chip")
		return
	player.global_position = Vector3(8, 0.2, 4)
	enemy.global_position = Vector3(8, 0.2, -2)
	enemy.yaw = PI
	enemy.pitch = _pitch_to(enemy, player, 1.05)
	player.protect_left = 0.0
	player.want_fire = false
	enemy.fire_cd = 0.0
	enemy.shot_index = 0
	enemy.ammo = enemy.MAG_SIZE
	await physics_frame
	await physics_frame
	var before: float = player.health
	enemy._fire()
	await physics_frame
	if player.health < before - 0.1:
		_fail("walking player still took bot chip, hp=%.1f" % player.health)
		return
	player.want_fire = true
	enemy.fire_cd = 0.0
	enemy.shot_index = 0
	before = player.health
	enemy._fire()
	await physics_frame
	if player.health >= before - 0.1:
		_fail("bot shot did not damage a player who was firing")
	else:
		print("WALKCHIP_OK")


func _test_house_pathing() -> void:
	var match_node = await _open_match(root.get_node("Game").Mode.DUEL, "Racket")
	if match_node == null:
		return
	var player = match_node.local_player
	var rival = match_node.fighters[1]
	if player == null or rival == null:
		_fail("duel fighters missing for house pathing")
		return
	player.set_physics_process(false)
	player.protect_left = 99.0
	rival.protect_left = 0.0
	# House collider sits at (22, -18). Start the bot north of it and the player south of it.
	rival.global_position = Vector3(22, 0.2, -10)
	player.global_position = Vector3(22, 0.2, -26)
	await physics_frame
	var start_d: float = rival.global_position.distance_to(player.global_position)
	var jammed := 0
	var pressed := 0
	var closest := start_d
	var rounded := false
	var t := 0.0
	while t < 5.0:
		await create_timer(0.25).timeout
		t += 0.25
		var p: Vector3 = rival.global_position
		closest = min(closest, p.distance_to(player.global_position))
		if closest < 8.0:
			rounded = true
		var speed := Vector2(rival.velocity.x, rival.velocity.z).length()
		var against_house := absf(p.x - 22.0) <= 5.0 and absf(p.z + 18.0) <= 4.4 and speed < 0.45
		if against_house:
			jammed += 1
		var touching := absf(p.x - 22.0) <= 4.85 and absf(p.z + 18.0) <= 4.05
		if rounded and touching:
			pressed += 1
	if jammed > 4:
		_fail("bot jammed on a house, jammed_samples=%d closest=%.1f" % [jammed, closest])
	elif closest > start_d - 4.0:
		_fail("bot did not path around the house, start=%.1f closest=%.1f" % [start_d, closest])
	elif pressed > 1:
		_fail("bot pressed into the house after rounding, pressed=%d closest=%.1f" % [pressed, closest])
	else:
		print("HOUSE_OK start=", start_d, " closest=", closest, " jammed=", jammed, " pressed=", pressed)


func _open_match(mode: int, hero: String) -> Node:
	var game = root.get_node("Game")
	game.mode = mode
	game.hero = hero
	var err := change_scene_to_file("res://scenes/match.tscn")
	if err != OK:
		_fail("match scene failed to open")
		return null
	await process_frame
	await process_frame
	await create_timer(0.9).timeout
	if current_scene == null:
		_fail("match did not load")
		return null
	return current_scene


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
		print("GAMEPLAY_OK")
		quit(0)
	else:
		print("GAMEPLAY_FAIL ", failures)
		quit(1)
