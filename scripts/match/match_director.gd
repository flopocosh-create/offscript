extends Node3D

const FighterScript := preload("res://scripts/combat/fighter.gd")
const TargetScript := preload("res://scripts/combat/target_dummy.gd")
const PleasantvilleScript := preload("res://scripts/world/pleasantville.gd")
const RangeScript := preload("res://scripts/world/practice_range.gd")
const SliceScript := preload("res://scripts/world/slice_street.gd")
const HudScript := preload("res://scripts/ui/hud.gd")
const ChromeHudScript := preload("res://scripts/ui/chrome_hud.gd")
const Heroes := preload("res://scripts/combat/heroes.gd")

const RESPAWN_TIME := 5.0

var fighters: Array = []
var local_player: CharacterBody3D = null
var free_for_all := false
var match_over := false
var paused_match := false
var world: Node3D
var hud: CanvasLayer
var kill_feed: Array[String] = []
var hit_marker := 0.0
var hit_was_head := false
var hurt_marker := 0.0
var hurt_dir_left := 0.0
var hurt_from := Vector3.ZERO
var hurt_has_dir := false
var toast_text := ""
var toast_left := 0.0
var status_text := ""
var pickups: Array = []
var respawn_queue: Array = []
var winner_name := ""
var score_to_win := 10
var team_scores := [0, 0]
var control_score := [0.0, 0.0]
var control_owner := -1
var control_contested := false
var elapsed := 0.0
var practice := false
var slice := false

var net_peer: ENetMultiplayerPeer
var waiting_for_peer := false
var remote_peer_id := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioDirector.play_music("music_match")
	AudioDirector.play_ambience()
	slice = Game.mode == Game.Mode.SLICE
	practice = Game.mode == Game.Mode.RANGE or slice
	if slice:
		world = SliceScript.new()
	elif practice:
		world = RangeScript.new()
	else:
		world = PleasantvilleScript.new()
	world.name = "World"
	add_child(world)
	world.build()
	if not practice:
		_spawn_pickups()
	# Prototype matches keep the combat HUD. The slice uses the cut chrome HUD.
	hud = ChromeHudScript.new() if slice else HudScript.new()
	hud.match_ref = self
	add_child(hud)
	match Game.mode:
		Game.Mode.SLICE:
			free_for_all = true
			score_to_win = 999
			_start_slice()
		Game.Mode.RANGE:
			free_for_all = true
			score_to_win = 999
			_start_range()
		Game.Mode.DUEL:
			free_for_all = false
			score_to_win = 10
			_start_offline(false)
		Game.Mode.BRAWL:
			free_for_all = true
			score_to_win = 10
			_start_offline(true)
		Game.Mode.TEAM:
			free_for_all = false
			score_to_win = 50
			_start_team()
		Game.Mode.HOST:
			_start_host()
		Game.Mode.CLIENT:
			_start_client()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if hud != null and not practice and Game.mode != Game.Mode.HOST and Game.mode != Game.Mode.CLIENT:
		hud.show_intro(status_text)


func _start_range() -> void:
	local_player = _spawn_fighter(Game.hero.to_upper(), Game.hero, 0, true, false, world.spawn_points[0], 0.0)
	status_text = "PRACTICE RANGE  ·  %s" % Game.hero.to_upper()
	for spot in world.target_spots:
		_spawn_target(spot.name, spot.at, spot.move)


func _start_slice() -> void:
	Game.hero = "Racket"
	# Spawn faces down the block, toward the arch.
	local_player = _spawn_fighter("RACKET", "Racket", 0, true, false, world.spawn_points[0], 0.0)
	status_text = "PLEASANTVILLE  ·  RACKET  ·  TOMMY"
	for spot in world.target_spots:
		_spawn_target(spot.name, spot.at, spot.move)


func _start_offline(brawl: bool) -> void:
	local_player = _spawn_fighter(Game.hero.to_upper(), Game.hero, 0, true, false, world.spawn_points[0], 0.0)
	if brawl:
		var names := ["UNDERSTUDY", "STAND-IN", "WALK-ON"]
		for i in names.size():
			var hero: String = Heroes.ORDER[(i + 1) % Heroes.ORDER.size()]
			_spawn_fighter(names[i], hero, i + 1, false, true, world.spawn_points[i + 1], PI)
		status_text = "NEIGHBORHOOD BRAWL  ·  FIRST TO 10"
	else:
		_spawn_fighter("THE UNDERSTUDY", "Brute", 1, false, true, world.spawn_points[1], PI)
		status_text = "PLEASANTVILLE DUEL  ·  FIRST TO 10"


