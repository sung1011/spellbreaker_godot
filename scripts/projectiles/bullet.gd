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
var _trail: Array[Vector2] = []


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
	z_index = 18
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add_mat

	var shape_node := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape_node.shape = circle
	add_child(shape_node)

	for i in range(6):
		_trail.append(global_position)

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
	_trail.push_front(global_position)
	if _trail.size() > 7:
		_trail.pop_back()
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
		CombatVfx.spawn_impact_flare(global_position, color, velocity.normalized(), 0.95 if is_player_owned else 1.15)
		if pierce_count > 0:
			pierce_count -= 1
		else:
			queue_free()


func _on_body_entered(_body: Node2D) -> void:
	CombatVfx.spawn_impact_flare(global_position, color, velocity.normalized(), 0.72)
	queue_free()


func _draw() -> void:
	# Smooth tapered additive plasma ribbon trail
	if _trail.size() >= 2:
		for i in range(_trail.size() - 1):
			var frac := 1.0 - (float(i) / float(_trail.size() - 1))
			var p1 := _trail[i] - global_position
			var p2 := _trail[i + 1] - global_position
			draw_line(p1, p2, Color(color.r, color.g, color.b, 0.34 * frac), radius * 2.1 * frac, true)
			draw_line(p1, p2, Color(color.r, color.g, color.b, 0.85 * frac), radius * 1.1 * frac, true)
			draw_line(p1, p2, Color(1.0, 1.0, 1.0, 0.65 * frac), radius * 0.45 * frac, true)

	# Glowing plasma head with soft bloom halo & bright elongated core
	var dir := velocity.normalized() if velocity.length_squared() > 1.0 else Vector2.RIGHT
	draw_circle(Vector2.ZERO, radius * 2.1, Color(color.r, color.g, color.b, 0.24))
	draw_circle(Vector2.ZERO, radius * 1.25, Color(color.r, color.g, color.b, 0.68))
	draw_line(-dir * radius * 0.8, dir * radius * 0.9, core_color, radius * 0.85, true)
	draw_circle(dir * radius * 0.25, radius * 0.52, core_color)
