extends Node3D

const CombatFx := preload("res://scripts/fx/combat_fx.gd")
const MAX_HEALTH := 200.0

var display_name := "TARGET"
var team := 1
var alive := true
var health := MAX_HEALTH
var kills := 0
var deaths := 0
var ult_charge := 0.0
var is_local_player := false
var is_bot := false
var match_ref: Node
var head_body: StaticBody3D
var moving := false
var move_origin := Vector3.ZERO
var move_time := 0.0
var last_attacker: Node = null

func setup(p_name: String, host: Node, does_move: bool) -> void:
	display_name = p_name
	match_ref = host
	moving = does_move
	name = p_name.replace(" ", "_")


func _ready() -> void:
	move_origin = global_position
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("fighter", self)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.7
	shape.shape = capsule
	shape.position = Vector3(0, 0.85, 0)
	body.add_child(shape)
	add_child(body)
	set_meta("fighter", self)

	head_body = StaticBody3D.new()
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

	var figure := preload("res://scripts/art/figure_builder.gd").instance_model("res://assets/models/racket.glb")
	figure.name = "Figure"
	add_child(figure)
	var label := Label3D.new()
	label.name = "Tag"
	label.text = display_name
	label.position = Vector3(0, 2.35, 0)
	label.font_size = 28
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.08, 0.08, 0.08)
	add_child(label)


func _process(delta: float) -> void:
	if moving and alive:
		move_time += delta
		global_position.x = move_origin.x + sin(move_time * 1.3) * 3.2
	var tag := get_node_or_null("Tag")
	if tag:
		tag.text = "%s\n%d" % [display_name, int(health)]


func eye_position() -> Vector3:
	return global_position + Vector3(0, 1.62, 0)


func apply_damage(amount: float, attacker: Node, headshot: bool) -> void:
	if not alive:
		return
	health = max(0.0, health - amount)
	last_attacker = attacker
	if attacker != null and attacker.has_method("add_ult"):
		attacker.add_ult(amount * 0.18)
	AudioDirector.play_at("headshot" if headshot else "hit", global_position)
	if health <= 0.0:
		alive = false
		deaths += 1
		visible = false
		if attacker != null:
			attacker.kills += 1
		AudioDirector.play_at("elim", global_position)
		if attacker != null and attacker.get("is_local_player") == true:
			AudioDirector.play("elim", 1.0, -1.5)
		if match_ref != null:
			CombatFx.elimination(match_ref, global_position)
		match_ref.on_elimination(self, attacker, headshot)
		get_tree().create_timer(2.0).timeout.connect(_revive)


func _revive() -> void:
	if not is_inside_tree():
		return
	health = MAX_HEALTH
	alive = true
	visible = true


func add_ult(_amount: float) -> void:
	pass


func heal(amount: float) -> void:
	health = min(MAX_HEALTH, health + amount)