func _start_team() -> void:
	local_player = _spawn_fighter(Game.hero.to_upper(), Game.hero, 0, true, false, world.team_spawns[0][0], 0.0)
	var picks := _team_hero_picks(Game.hero)
	for i in 5:
		_spawn_fighter("INK %d" % (i + 1), picks[0][i], 0, false, true, world.team_spawns[0][i + 1], 0.0)
	for i in 6:
		_spawn_fighter("REEL %d" % (i + 1), picks[1][i], 1, false, true, world.team_spawns[1][i], PI)
	status_text = "FINAL CUT  ·  HOLD THE SQUARE  ·  FIRST TO 50"


func _team_hero_picks(player_hero: String) -> Array:
	# Walk the full roster so Patch, Hex, and Static are not stranded at the end of ORDER.
	var order: Array = Heroes.ORDER.duplicate()
	var start := order.find(player_hero)
	if start < 0:
		start = 0
	var ink: Array = []
	var reel: Array = []
	for i in 5:
		ink.append(order[(start + 1 + i) % order.size()])
	for i in 6:
		reel.append(order[(start + 6 + i) % order.size()])
	return [ink, reel]


func _spawn_fighter(p_name: String, hero: String, team: int, local: bool, bot: bool, at: Vector3, face: float) -> CharacterBody3D:
	var fighter: CharacterBody3D = FighterScript.new()
	fighter.setup(p_name, team, local, bot, self, hero)
	add_child(fighter)
	fighter.respawn_at(at, face)
	fighters.append(fighter)
	return fighter


func _spawn_target(p_name: String, at: Vector3, moving: bool) -> void:
	var target = TargetScript.new()
	target.setup(p_name, self, moving)
	target.position = at
	add_child(target)
	fighters.append(target)


func _spawn_pickups() -> void:
	for point in world.pickup_points:
		var area := Area3D.new()
		area.collision_layer = 0
		area.collision_mask = 2
		area.monitoring = true
		area.position = point
		var shape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 0.7
		shape.shape = sphere
		area.add_child(shape)
		var mesh := MeshInstance3D.new()
		var bottle := CylinderMesh.new()
		bottle.top_radius = 0.16
		bottle.bottom_radius = 0.2
		bottle.height = 0.5
		mesh.mesh = bottle
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.12, 0.1)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material_override = mat
		area.add_child(mesh)
		area.body_entered.connect(_on_pickup.bind(area))
		add_child(area)
		pickups.append({"node": area, "ready": true, "timer": 0.0})


func _on_pickup(body: Node, area: Area3D) -> void:
	if match_over or not body.has_meta("fighter"):
		return
	var fighter = body.get_meta("fighter")
	if fighter == null or not fighter.alive or fighter.health >= fighter.MAX_HEALTH:
		return
	for item in pickups:
		if item.node == area and item.ready:
			fighter.heal(55.0)
			item.ready = false
			item.timer = 10.0
			area.visible = false
			area.set_deferred("monitoring", false)
			AudioDirector.play_at("pickup", area.global_position)
			if fighter.is_local_player:
				toast("INK REFILL")
			return


func _physics_process(delta: float) -> void:
	if not match_over:
		elapsed += delta
		if Game.mode == Game.Mode.TEAM:
			_tick_control(delta)
	hit_marker = max(0.0, hit_marker - delta)
	hurt_marker = max(0.0, hurt_marker - delta)
	hurt_dir_left = max(0.0, hurt_dir_left - delta)
	toast_left = max(0.0, toast_left - delta)
	for item in pickups:
		if not item.ready:
			item.timer -= delta
			if item.timer <= 0.0:
				item.ready = true
				item.node.visible = true
				item.node.set_deferred("monitoring", true)
	var still: Array = []
	for entry in respawn_queue:
		entry.time -= delta
		if entry.time <= 0.0:
			_respawn(entry.fighter)
		else:
			still.append(entry)
	respawn_queue = still
	if Game.mode == Game.Mode.HOST or Game.mode == Game.Mode.CLIENT:
		_net_tick()
		if Game.mode == Game.Mode.HOST and not waiting_for_peer:
			_broadcast_vitals()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not match_over:
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	paused_match = not paused_match
	get_tree().paused = paused_match
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused_match else Input.MOUSE_MODE_CAPTURED
	if hud != null:
		hud.set_paused(paused_match)


