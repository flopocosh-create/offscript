extends CharacterBody3D

const FigureBuilder := preload("res://scripts/art/figure_builder.gd")
const ProjectileScript := preload("res://scripts/combat/projectile.gd")

const MAX_HEALTH := 200.0
const MAG_SIZE := 32
const BODY_DAMAGE := 15.5
const HEAD_MULT := 1.9
const FIRE_INTERVAL := 0.09
const RELOAD_TIME := 1.45
const WALK_SPEED := 7.15
const GRAVITY := 26.0
const JUMP_VELOCITY := 8.6
const RESPAWN_PROTECT := 1.1

var display_name := "RACKET"
var team := 0
var is_local_player := false
var is_bot := false
var suit_color := Color(0.16, 0.16, 0.17)
var accent_color := Color(0.55, 0.16, 0.14)

var health := MAX_HEALTH
var ammo := MAG_SIZE
var alive := true
var kills := 0
var deaths := 0
var ult_charge := 0.0

var yaw := 0.0
var pitch := 0.0
var match_ref: Node = null
var brain: Node = null

var wish := Vector2.ZERO
var want_jump := false
var want_fire := false
var want_reload := false
var want_melee := false
var want_ability_q := false
var want_ability_e := false
var want_ability_shift := false
var want_ultimate := false

var reloading := 0.0
var fire_cd := 0.0
var cooked_left := 0.0
var getaway_left := 0.0
var ult_left := 0.0
var cd_q := 0.0
var cd_e := 0.0
var cd_shift := 0.0
var dash_left := 0.0
var dash_velocity := Vector3.ZERO
var melee_cd := 0.0
var protect_left := 0.0
var step_timer := 0.0
var recoil := 0.0
var last_attacker: Node = null

var camera: Camera3D
var head_pivot: Node3D
var view_gun: Node3D
var figure: Node3D
var head_body: StaticBody3D
var body_shape: CollisionShape3D

func setup(p_name: String, p_team: int, local_player: bool, bot: bool, host: Node) -> void:
	display_name = p_name
	team = p_team
	is_local_player = local_player
	is_bot = bot
	match_ref = host
	name = p_name.replace(" ", "_")


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.2
	_build_collision()
	_build_visuals()
	if is_bot:
		brain = preload("res://scripts/combat/bot_brain.gd").new()
		brain.name = "Brain"
		add_child(brain)
		brain.fighter = self


func _build_collision() -> void:
	body_shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.7
	body_shape.shape = capsule
	body_shape.position = Vector3(0, 0.85, 0)
	add_child(body_shape)
	set_meta("fighter", self)

	head_body = StaticBody3D.new()
	head_body.name = "Head"
	head_body.collision_layer = 4
	head_body.collision_mask = 0
	head_body.set_meta("fighter", self)
	head_body.set_meta("headshot", true)
	var head_shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.28
	head_shape.shape = sphere
	head_body.add_child(head_shape)
	head_body.position = Vector3(0, 1.68, 0)
	add_child(head_body)


func _build_visuals() -> void:
	FigureBuilder.add_racket(self, suit_color, accent_color)
	figure = get_node("Figure")
	head_pivot = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0, 1.62, 0)
	add_child(head_pivot)
	if is_local_player:
		figure.visible = false
		camera = Camera3D.new()
		camera.current = true
		camera.fov = Settings.fov
		camera.near = 0.05
		head_pivot.add_child(camera)
		view_gun = FigureBuilder.add_viewmodel(camera)
	else:
		camera = null


func eye_position() -> Vector3:
	return global_position + Vector3(0, 1.62, 0)


func aim_direction() -> Vector3:
	var basis_yaw := Basis(Vector3.UP, yaw)
	var pitch_basis := Basis(Vector3.RIGHT, pitch)
	return (basis_yaw * pitch_basis * Vector3(0, 0, -1)).normalized()


func _unhandled_input(event: InputEvent) -> void:
	if not is_local_player or not alive or match_ref == null or match_ref.paused_match or match_ref.match_over:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * Settings.mouse_sensitivity * 0.01
		var invert := -1.0 if Settings.invert_y else 1.0
		pitch -= event.relative.y * Settings.mouse_sensitivity * 0.01 * invert
		pitch = clamp(pitch, deg_to_rad(-85.0), deg_to_rad(85.0))


func _physics_process(delta: float) -> void:
	if match_ref == null:
		return
	_tick_timers(delta)
	if not alive:
		velocity = Vector3.ZERO
		return
	if match_ref.match_over or match_ref.paused_match:
		if is_local_player:
			_apply_look()
		return

	if is_local_player:
		_read_player_input()
	elif is_bot and brain != null:
		brain.think(delta)

	_try_abilities()
	_move(delta)
	_apply_look()
	_combat(delta)
	_footsteps(delta)
	if camera != null:
		camera.fov = Settings.fov


