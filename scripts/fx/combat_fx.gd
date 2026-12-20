extends RefCounted

## Short-lived combat presentation. Gameplay still owns damage.
## Body hits stay small so the target silhouette remains readable.

const MAX_LIVE := 56

static var live := 0
static var _cache: Dictionary = {}


static func texture(path: String) -> Texture2D:
	if not _cache.has(path) or _cache[path] == null:
		_cache[path] = load(path)
	return _cache[path]


static func muzzle_flash(host: Node, at: Vector3, dir: Vector3, gun_name: String, local_view: bool) -> void:
	if host == null or not host.is_inside_tree():
		return
	if live >= MAX_LIVE:
		return
	live += 1
	var size := 0.22
	var energy := 2.1
	match gun_name:
		"scatter":
			size = 0.34
			energy = 3.0
		"needle":
			size = 0.18
			energy = 1.8
		"sprayer":
			size = 0.2
			energy = 1.9
	var root := Node3D.new()
	root.name = "MuzzleFlash"
	host.add_child(root)
	root.global_position = at
	if dir.length() > 0.05:
		var up := Vector3.UP if abs(dir.normalized().dot(Vector3.UP)) < 0.96 else Vector3.RIGHT
		root.look_at(at + dir.normalized(), up)
	if not local_view:
		_sprite(root, texture("res://assets/fx/muzzle.png"), size, Color(1.0, 0.94, 0.78, 1.0), randf() * 180.0)
		_sprite(root, texture("res://assets/fx/muzzle_core.png"), size * 0.55, Color(1.0, 0.98, 0.9, 1.0), randf() * 90.0)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.86, 0.55)
	light.light_energy = energy
	light.omni_range = 3.6 if gun_name != "scatter" else 4.6
	light.shadow_enabled = false
	root.add_child(light)
	var tween := host.create_tween()
	tween.tween_property(root, "scale", Vector3(1.18, 1.18, 1.18), 0.03)
	tween.parallel().tween_property(light, "light_energy", 0.0, 0.05)
	tween.tween_callback(func() -> void:
		live = maxi(0, live - 1)
		if is_instance_valid(root):
			root.queue_free()
	)


static func ink_hit(host: Node, point: Vector3, normal: Vector3, headshot: bool, local_player: Node) -> void:
	if host == null or not host.is_inside_tree():
		return
	if local_player != null and local_player.has_method("eye_position"):
		if point.distance_to(local_player.eye_position()) < 1.3:
			return
	if live >= MAX_LIVE:
		return
	var n := normal.normalized() if normal.length() > 0.1 else Vector3.UP
	# Keep the mark off the torso. A body-sized quad reads as a black square.
	var origin := point + n * 0.08
	_flash(host, origin, 0.2 if headshot else 0.16, Color(1.0, 0.93, 0.72, 0.95), 0.14)
	var flecks := 5 if headshot else 4
	for i in flecks:
		var spray := (n + Vector3(randf_range(-0.7, 0.7), randf_range(-0.15, 0.85), randf_range(-0.7, 0.7))).normalized()
		_fleck(host, origin, spray, 0.055 if headshot else 0.045, 0.22)
	_burst(host, origin, n, texture("res://assets/fx/ink_drop.png"), 6 if headshot else 4, Color(0.08, 0.08, 0.09, 0.9), 1.6, 0.28)


static func world_impact(host: Node, point: Vector3, normal: Vector3) -> void:
	if host == null or not host.is_inside_tree():
		return
	if live >= MAX_LIVE:
		return
	var n := normal.normalized() if normal.length() > 0.1 else Vector3.UP
	_billboard(host, point + n * 0.04, texture("res://assets/fx/impact.png"), 0.16, 0.28)
	_burst(host, point + n * 0.03, n, texture("res://assets/fx/impact.png"), 5, Color(0.62, 0.56, 0.46, 0.9), 1.4, 0.22)