func resolve_hit(victim: Node, amount: float, attacker: Node, headshot: bool) -> bool:
	if Game.mode == Game.Mode.CLIENT:
		return false
	if victim == null or not victim.alive:
		return false
	var landed := false
	if victim.has_method("apply_damage"):
		landed = bool(victim.apply_damage(amount, attacker, headshot))
	if landed and Game.mode == Game.Mode.HOST:
		_broadcast_vitals()
	return landed


func _broadcast_vitals() -> void:
	if Game.mode != Game.Mode.HOST:
		return
	var packet: Array = []
	for fighter in fighters:
		packet.append({
			"peer": int(fighter.get_meta("peer_id")) if fighter.has_meta("peer_id") else 0,
			"name": fighter.display_name,
			"hp": fighter.health,
			"alive": fighter.alive,
			"kills": fighter.kills,
			"deaths": fighter.deaths,
			"ult": fighter.ult_charge,
			"wait": respawn_left(fighter),
		})
		if fighter.last_attacker != null and is_instance_valid(fighter.last_attacker):
			packet[-1]["from"] = fighter.last_attacker.global_position
	rpc("client_vitals", packet)


@rpc("authority", "reliable")
func client_vitals(packet: Array) -> void:
	if Game.mode != Game.Mode.CLIENT:
		return
	for row in packet:
		var peer_id := int(row.get("peer", 0))
		for fighter in fighters:
			var matched := false
			if peer_id != 0 and fighter.has_meta("peer_id"):
				matched = int(fighter.get_meta("peer_id")) == peer_id
			elif fighter.display_name == row.name:
				matched = true
			if matched:
				if float(row.hp) < fighter.health:
					fighter.combat_left = fighter.OUT_OF_COMBAT
					if fighter.is_local_player:
						if row.has("from"):
							note_hurt(row.from)
						else:
							note_hurt()
				fighter.health = row.hp
				fighter.kills = row.kills
				fighter.deaths = row.deaths
				fighter.ult_charge = row.ult
				if fighter.alive and not row.alive:
					fighter.alive = false
					fighter.collision_layer = 0
					if fighter.head_body:
						fighter.head_body.collision_layer = 0
					if fighter.figure:
						fighter.figure.visible = false
					if fighter.view_gun:
						fighter.view_gun.visible = false
				elif not fighter.alive and row.alive:
					if fighter.is_local_player:
						fighter.respawn_at(world.spawn_points[1], 0.0)
					else:
						fighter.alive = true
						fighter.health = row.hp
						fighter.collision_layer = 2
						if fighter.head_body:
							fighter.head_body.collision_layer = 4
						if fighter.figure:
							fighter.figure.visible = true
				else:
					fighter.alive = row.alive
					fighter.health = row.hp
				_sync_client_wait(fighter, float(row.get("wait", 0.0)))


func _tick_control(delta: float) -> void:
	var counts := [0, 0]
	for fighter in fighters:
		if not fighter.alive:
			continue
		var flat := Vector2(fighter.global_position.x, fighter.global_position.z)
		if flat.length() <= 7.6:
			counts[fighter.team] += 1
	control_contested = counts[0] > 0 and counts[1] > 0
	if control_contested or counts[0] == counts[1]:
		control_owner = -1
		status_text = "FINAL CUT  ·  SQUARE CONTESTED" if control_contested else "FINAL CUT  ·  HOLD THE SQUARE  ·  FIRST TO 50"
		return
	control_owner = 0 if counts[0] > counts[1] else 1
	control_score[control_owner] += delta * 2.4
	team_scores[control_owner] = int(control_score[control_owner])
	status_text = "FINAL CUT  ·  %s HOLDS THE SQUARE" % ("INK" if control_owner == 0 else "REEL")
	if team_scores[control_owner] >= score_to_win:
		_end_match("INK" if control_owner == 0 else "REEL")


func note_hit(headshot: bool) -> void:
	hit_marker = 0.14
	hit_was_head = headshot
	AudioDirector.play("headshot_mark" if headshot else "hitmark", 1.0 if headshot else 1.08, -1.5)


func note_hurt(from = null) -> void:
	hurt_marker = 0.2
	if from is Vector3:
		hurt_from = from
		hurt_has_dir = true
		hurt_dir_left = 0.85
	else:
		hurt_has_dir = false


func toast(text: String) -> void:
	toast_text = text
	toast_left = 1.4