func _tick_timers(delta: float) -> void:
	fire_cd = max(0.0, fire_cd - delta)
	reloading = max(0.0, reloading - delta)
	cooked_left = max(0.0, cooked_left - delta)
	getaway_left = max(0.0, getaway_left - delta)
	ult_left = max(0.0, ult_left - delta)
	cd_q = max(0.0, cd_q - delta)
	cd_e = max(0.0, cd_e - delta)
	cd_shift = max(0.0, cd_shift - delta)
	dash_left = max(0.0, dash_left - delta)
	melee_cd = max(0.0, melee_cd - delta)
	protect_left = max(0.0, protect_left - delta)
	recoil = move_toward(recoil, 0.0, delta * 8.0)
	if reloading == 0.0 and ammo <= 0 and alive and not want_reload:
		# Auto-reload when the drum runs dry, after the empty click has had a beat.
		pass
	if reloading > 0.0 and reloading <= delta:
		ammo = MAG_SIZE


func _read_player_input() -> void:
	wish = Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	if wish.length() > 1.0:
		wish = wish.normalized()
	want_jump = Input.is_action_just_pressed("jump")
	want_fire = Input.is_action_pressed("fire")
	want_reload = Input.is_action_just_pressed("reload")
	want_melee = Input.is_action_just_pressed("melee")
	want_ability_q = Input.is_action_just_pressed("ability_q")
	want_ability_e = Input.is_action_just_pressed("ability_e")
	want_ability_shift = Input.is_action_just_pressed("ability_shift")
	want_ultimate = Input.is_action_just_pressed("ultimate")


func _try_abilities() -> void:
	if want_ability_q and cd_q <= 0.0:
		_sidestep()
	if want_ability_e and cd_e <= 0.0:
		cooked_left = 4.5
		cd_e = 11.0
		if is_local_player:
			AudioDirector.play("dash", 0.8)
			match_ref.toast("COOKED BOOKS")
	if want_ability_shift and cd_shift <= 0.0:
		getaway_left = 1.15
		cd_shift = 7.5
		if is_local_player:
			AudioDirector.play("dash", 1.15)
	if want_ultimate and ult_charge >= 100.0 and ult_left <= 0.0:
		ult_charge = 0.0
		ult_left = 7.0
		AudioDirector.play("ult")
		if is_local_player:
			match_ref.toast("BUSINESS EXPENSE")
	want_ability_q = false
	want_ability_e = false
	want_ability_shift = false
	want_ultimate = false


func _sidestep() -> void:
	var dir := aim_direction()
	dir.y = 0.0
	dir = dir.normalized()
	var right := Vector3.UP.cross(dir).normalized()
	var move := Vector3.ZERO
	if wish.length() > 0.1:
		move = (right * wish.x + dir * -wish.y).normalized()
	else:
		move = right
	dash_velocity = move * 18.0
	dash_left = 0.16
	cd_q = 5.0
	AudioDirector.play_at("dash", global_position, randf_range(0.95, 1.1))


