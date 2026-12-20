extends Node
## Zero-asset procedural geometric combat VFX manager (shatter bursts, shockwave rings, hit sparks).
## Renders in world space via a dedicated overlay node attached to the active arena/scene.

var _canvas: Node2D = null
var _particles: Array[Dictionary] = []
var _rings: Array[Dictionary] = []


func _ready() -> void:
	GameEvents.player_interrupt_succeeded.connect(_on_interrupt_succeeded)
	GameEvents.player_last_second_interrupt.connect(_on_last_second_interrupt)


func attach_to_world(parent: Node) -> void:
	if _canvas != null and is_instance_valid(_canvas):
		_canvas.queue_free()
	_particles.clear()
	_rings.clear()
	_canvas = Node2D.new()
	_canvas.name = "CombatVfxLayer"
	_canvas.z_index = 40
	_canvas.draw.connect(_on_canvas_draw)
	parent.add_child(_canvas)


func _process(delta: float) -> void:
	if _canvas == null or not is_instance_valid(_canvas):
		return
	var active := false
	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) >= float(p["life"]):
			_particles.remove_at(i)
			continue
		var vel: Vector2 = p["vel"]
		vel *= maxf(0.0, 1.0 - float(p["drag"]) * delta)
		vel.y += float(p["gravity"]) * delta
		p["vel"] = vel
		p["pos"] = (p["pos"] as Vector2) + vel * delta
		active = true

	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		r["age"] = float(r["age"]) + delta
		if float(r["age"]) >= float(r["life"]):
			_rings.remove_at(i)
			continue
		active = true

	if active or not _particles.is_empty() or not _rings.is_empty():
		_canvas.queue_redraw()


func spawn_burst(world_pos: Vector2, color: Color, count: int = 14, speed_min: float = 120.0, speed_max: float = 360.0, size: float = 5.5, life: float = 0.42, gravity: float = 320.0) -> void:
	for i in range(count):
		var angle := (TAU / float(maxi(1, count))) * float(i) + randf_range(-0.22, 0.22)
		var spd := randf_range(speed_min, speed_max)
		_particles.append({
			"pos": world_pos,
			"vel": Vector2.from_angle(angle) * spd,
			"color": color,
			"size": randf_range(size * 0.65, size * 1.25),
			"age": 0.0,
			"life": randf_range(life * 0.75, life * 1.15),
			"drag": 2.4,
			"gravity": gravity,
		})
	if _canvas != null and is_instance_valid(_canvas):
		_canvas.queue_redraw()


func spawn_ring(world_pos: Vector2, color: Color, start_r: float = 14.0, end_r: float = 110.0, life: float = 0.30, width: float = 4.5) -> void:
	_rings.append({
		"pos": world_pos,
		"color": color,
		"start_r": start_r,
		"end_r": end_r,
		"age": 0.0,
		"life": maxf(0.05, life),
		"width": width,
	})
	if _canvas != null and is_instance_valid(_canvas):
		_canvas.queue_redraw()


func spawn_interrupt_shatter(world_pos: Vector2, is_last_second: bool = false) -> void:
	var col := Color(1.0, 0.95, 0.35) if is_last_second else Color(0.28, 0.92, 1.0)
	spawn_ring(world_pos, col, 18.0, 145.0 if is_last_second else 110.0, 0.32, 6.0 if is_last_second else 4.5)
	spawn_burst(world_pos, col, 22 if is_last_second else 16, 150.0, 440.0, 6.5, 0.46, 260.0)
	spawn_burst(world_pos, Color(1.0, 0.86, 0.28), 10, 90.0, 260.0, 4.5, 0.36, 180.0)


func spawn_stagger_break(world_pos: Vector2) -> void:
	spawn_ring(world_pos, Color(1.0, 0.88, 0.28), 20.0, 175.0, 0.40, 6.5)
	spawn_ring(world_pos, Color.WHITE, 12.0, 120.0, 0.28, 3.5)
	spawn_burst(world_pos, Color(1.0, 0.88, 0.32), 24, 160.0, 460.0, 6.5, 0.50, 300.0)


func spawn_hit_sparks(world_pos: Vector2, color: Color = Color(0.75, 0.94, 1.0)) -> void:
	spawn_burst(world_pos, color, 6, 90.0, 240.0, 3.5, 0.22, 160.0)


func _on_interrupt_succeeded(target: Node2D, _spell_name: String) -> void:
	if target != null and is_instance_valid(target):
		spawn_interrupt_shatter(target.global_position + Vector2(0.0, -30.0), false)


func _on_last_second_interrupt(target: Node2D, _spell_name: String) -> void:
	if target != null and is_instance_valid(target):
		spawn_interrupt_shatter(target.global_position + Vector2(0.0, -36.0), true)


func _on_canvas_draw() -> void:
	if _canvas == null:
		return
	for r: Dictionary in _rings:
		var t := clampf(float(r["age"]) / float(r["life"]), 0.0, 1.0)
		var rad := lerpf(float(r["start_r"]), float(r["end_r"]), 1.0 - pow(1.0 - t, 2.0))
		var base_col: Color = r["color"]
		var col := Color(base_col.r, base_col.g, base_col.b, (1.0 - t) * 0.92)
		_canvas.draw_arc(r["pos"] as Vector2, rad, 0.0, TAU, 36, col, maxf(1.0, float(r["width"]) * (1.0 - t * 0.6)))

	for p: Dictionary in _particles:
		var t := clampf(float(p["age"]) / float(p["life"]), 0.0, 1.0)
		var base_col: Color = p["color"]
		var alpha := clampf(1.0 - t, 0.0, 1.0)
		var sz := float(p["size"]) * (1.0 - t * 0.45)
		var pos: Vector2 = p["pos"]
		var col := Color(base_col.r, base_col.g, base_col.b, alpha)
		# Crisp diamond shard silhouette
		var poly := PackedVector2Array([
			pos + Vector2(0.0, -sz),
			pos + Vector2(sz, 0.0),
			pos + Vector2(0.0, sz),
			pos + Vector2(-sz, 0.0),
		])
		_canvas.draw_colored_polygon(poly, col)