func on_elimination(victim: Node, killer: Node, headshot: bool) -> void:
	var killer_name := "THE NEIGHBORHOOD"
	if killer != null:
		killer_name = killer.display_name
	var line := "%s   %s   %s" % [killer_name, "HEADLINE" if headshot else "CUT", victim.display_name]
	kill_feed.push_front(line)
	if kill_feed.size() > 5:
		kill_feed.resize(5)
	if practice:
		return
	if Game.mode != Game.Mode.TEAM and killer != null and killer.kills >= score_to_win:
		_end_match(killer.display_name)
		return
	if victim.has_method("respawn_at"):
		respawn_queue.append({"fighter": victim, "time": RESPAWN_TIME})


func respawn_left(fighter: Node) -> float:
	for entry in respawn_queue:
		if entry.fighter == fighter:
			return entry.time
	return 0.0


func _sync_client_wait(fighter: Node, wait: float) -> void:
	for i in respawn_queue.size():
		if respawn_queue[i].fighter == fighter:
			if wait <= 0.0:
				respawn_queue.remove_at(i)
			else:
				respawn_queue[i].time = wait
			return
	if wait > 0.0:
		respawn_queue.append({"fighter": fighter, "time": wait})


func _respawn(fighter: Node) -> void:
	# The host places the respawn. A client countdown is only for the wait label.
	if Game.mode == Game.Mode.CLIENT:
		return
	if match_over or fighter == null or not fighter.has_method("respawn_at"):
		return
	var points: Array = world.spawn_points
	if Game.mode == Game.Mode.TEAM and world.team_spawns.size() > fighter.team:
		points = world.team_spawns[fighter.team]
	var best: Vector3 = points[0]
	var best_score := -1.0
	for point in points:
		var nearest := 999.0
		for other in fighters:
			if other == fighter or not other.alive:
				continue
			nearest = min(nearest, point.distance_to(other.global_position))
		if nearest > best_score:
			best_score = nearest
			best = point
	var face := PI if best.z > 0.0 else 0.0
	fighter.respawn_at(best, face)


func _end_match(name: String) -> void:
	match_over = true
	winner_name = name
	paused_match = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if hud != null:
		hud.show_result(name)
	if Game.mode == Game.Mode.HOST:
		rpc("client_match_over", name)


func resume_from_pause() -> void:
	if paused_match:
		_toggle_pause()


func leave_to_menu() -> void:
	get_tree().paused = false
	AudioDirector.shutdown()
	Game.return_to_menu()


