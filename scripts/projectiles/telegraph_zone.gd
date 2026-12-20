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
var active_color: Color = Color(1.0, 0.92, 0.94)
var attack: CombatAttack = null
var target_player: bool = true
var follow_node: Node2D = null
var follow_offset: Vector2 = Vector2.ZERO
var active_sfx: StringName = &"hit"

const TELEGRAPH_SHADER := preload("res://shaders/telegraph_scan.gdshader")

var _phase: Phase = Phase.WINDUP
var _timer: float = 0.0
var _ember_timer: float = 0.0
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
	z_index = 14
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
			_ember_timer -= delta
			if _ember_timer <= 0.0:
				_ember_timer = 0.09
				var pt := global_position
				if shape_type == ShapeType.BOX:
					var local_off := Vector2(randf_range(-box_size.x * 0.42, box_size.x * 0.42), randf_range(-box_size.y * 0.35, box_size.y * 0.35))
					pt += local_off.rotated(rotation)
				else:
					pt += Vector2.from_angle(randf_range(0.0, TAU)) * randf_range(0.0, circle_radius * 0.8)
				CombatVfx.spawn_streaks(pt, Vector2.UP, 0.35, warning_color, 1, 55.0, 125.0, 2.8, 0.24)
			if _timer >= windup_duration:
				_phase = Phase.ACTIVE
				_timer = 0.0
				_hitbox.arm(attack)
				if active_sfx != &"":
					SfxSynth.play(active_sfx, 0.06)
				_spawn_detonation_vfx()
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


func _spawn_detonation_vfx() -> void:
	if shape_type == ShapeType.CIRCLE:
		CombatVfx.spawn_ring(global_position, warning_color, circle_radius * 0.25, circle_radius * 1.18, 0.28, 6.0)
		CombatVfx.spawn_burst(global_position, warning_color, 14, 140.0, 380.0, 5.2, 0.32, 160.0)
		CombatVfx.spawn_impact_flare(global_position, warning_color, Vector2.UP, 1.35)
	else:
		var dir := Vector2.RIGHT.rotated(rotation)
		CombatVfx.spawn_streaks(global_position, dir, 0.35, warning_color, 10, 220.0, 520.0, 4.8, 0.24)
		CombatVfx.spawn_streaks(global_position, -dir, 0.35, warning_color, 10, 220.0, 520.0, 4.8, 0.24)


func _draw() -> void:
	match _phase:
		Phase.WINDUP:
			var t := clampf(_timer / maxf(0.01, windup_duration), 0.0, 1.0)
			var border := Color(warning_color.r, warning_color.g, warning_color.b, 0.90)
			var base_fill := Color(warning_color.r, warning_color.g, warning_color.b, 0.14)
			var prog_fill := Color(warning_color.r, warning_color.g, warning_color.b, 0.38)
			if shape_type == ShapeType.BOX:
				var full_rect := Rect2(-box_size * 0.5, box_size)
				draw_rect(full_rect, base_fill)
				var inner_size := box_size * t
				draw_rect(Rect2(-inner_size * 0.5, inner_size), prog_fill)
				draw_rect(full_rect, border, false, 2.0)
				# Glowing centerline + gothic corner brackets
				draw_line(Vector2(-box_size.x * 0.48, 0.0), Vector2(box_size.x * 0.48, 0.0), Color(warning_color.r, warning_color.g, warning_color.b, 0.35 + 0.45 * t), 2.0 + 3.0 * t)
				var b_len := minf(16.0, minf(box_size.x, box_size.y) * 0.3)
				var hi := warning_color.lightened(0.35)
				for sx in [-1.0, 1.0]:
					for sy in [-1.0, 1.0]:
						var c := Vector2(sx * box_size.x * 0.5, sy * box_size.y * 0.5)
						draw_line(c, c - Vector2(sx * b_len, 0.0), hi, 2.6)
						draw_line(c, c - Vector2(0.0, sy * b_len), hi, 2.6)
			else:
				draw_circle(Vector2.ZERO, circle_radius, base_fill)
				draw_circle(Vector2.ZERO, circle_radius * t, prog_fill)
				draw_arc(Vector2.ZERO, circle_radius, 0.0, TAU, 52, border, 2.6)
				# Rotating arcane danger glyph inside circle
				var ang := _timer * 3.2
				draw_arc(Vector2.ZERO, circle_radius * 0.84, ang, ang + PI * 1.4, 32, Color(warning_color.r, warning_color.g, warning_color.b, 0.55), 1.8)
				draw_arc(Vector2.ZERO, circle_radius * t, 0.0, TAU, 44, warning_color.lightened(0.35), 2.2)
		Phase.ACTIVE:
			var fill := Color(warning_color.r, warning_color.g, warning_color.b, 0.84)
			if shape_type == ShapeType.BOX:
				var rect := Rect2(-box_size * 0.5, box_size)
				draw_rect(rect.grow(5.0), Color(warning_color.r, warning_color.g, warning_color.b, 0.28))
				draw_rect(rect, fill)
				var core_h := maxf(4.0, minf(box_size.x, box_size.y) * 0.42)
				if box_size.x >= box_size.y:
					draw_rect(Rect2(-box_size.x * 0.5, -core_h * 0.5, box_size.x, core_h), Color(active_color.r, active_color.g, active_color.b, 0.94))
				else:
					draw_rect(Rect2(-core_h * 0.5, -box_size.y * 0.5, core_h, box_size.y), Color(active_color.r, active_color.g, active_color.b, 0.94))
			else:
				draw_circle(Vector2.ZERO, circle_radius * 1.12, Color(warning_color.r, warning_color.g, warning_color.b, 0.30))
				draw_circle(Vector2.ZERO, circle_radius, fill)
				draw_circle(Vector2.ZERO, circle_radius * 0.68, Color(active_color.r, active_color.g, active_color.b, 0.92))
		Phase.FADE:
			var alpha := clampf(1.0 - (_timer / maxf(0.01, fade_duration)), 0.0, 1.0) * 0.55
			var col := Color(warning_color.r, warning_color.g, warning_color.b, alpha)
			if shape_type == ShapeType.BOX:
				draw_rect(Rect2(-box_size * 0.5, box_size), col)
			else:
				draw_circle(Vector2.ZERO, circle_radius, col)
