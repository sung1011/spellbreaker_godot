class_name TelegraphZone
extends Node2D

signal triggered()

enum ShapeType { BOX, CIRCLE }
enum Phase { WINDUP, ACTIVE, FADE }

var shape_type: ShapeType = ShapeType.BOX
var box_size: Vector2 = Vector2(140.0, 64.0)
var circle_radius: float = 90.0
var windup_duration: float = 0.75
var active_duration: float = 0.16
var fade_duration: float = 0.18
var warning_color: Color = Color(1.0, 0.22, 0.35)
var active_color: Color = Color(1.0, 0.85, 0.9)
var attack: CombatAttack = null
var target_player: bool = true
var follow_node: Node2D = null
var follow_offset: Vector2 = Vector2.ZERO
var active_sfx: StringName = &"hit"

const TELEGRAPH_SHADER := preload("res://shaders/telegraph_scan.gdshader")

var _phase: Phase = Phase.WINDUP
var _timer: float = 0.0
var _hitbox: HitboxComponent = null
var _shader_mat: ShaderMaterial = null


func setup_box(
	p_pos: Vector2,
	p_size: Vector2,
	p_windup: float,
	p_active: float,
	p_attack: CombatAttack,
	p_rotation: float = 0.0,
	p_target_player: bool = true,
	p_color: Color = Color(1.0, 0.22, 0.35),
	p_sfx: StringName = &"hit"
) -> void:
	shape_type = ShapeType.BOX
	global_position = p_pos
	rotation = p_rotation
	box_size = p_size
	windup_duration = p_windup
	active_duration = p_active
	attack = p_attack
	target_player = p_target_player
	warning_color = p_color
	active_sfx = p_sfx


func setup_circle(
	p_pos: Vector2,
	p_radius: float,
	p_windup: float,
	p_active: float,
	p_attack: CombatAttack,
	p_target_player: bool = true,
	p_color: Color = Color(1.0, 0.22, 0.35),
	p_sfx: StringName = &"hit"
) -> void:
	shape_type = ShapeType.CIRCLE
	global_position = p_pos
	circle_radius = p_radius
	windup_duration = p_windup
	active_duration = p_active
	attack = p_attack
	target_player = p_target_player
	warning_color = p_color
	active_sfx = p_sfx


func _ready() -> void:
	if TELEGRAPH_SHADER != null:
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = TELEGRAPH_SHADER
		material = _shader_mat

	_hitbox = HitboxComponent.new()
	_hitbox.monitoring = false
	_hitbox.monitorable = false
	if target_player:
		_hitbox.collision_layer = 64
		_hitbox.collision_mask = 8
	else:
		_hitbox.collision_layer = 32
		_hitbox.collision_mask = 16

	var col := CollisionShape2D.new()
	if shape_type == ShapeType.BOX:
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = box_size
		col.shape = rect_shape
	else:
		var circle_shape := CircleShape2D.new()
		circle_shape.radius = circle_radius
		col.shape = circle_shape
	_hitbox.add_child(col)
	add_child(_hitbox)


func cancel() -> void:
	if _hitbox != null:
		_hitbox.disarm()
	queue_free()


func _physics_process(delta: float) -> void:
	if follow_node != null and is_instance_valid(follow_node) and _phase == Phase.WINDUP:
		global_position = follow_node.global_position + follow_offset

	_timer += delta
	match _phase:
		Phase.WINDUP:
			if _timer >= windup_duration:
				_phase = Phase.ACTIVE
				_timer = 0.0
				_hitbox.arm(attack)
				if active_sfx != &"":
					SfxSynth.play(active_sfx, 0.06)
				triggered.emit()
		Phase.ACTIVE:
			if _timer >= active_duration:
				_phase = Phase.FADE
				_timer = 0.0
				_hitbox.disarm()
		Phase.FADE:
			if _timer >= fade_duration:
				queue_free()
				return
	if _shader_mat != null:
		var prog := clampf(_timer / maxf(0.01, windup_duration), 0.0, 1.0) if _phase == Phase.WINDUP else 1.0
		_shader_mat.set_shader_parameter("progress", prog)
		_shader_mat.set_shader_parameter("active_state", 1.0 if _phase == Phase.ACTIVE else 0.0)
	queue_redraw()


func _draw() -> void:
	match _phase:
		Phase.WINDUP:
			var t := clampf(_timer / maxf(0.01, windup_duration), 0.0, 1.0)
			var border := Color(warning_color.r, warning_color.g, warning_color.b, 0.85)
			var base_fill := Color(warning_color.r, warning_color.g, warning_color.b, 0.14)
			var prog_fill := Color(warning_color.r, warning_color.g, warning_color.b, 0.36)
			if shape_type == ShapeType.BOX:
				var full_rect := Rect2(-box_size * 0.5, box_size)
				draw_rect(full_rect, base_fill)
				var inner_size := box_size * t
				draw_rect(Rect2(-inner_size * 0.5, inner_size), prog_fill)
				draw_rect(full_rect, border, false, 2.0)
			else:
				draw_circle(Vector2.ZERO, circle_radius, base_fill)
				draw_circle(Vector2.ZERO, circle_radius * t, prog_fill)
				draw_arc(Vector2.ZERO, circle_radius, 0.0, TAU, 48, border, 2.5)
		Phase.ACTIVE:
			var fill := Color(warning_color.r, warning_color.g, warning_color.b, 0.78)
			if shape_type == ShapeType.BOX:
				var rect := Rect2(-box_size * 0.5, box_size)
				draw_rect(rect, fill)
				draw_rect(rect.grow(-4.0), Color(active_color.r, active_color.g, active_color.b, 0.85))
			else:
				draw_circle(Vector2.ZERO, circle_radius, fill)
				draw_circle(Vector2.ZERO, circle_radius * 0.72, Color(active_color.r, active_color.g, active_color.b, 0.85))
		Phase.FADE:
			var alpha := clampf(1.0 - (_timer / maxf(0.01, fade_duration)), 0.0, 1.0) * 0.55
			var col := Color(warning_color.r, warning_color.g, warning_color.b, alpha)
			if shape_type == ShapeType.BOX:
				draw_rect(Rect2(-box_size * 0.5, box_size), col)
			else:
				draw_circle(Vector2.ZERO, circle_radius, col)
