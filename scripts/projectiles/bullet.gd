class_name ProjectileBullet
extends Area2D

var velocity: Vector2 = Vector2.RIGHT * 720.0
var speed: float = 720.0
var lifetime: float = 2.2
var radius: float = 6.0
var color: Color = Color(0.35, 0.95, 1.0)
var core_color: Color = Color.WHITE
var attack: CombatAttack = null
var is_player_owned: bool = true
var homing_target: Node2D = null
var homing_turn_rate: float = 0.0
var pierce_count: int = 0

var _elapsed: float = 0.0
var _hit_ids: Dictionary = {}


func configure(
	p_pos: Vector2,
	p_dir: Vector2,
	p_speed: float,
	p_attack: CombatAttack,
	p_player_owned: bool,
	p_color: Color = Color(0.35, 0.95, 1.0),
	p_radius: float = 6.0,
	p_lifetime: float = 2.4,
	p_homing_target: Node2D = null,
	p_homing_turn_rate: float = 0.0
) -> void:
	global_position = p_pos
	speed = p_speed
	velocity = p_dir.normalized() * p_speed
	attack = p_attack
	is_player_owned = p_player_owned
	color = p_color
	radius = p_radius
	lifetime = p_lifetime
	homing_target = p_homing_target
	homing_turn_rate = p_homing_turn_rate

	# Layer 6 = PlayerHitbox (32), Layer 7 = EnemyHitbox (64)
	# Mask: World (1) + EnemyHurtbox (16) or PlayerHurtbox (8)
	if is_player_owned:
		collision_layer = 32
		collision_mask = 1 | 16
	else:
		collision_layer = 64
		collision_mask = 1 | 8


func _ready() -> void:
	var shape_node := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape_node.shape = circle
	add_child(shape_node)

	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= lifetime:
		queue_free()
		return

	if homing_target != null and is_instance_valid(homing_target) and homing_turn_rate > 0.0:
		var desired := (homing_target.global_position - global_position).normalized()
		var current_dir := velocity.normalized()
		var angle_diff := current_dir.angle_to(desired)
		var max_step := homing_turn_rate * delta
		var new_dir := current_dir.rotated(clampf(angle_diff, -max_step, max_step))
		velocity = new_dir * speed

	global_position += velocity * delta
	rotation = velocity.angle()
	queue_redraw()


func _on_area_entered(area: Area2D) -> void:
	if not (area is HurtboxComponent):
		return
	var hurtbox := area as HurtboxComponent
	var id := hurtbox.get_instance_id()
	if _hit_ids.has(id):
		return
	_hit_ids[id] = true
	if hurtbox.receive_hit(attack):
		if pierce_count > 0:
			pierce_count -= 1
		else:
			queue_free()


func _on_body_entered(_body: Node2D) -> void:
	queue_free()


func _draw() -> void:
	# Sleek glowing energy bolt with short motion tail
	draw_line(Vector2(-radius * 2.4, 0.0), Vector2(0.0, 0.0), Color(color.r, color.g, color.b, 0.45), radius * 1.1)
	draw_circle(Vector2.ZERO, radius * 1.25, Color(color.r, color.g, color.b, 0.35))
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2(radius * 0.2, 0.0), radius * 0.48, core_color)