func _move(delta: float) -> void:
	var speed := WALK_SPEED
	if getaway_left > 0.0:
		speed *= 1.48
	if ult_left > 0.0:
		speed *= 1.12
	if cooked_left > 0.0:
		speed *= 1.06
	var basis_yaw := Basis(Vector3.UP, yaw)
	var direction := basis_yaw * Vector3(wish.x, 0.0, wish.y)
	if direction.length() > 1.0:
		direction = direction.normalized()
	if dash_left > 0.0:
		velocity.x = dash_velocity.x
		velocity.z = dash_velocity.z
	else:
		var target := direction * speed
		var accel := 48.0 if is_on_floor() else 18.0
		velocity.x = move_toward(velocity.x, target.x, accel * delta)
		velocity.z = move_toward(velocity.z, target.z, accel * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif want_jump:
		velocity.y = JUMP_VELOCITY
	want_jump = false
	move_and_slide()


func _apply_look() -> void:
	rotation.y = yaw
	if head_pivot != null:
		head_pivot.rotation.x = pitch
	if view_gun != null:
		view_gun.position = Vector3(0.28, -0.22 - recoil * 0.02, -0.48 + recoil * 0.04)
		view_gun.rotation_degrees.x = recoil * 4.0


func _combat(delta: float) -> void:
	if want_reload and reloading <= 0.0 and ammo < MAG_SIZE:
		_begin_reload()
	want_reload = false
	if ammo <= 0 and reloading <= 0.0:
		_begin_reload()
	if want_melee and melee_cd <= 0.0:
		_melee()
	want_melee = false
	if want_fire and fire_cd <= 0.0 and reloading <= 0.0 and ammo > 0:
		_fire()
	elif want_fire and ammo <= 0 and fire_cd <= 0.0 and is_local_player:
		AudioDirector.play("empty")
		fire_cd = 0.2


func _begin_reload() -> void:
	reloading = RELOAD_TIME * (0.7 if ult_left > 0.0 else 1.0)
	AudioDirector.play_at("reload", global_position, randf_range(0.95, 1.05))


func _fire() -> void:
	ammo -= 1
	var interval := FIRE_INTERVAL
	if ult_left > 0.0:
		interval *= 0.7
	fire_cd = interval
	recoil = min(1.4, recoil + 0.35)
	var dir := aim_direction()
	var spread := 0.016
	if ult_left > 0.0:
		spread = 0.004
	elif cooked_left > 0.0:
		spread = 0.01
	if wish.length() > 0.2:
		spread += 0.008
	dir = (dir + Vector3(randf_range(-spread, spread), randf_range(-spread, spread), randf_range(-spread, spread))).normalized()
	var ricochets := 1
	if cooked_left > 0.0:
		ricochets = 3
	if ult_left > 0.0:
		ricochets = 4
	var pellet = ProjectileScript.new()
	match_ref.add_child(pellet)
	var muzzle := eye_position() + dir * 0.6
	if is_local_player and camera != null:
		muzzle = camera.global_position + dir * 0.55
	pellet.setup(muzzle, dir, self, ricochets, BODY_DAMAGE, match_ref)
	if match_ref.has_method("request_shot") and (Game.mode == Game.Mode.HOST or Game.mode == Game.Mode.CLIENT):
		match_ref.request_shot(muzzle, dir, ricochets)
	if is_local_player:
		AudioDirector.play("gunshot", randf_range(0.94, 1.06))
	else:
		AudioDirector.play_at("gunshot", global_position, randf_range(0.92, 1.05))
	pitch = clamp(pitch + deg_to_rad(0.28 if ult_left <= 0.0 else 0.12), deg_to_rad(-85.0), deg_to_rad(85.0))


func _melee() -> void:
	melee_cd = 0.7
	var origin := eye_position()
	var dir := aim_direction()
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * 2.3)
	query.collision_mask = 2 | 4
	query.exclude = [get_rid(), head_body.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	AudioDirector.play_at("hit", origin + dir, 0.7)
	if hit.is_empty():
		return
	var collider = hit.collider
	if collider != null and collider.has_meta("fighter"):
		var victim = collider.get_meta("fighter")
		if victim != null and victim != self and victim.alive:
			if victim.team == team and not match_ref.free_for_all:
				return
			if match_ref.has_method("resolve_hit"):
				match_ref.resolve_hit(victim, 42.0, self, collider.has_meta("headshot"))
			else:
				victim.apply_damage(42.0, self, collider.has_meta("headshot"))
			if is_local_player:
				match_ref.note_hit(collider.has_meta("headshot"))


func apply_damage(amount: float, attacker: Node, headshot: bool) -> void:
	if not alive or protect_left > 0.0:
		return
	if attacker != null and attacker.team == team and attacker != self and not match_ref.free_for_all:
		return
	health = max(0.0, health - amount)
	last_attacker = attacker
	if attacker != null and attacker.has_method("add_ult"):
		attacker.add_ult(amount * 0.22)
	if is_local_player:
		match_ref.note_hurt()
	if health <= 0.0:
		_die(attacker, headshot)
	else:
		AudioDirector.play_at("headshot" if headshot else "hit", global_position, randf_range(0.95, 1.08))


func add_ult(amount: float) -> void:
	if ult_left > 0.0:
		return
	ult_charge = min(100.0, ult_charge + amount)


func heal(amount: float) -> void:
	if not alive:
		return
	health = min(MAX_HEALTH, health + amount)


func _die(killer: Node, headshot: bool) -> void:
	alive = false
	deaths += 1
	health = 0.0
	velocity = Vector3.ZERO
	collision_layer = 0
	head_body.collision_layer = 0
	if figure != null:
		figure.visible = false
	if view_gun != null:
		view_gun.visible = false
	if killer != null and killer.has_method("add_ult"):
		killer.kills += 1
		killer.add_ult(18.0)
	AudioDirector.play_at("elim", global_position)
	match_ref.on_elimination(self, killer, headshot)


func respawn_at(at: Vector3, face_yaw: float) -> void:
	global_position = at
	yaw = face_yaw
	pitch = 0.0
	velocity = Vector3.ZERO
	health = MAX_HEALTH
	ammo = MAG_SIZE
	alive = true
	reloading = 0.0
	cooked_left = 0.0
	getaway_left = 0.0
	ult_left = 0.0
	protect_left = RESPAWN_PROTECT
	collision_layer = 2
	head_body.collision_layer = 4
	if figure != null:
		figure.visible = not is_local_player
	if view_gun != null:
		view_gun.visible = true
	if camera != null:
		camera.current = true
	_apply_look()


func _footsteps(delta: float) -> void:
	if not is_on_floor() or not alive:
		return
	var planar := Vector2(velocity.x, velocity.z).length()
	if planar < 1.2:
		return
	step_timer -= delta
	if step_timer <= 0.0:
		step_timer = 0.34 if getaway_left <= 0.0 else 0.24
		AudioDirector.play_at("footstep", global_position, randf_range(0.85, 1.1))