func _start_host() -> void:
	free_for_all = false
	score_to_win = 10
	net_peer = ENetMultiplayerPeer.new()
	var err := net_peer.create_server(Game.join_port, 1)
	if err != OK:
		status_text = "COULD NOT HOST ON PORT %d" % Game.join_port
		waiting_for_peer = false
		return
	multiplayer.multiplayer_peer = net_peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	waiting_for_peer = true
	status_text = "HOSTING ON PORT %d  ·  WAITING FOR A RIVAL" % Game.join_port
	local_player = _spawn_fighter("RACKET", Game.hero, 0, true, false, world.spawn_points[0], 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _start_client() -> void:
	free_for_all = false
	score_to_win = 10
	net_peer = ENetMultiplayerPeer.new()
	var err := net_peer.create_client(Game.join_address, Game.join_port)
	if err != OK:
		status_text = "COULD NOT REACH %s" % Game.join_address
		return
	multiplayer.multiplayer_peer = net_peer
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	waiting_for_peer = true
	status_text = "CALLING %s" % Game.join_address
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_peer_connected(id: int) -> void:
	waiting_for_peer = false
	status_text = "LAN DUEL  ·  FIRST TO 10"
	var rival := _spawn_fighter("RIVAL", "Racket", 1, false, false, world.spawn_points[1], PI)
	remote_peer_id = id
	rival.set_meta("peer_id", id)
	local_player.set_meta("peer_id", 1)
	rpc_id(id, "client_begin", id)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_connected_to_server() -> void:
	status_text = "CONNECTED  ·  WAITING FOR THE HOST"


func _on_connection_failed() -> void:
	status_text = "THE LINE WENT DEAD"
	waiting_for_peer = false


func _on_server_disconnected() -> void:
	status_text = "HOST LEFT THE FRAME"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_peer_disconnected(_id: int) -> void:
	status_text = "RIVAL LEFT THE FRAME"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


@rpc("authority", "reliable")
func client_begin(peer_id: int) -> void:
	waiting_for_peer = false
	status_text = "LAN DUEL  ·  FIRST TO 10"
	local_player = _spawn_fighter("RACKET", Game.hero, 1, true, false, world.spawn_points[1], PI)
	local_player.set_meta("peer_id", peer_id)
	var host_fighter := _spawn_fighter("HOST", "Racket", 0, false, false, world.spawn_points[0], 0.0)
	host_fighter.set_meta("peer_id", 1)
	host_fighter.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _net_tick() -> void:
	if waiting_for_peer or local_player == null or multiplayer.multiplayer_peer == null:
		return
	if multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	var payload := {
		"p": local_player.global_position,
		"yaw": local_player.yaw,
		"pitch": local_player.pitch,
		"hp": local_player.health,
		"ammo": local_player.ammo,
		"alive": local_player.alive,
		"kills": local_player.kills,
		"ult": local_player.ult_charge,
	}
	if Game.mode == Game.Mode.HOST:
		if remote_peer_id != 0 and multiplayer.get_peers().has(remote_peer_id):
			rpc_id(remote_peer_id, "client_snapshot", payload)
	elif Game.mode == Game.Mode.CLIENT:
		rpc_id(1, "server_snapshot", payload)


@rpc("any_peer", "unreliable")
func server_snapshot(payload: Dictionary) -> void:
	if Game.mode != Game.Mode.HOST:
		return
	_apply_remote(payload)


@rpc("authority", "unreliable")
func client_snapshot(payload: Dictionary) -> void:
	if Game.mode != Game.Mode.CLIENT:
		return
	_apply_remote(payload)


func _apply_remote(payload: Dictionary) -> void:
	for fighter in fighters:
		if fighter == local_player:
			continue
		fighter.global_position = fighter.global_position.lerp(payload.p, 0.55)
		fighter.yaw = payload.yaw
		fighter.pitch = payload.pitch
		fighter.ammo = payload.ammo
		# Health, alive, kills, and ult stay on the host. The client learns them from vitals.
		fighter.rotation.y = fighter.yaw
		if fighter.figure != null:
			fighter.figure.visible = fighter.alive


@rpc("authority", "reliable")
func client_match_over(name: String) -> void:
	_end_match(name)


func request_shot(origin: Vector3, direction: Vector3, ricochets: int) -> void:
	if Game.mode == Game.Mode.CLIENT:
		rpc_id(1, "server_shot", origin, direction, ricochets)
	elif Game.mode == Game.Mode.HOST:
		rpc("client_shot", origin, direction, ricochets, 1)


@rpc("any_peer", "reliable")
func server_shot(origin: Vector3, direction: Vector3, ricochets: int) -> void:
	if Game.mode != Game.Mode.HOST:
		return
	var sender := multiplayer.get_remote_sender_id()
	_resolve_remote_shot(origin, direction, ricochets, sender)
	rpc("client_shot", origin, direction, ricochets, sender)


@rpc("authority", "reliable")
func client_shot(origin: Vector3, direction: Vector3, ricochets: int, shooter_peer: int) -> void:
	if Game.mode != Game.Mode.CLIENT:
		return
	if shooter_peer == multiplayer.get_unique_id():
		return
	_show_remote_tracer(origin, direction)


func _resolve_remote_shot(origin: Vector3, direction: Vector3, ricochets: int, shooter_peer: int) -> void:
	var shooter: Node = null
	for fighter in fighters:
		if fighter.has_meta("peer_id") and int(fighter.get_meta("peer_id")) == shooter_peer:
			shooter = fighter
	if shooter == null:
		return
	var Shot := preload("res://scripts/combat/shot.gd")
	Shot.trace(
		get_world_3d().direct_space_state,
		origin,
		direction,
		shooter,
		self,
		shooter.BODY_DAMAGE,
		shooter.HEAD_MULT,
		float(shooter.kit.range),
		ricochets,
		true,
		float(shooter.kit.get("falloff_start", 999.0)),
		float(shooter.kit.get("falloff_end", 999.0)),
		float(shooter.kit.get("falloff_min", 1.0))
	)


func _show_remote_tracer(origin: Vector3, direction: Vector3) -> void:
	var TracerScript := preload("res://scripts/combat/projectile.gd")
	var tracer = TracerScript.new()
	add_child(tracer)
	tracer.setup_tracer(origin, origin + direction.normalized() * 24.0)