static func elimination(host: Node, at: Vector3) -> void:
	if host == null or not host.is_inside_tree():
		return
	live += 1
	var origin := at + Vector3(0.0, 0.95, 0.0)
	_flash(host, origin, 0.22, Color(1.0, 0.9, 0.7, 0.8), 0.16)
	_burst(host, origin, Vector3.UP, texture("res://assets/fx/ink_drop.png"), 12, Color(0.07, 0.07, 0.08, 0.92), 2.6, 0.45)
	for i in 5:
		var spray := Vector3(randf_range(-1.0, 1.0), randf_range(0.2, 1.1), randf_range(-1.0, 1.0)).normalized()
		_fleck(host, origin, spray, 0.08, 0.38)
	var light := OmniLight3D.new()
	light.light_color = Color(0.95, 0.86, 0.62)
	light.light_energy = 1.6
	light.omni_range = 3.0
	light.shadow_enabled = false
	host.add_child(light)
	light.global_position = origin
	var tween := host.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.22)
	tween.tween_callback(func() -> void:
		live = maxi(0, live - 1)
		if is_instance_valid(light):
			light.queue_free()
	)


static func _sprite(parent: Node3D, tex: Texture2D, size: float, color: Color, roll: float) -> void:
	if tex == null:
		return
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = size / max(float(tex.get_width()), 1.0)
	sprite.modulate = color
	sprite.shaded = false
	sprite.no_depth_test = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	sprite.transparent = true
	sprite.rotation_degrees.z = roll
	parent.add_child(sprite)


static func _flash(host: Node, at: Vector3, size: float, color: Color, life: float) -> void:
	var tex := texture("res://assets/fx/hit_spark.png")
	if tex == null:
		return
	live += 1
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = size / max(float(tex.get_width()), 1.0)
	sprite.modulate = color
	sprite.shaded = false
	sprite.transparent = true
	sprite.no_depth_test = true
	host.add_child(sprite)
	sprite.global_position = at
	var tween := host.create_tween()
	tween.tween_property(sprite, "scale", Vector3(1.35, 1.35, 1.35), life * 0.35)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, life)
	tween.tween_callback(func() -> void:
		live = maxi(0, live - 1)
		if is_instance_valid(sprite):
			sprite.queue_free()
	)


static func _fleck(host: Node, at: Vector3, dir: Vector3, size: float, life: float) -> void:
	var tex := texture("res://assets/fx/ink_drop.png")
	if tex == null:
		return
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = size / max(float(tex.get_width()), 1.0)
	sprite.modulate = Color(0.12, 0.12, 0.13, 0.92)
	sprite.shaded = false
	sprite.transparent = true
	host.add_child(sprite)
	sprite.global_position = at
	var dest := at + dir * randf_range(0.12, 0.28)
	var tween := host.create_tween()
	tween.tween_property(sprite, "global_position", dest, life)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, life)
	tween.tween_callback(sprite.queue_free)


static func _billboard(host: Node, at: Vector3, tex: Texture2D, size: float, life: float) -> void:
	if tex == null:
		return
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = size / max(float(tex.get_width()), 1.0)
	sprite.shaded = false
	sprite.transparent = true
	sprite.modulate = Color(1, 1, 1, 0.9)
	host.add_child(sprite)
	sprite.global_position = at
	var tween := host.create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, life)
	tween.tween_callback(sprite.queue_free)


static func _burst(host: Node, at: Vector3, normal: Vector3, tex: Texture2D, count: int, color: Color, speed: float, life: float) -> void:
	if tex == null or live >= MAX_LIVE:
		return
	live += 1
	var particles := CPUParticles3D.new()
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 0.94
	particles.amount = count
	particles.lifetime = life
	particles.direction = normal
	particles.spread = 52.0
	particles.initial_velocity_min = speed * 0.45
	particles.initial_velocity_max = speed
	particles.gravity = Vector3(0.0, -8.0, 0.0)
	particles.scale_amount_min = 0.035
	particles.scale_amount_max = 0.07
	var quad := QuadMesh.new()
	quad.size = Vector2(0.08, 0.08)
	particles.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = tex
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	particles.material_override = mat
	host.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	var tween := host.create_tween()
	tween.tween_interval(life + 0.12)
	tween.tween_callback(func() -> void:
		live = maxi(0, live - 1)
		if is_instance_valid(particles):
			particles.queue_free()
	)
