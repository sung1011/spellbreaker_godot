extends Node
## Dual-Layer High-Craft Procedural + Blender 3D Flipbook Combat VFX Engine (Project Spellbreaker v2.1)
## - Layer A (_base_canvas, normal blend, z=38): Dust puffs, debris shards, ground scorch & fissures.
## - Layer B (_glow_canvas, BLEND_MODE_ADD, z=42): Blender 3D volumetric/metallic Flipbooks (Arcane Burst,
##   Crescent Slash Blade, Gravitational Singularity Vortex), velocity streaks, lightning arcs & energy pillars.
## - Dynamic transient PointLight2D (_burst_light): Illuminates Normal-Mapped sprites on Interrupt Clashes & Bursts!

const TEX_VFX_BURST := preload("res://assets/vfx/vfx_arcane_burst_strip.png")
const TEX_VFX_SLASH := preload("res://assets/vfx/vfx_slash_arc_strip.png")
const TEX_VFX_SINGULARITY := preload("res://assets/vfx/vfx_singularity_vortex_strip.png")

var _base_canvas: Node2D = null
var _glow_canvas: Node2D = null
var _canvas: Node2D = null # Backwards-compatible alias for _glow_canvas
var _burst_light: PointLight2D = null
var _burst_light_timer: float = 0.0
var _burst_light_duration: float = 0.25
var _burst_light_peak: float = 1.6

var _particles: Array[Dictionary] = []
var _dust: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _slashes: Array[Dictionary] = []
var _bolts: Array[Dictionary] = []
var _flares: Array[Dictionary] = []
var _pillars: Array[Dictionary] = []
var _flipbooks: Array[Dictionary] = []


func _ready() -> void:
	GameEvents.player_interrupt_succeeded.connect(_on_interrupt_succeeded)
	GameEvents.player_last_second_interrupt.connect(_on_last_second_interrupt)


func attach_to_world(parent: Node) -> void:
	if _base_canvas != null and is_instance_valid(_base_canvas):
		_base_canvas.queue_free()
	if _glow_canvas != null and is_instance_valid(_glow_canvas):
		_glow_canvas.queue_free()
	if _burst_light != null and is_instance_valid(_burst_light):
		_burst_light.queue_free()
	_particles.clear()
	_dust.clear()
	_rings.clear()
	_slashes.clear()
	_bolts.clear()
	_flares.clear()
	_pillars.clear()
	_flipbooks.clear()
	_burst_light_timer = 0.0

	_base_canvas = Node2D.new()
	_base_canvas.name = "CombatVfxBaseLayer"
	_base_canvas.z_index = 38
	_base_canvas.draw.connect(_on_base_draw)
	parent.add_child(_base_canvas)

	_glow_canvas = Node2D.new()
	_glow_canvas.name = "CombatVfxGlowLayer"
	_glow_canvas.z_index = 42
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_canvas.material = add_mat
	_glow_canvas.draw.connect(_on_glow_draw)
	parent.add_child(_glow_canvas)
	_canvas = _glow_canvas

	_burst_light = PointLight2D.new()
	_burst_light.name = "CombatVfxBurstLight"
	_burst_light.texture = NormalMapUtil.get_radial_light_texture()
	_burst_light.texture_scale = 5.5
	_burst_light.energy = 0.0
	_burst_light.height = 72.0
	parent.add_child(_burst_light)


func clear_all() -> void:
	_particles.clear()
	_dust.clear()
	_rings.clear()
	_slashes.clear()
	_bolts.clear()
	_flares.clear()
	_pillars.clear()
	_flipbooks.clear()
	_burst_light_timer = 0.0
	if _burst_light != null and is_instance_valid(_burst_light):
		_burst_light.energy = 0.0
	_request_redraw()


func _process(delta: float) -> void:
	if _glow_canvas == null or not is_instance_valid(_glow_canvas):
		return
	var active := false

	if _burst_light != null and is_instance_valid(_burst_light) and _burst_light_timer > 0.0:
		_burst_light_timer = maxf(0.0, _burst_light_timer - delta)
		var f := _burst_light_timer / maxf(0.05, _burst_light_duration)
		_burst_light.energy = _burst_light_peak * f * f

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

	for i in range(_dust.size() - 1, -1, -1):
		var d: Dictionary = _dust[i]
		d["age"] = float(d["age"]) + delta
		if float(d["age"]) >= float(d["life"]):
			_dust.remove_at(i)
			continue
		var vel: Vector2 = d["vel"]
		vel *= maxf(0.0, 1.0 - 3.6 * delta)
		vel.y -= 18.0 * delta
		d["vel"] = vel
		d["pos"] = (d["pos"] as Vector2) + vel * delta
		active = true

	for arr in [_rings, _slashes, _bolts, _flares, _pillars, _flipbooks]:
		for i in range(arr.size() - 1, -1, -1):
			var item: Dictionary = arr[i]
			item["age"] = float(item["age"]) + delta
			if float(item["age"]) >= float(item["life"]):
				arr.remove_at(i)
				continue
			active = true

	if active or _has_any():
		if _base_canvas != null and is_instance_valid(_base_canvas):
			_base_canvas.queue_redraw()
		_glow_canvas.queue_redraw()


func _has_any() -> bool:
	return not (_particles.is_empty() and _dust.is_empty() and _rings.is_empty() and _slashes.is_empty() and _bolts.is_empty() and _flares.is_empty() and _pillars.is_empty() and _flipbooks.is_empty())


func _request_redraw() -> void:
	if _base_canvas != null and is_instance_valid(_base_canvas):
		_base_canvas.queue_redraw()
	if _glow_canvas != null and is_instance_valid(_glow_canvas):
		_glow_canvas.queue_redraw()


func pulse_light(world_pos: Vector2, color: Color, peak_energy: float = 1.65, duration: float = 0.28, scale: float = 5.6) -> void:
	if _burst_light == null or not is_instance_valid(_burst_light):
		return
	_burst_light.global_position = world_pos
	_burst_light.color = color
	_burst_light.texture_scale = scale
	_burst_light_peak = peak_energy
	_burst_light_duration = maxf(0.06, duration)
	_burst_light_timer = _burst_light_duration
	_burst_light.energy = peak_energy


func spawn_flipbook(kind: StringName, world_pos: Vector2, size: Vector2, color: Color = Color.WHITE, life: float = 0.38, rot: float = 0.0, flip_x: bool = false) -> void:
	var tex: Texture2D = TEX_VFX_BURST
	var frames := 12
	if kind == &"slash":
		tex = TEX_VFX_SLASH
		frames = 8
	elif kind == &"singularity":
		tex = TEX_VFX_SINGULARITY
		frames = 12
	_flipbooks.append({
		"tex": tex,
		"frames": frames,
		"pos": world_pos,
		"size": size,
		"color": color,
		"age": 0.0,
		"life": maxf(0.08, life),
		"rot": rot,
		"flip_x": flip_x,
	})
	_request_redraw()


func spawn_burst(world_pos: Vector2, color: Color, count: int = 14, speed_min: float = 120.0, speed_max: float = 360.0, size: float = 5.5, life: float = 0.42, gravity: float = 320.0) -> void:
	for i in range(count):
		var angle := (TAU / float(maxi(1, count))) * float(i) + randf_range(-0.24, 0.24)
		var spd := randf_range(speed_min, speed_max)
		_particles.append({
			"pos": world_pos,
			"vel": Vector2.from_angle(angle) * spd,
			"color": color,
			"size": randf_range(size * 0.65, size * 1.3),
			"age": 0.0,
			"life": randf_range(life * 0.72, life * 1.15),
			"drag": 2.6,
			"gravity": gravity,
			"streak": true,
		})
	_request_redraw()


func spawn_streaks(world_pos: Vector2, dir: Vector2, spread_rad: float, color: Color, count: int = 10, speed_min: float = 180.0, speed_max: float = 480.0, size: float = 4.5, life: float = 0.28) -> void:
	var base_ang := dir.angle() if dir.length_squared() > 0.001 else 0.0
	for i in range(count):
		var ang := base_ang + randf_range(-spread_rad, spread_rad)
		var spd := randf_range(speed_min, speed_max)
		_particles.append({
			"pos": world_pos + Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0)),
			"vel": Vector2.from_angle(ang) * spd,
			"color": color,
			"size": randf_range(size * 0.65, size * 1.25),
			"age": 0.0,
			"life": randf_range(life * 0.7, life * 1.18),
			"drag": 4.2,
			"gravity": 220.0,
			"streak": true,
		})
	_request_redraw()


func spawn_dust_puff(world_pos: Vector2, color: Color = Color(0.58, 0.68, 0.86, 0.45), count: int = 6, spread_x: float = 95.0) -> void:
	for i in range(count):
		_dust.append({
			"pos": world_pos + Vector2(randf_range(-8.0, 8.0), randf_range(-3.0, 3.0)),
			"vel": Vector2(randf_range(-spread_x, spread_x), randf_range(-48.0, -10.0)),
			"color": color,
			"size": randf_range(5.0, 11.0),
			"age": 0.0,
			"life": randf_range(0.24, 0.44),
		})
	_request_redraw()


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
	_request_redraw()


func spawn_impact_flare(world_pos: Vector2, color: Color, dir: Vector2 = Vector2.RIGHT, scale_mult: float = 1.0) -> void:
	_flares.append({
		"pos": world_pos,
		"color": color,
		"radius": 22.0 * scale_mult,
		"rot": dir.angle() + randf_range(-0.35, 0.35),
		"age": 0.0,
		"life": 0.14 * clampf(scale_mult, 0.8, 1.6),
		"star": scale_mult >= 1.15,
	})
	spawn_streaks(world_pos, -dir, 0.85, color, int(roundf(5.0 * scale_mult)), 140.0, 360.0 * scale_mult, 3.2 * scale_mult, 0.22)
	_request_redraw()


func spawn_slash_arc(world_pos: Vector2, facing_dir: int, color_outer: Color = Color(1.0, 0.86, 0.28), color_inner: Color = Color(0.28, 0.96, 1.0), radius: float = 58.0, life: float = 0.19) -> void:
	_slashes.append({
		"pos": world_pos,
		"facing": 1 if facing_dir >= 0 else -1,
		"outer": color_outer,
		"inner": color_inner,
		"radius": radius,
		"age": 0.0,
		"life": maxf(0.06, life),
	})
	var s_sz := Vector2(radius * 2.55, radius * 2.05)
	spawn_flipbook(&"slash", world_pos + Vector2(float(facing_dir) * 18.0, -4.0), s_sz, color_outer.lerp(color_inner, 0.25), maxf(0.18, life * 1.15), 0.0, facing_dir < 0)
	pulse_light(world_pos + Vector2(float(facing_dir) * 24.0, 0.0), color_outer, 1.15, 0.18, 3.8)
	spawn_streaks(world_pos + Vector2(float(facing_dir) * 26.0, 0.0), Vector2(float(facing_dir), -0.15), 0.7, color_outer, 10, 180.0, 460.0, 4.2, 0.24)
	_request_redraw()


func spawn_lightning(from_pos: Vector2, to_pos: Vector2, color: Color = Color(0.38, 0.95, 1.0), life: float = 0.24, branches: int = 1) -> void:
	var pts := _build_jagged_pts(from_pos, to_pos, 7, 22.0)
	_bolts.append({"pts": pts, "color": color, "age": 0.0, "life": life, "width": 5.5})
	if branches > 0 and pts.size() >= 4:
		var mid_p: Vector2 = pts[pts.size() / 2]
		var branch_end := mid_p + (to_pos - from_pos).rotated(randf_range(-0.55, 0.55)) * 0.42
		_bolts.append({"pts": _build_jagged_pts(mid_p, branch_end, 4, 14.0), "color": color, "age": 0.0, "life": life * 0.85, "width": 3.0})
	spawn_impact_flare(to_pos, color, (to_pos - from_pos).normalized(), 1.25)
	_request_redraw()


func spawn_shockwave(world_pos: Vector2, radius: float, color: Color = Color(0.76, 0.46, 1.0)) -> void:
	spawn_flipbook(&"burst", world_pos, Vector2(radius * 1.75, radius * 1.75), color, 0.42)
	pulse_light(world_pos, color, 1.65, 0.34, 6.2)
	spawn_ring(world_pos, color, 20.0, radius, 0.36, 8.5)
	spawn_ring(world_pos, Color(1.0, 0.96, 1.0), 12.0, radius * 0.86, 0.28, 3.8)
	spawn_ring(world_pos, Color(0.32, 0.92, 1.0), 28.0, radius * 1.08, 0.42, 2.5)
	_flares.append({"pos": world_pos, "color": color, "radius": 58.0, "rot": 0.0, "age": 0.0, "life": 0.22, "star": true})
	_pillars.append({"pos": Vector2(world_pos.x, 638.0), "color": color, "width": radius * 0.42, "height": 240.0, "age": 0.0, "life": 0.32})
	spawn_burst(world_pos, color, 20, 170.0, 520.0, 6.2, 0.42, 220.0)
	spawn_dust_puff(Vector2(world_pos.x, 634.0), Color(0.70, 0.62, 0.95, 0.48), 10, 190.0)
	_request_redraw()


func spawn_interrupt_shatter(world_pos: Vector2, is_last_second: bool = false) -> void:
	var col := Color(1.0, 0.94, 0.32) if is_last_second else Color(0.28, 0.94, 1.0)
	var bsz := 290.0 if is_last_second else 220.0
	spawn_flipbook(&"burst", world_pos, Vector2(bsz, bsz), col, 0.44 if is_last_second else 0.36)
	pulse_light(world_pos, col, 2.1 if is_last_second else 1.55, 0.36, 6.8 if is_last_second else 5.2)
	spawn_ring(world_pos, col, 16.0, 175.0 if is_last_second else 130.0, 0.36, 8.0 if is_last_second else 5.5)
	spawn_ring(world_pos, Color.WHITE, 10.0, 118.0 if is_last_second else 88.0, 0.24, 3.5)
	_flares.append({
		"pos": world_pos,
		"color": col,
		"radius": 74.0 if is_last_second else 48.0,
		"rot": PI * 0.25,
		"age": 0.0,
		"life": 0.26 if is_last_second else 0.18,
		"star": true,
	})
	spawn_burst(world_pos, col, 28 if is_last_second else 18, 180.0, 540.0, 7.0, 0.48, 220.0)
	spawn_burst(world_pos, Color(1.0, 0.88, 0.34), 14, 110.0, 320.0, 5.2, 0.38, 160.0)
	if is_last_second:
		_pillars.append({"pos": Vector2(world_pos.x, 638.0), "color": Color(1.0, 0.90, 0.34), "width": 72.0, "height": 520.0, "age": 0.0, "life": 0.36})
	_request_redraw()


func spawn_stagger_break(world_pos: Vector2) -> void:
	spawn_flipbook(&"burst", world_pos, Vector2(310.0, 310.0), Color(1.0, 0.88, 0.30), 0.48)
	pulse_light(world_pos, Color(1.0, 0.88, 0.30), 2.1, 0.42, 7.2)
	spawn_ring(world_pos, Color(1.0, 0.88, 0.28), 22.0, 210.0, 0.44, 8.5)
	spawn_ring(world_pos, Color.WHITE, 14.0, 145.0, 0.30, 4.0)
	_flares.append({"pos": world_pos, "color": Color(1.0, 0.90, 0.34), "radius": 82.0, "rot": 0.0, "age": 0.0, "life": 0.28, "star": true})
	_pillars.append({"pos": Vector2(world_pos.x, 638.0), "color": Color(1.0, 0.84, 0.28), "width": 88.0, "height": 480.0, "age": 0.0, "life": 0.40})
	spawn_burst(world_pos, Color(1.0, 0.88, 0.32), 30, 180.0, 540.0, 7.2, 0.54, 280.0)
	_request_redraw()


func spawn_boss_phase_burst(world_pos: Vector2, color: Color) -> void:
	spawn_flipbook(&"burst", world_pos, Vector2(360.0, 360.0), color, 0.52)
	spawn_flipbook(&"singularity", world_pos, Vector2(280.0, 280.0), color, 0.62)
	pulse_light(world_pos, color, 2.2, 0.48, 8.0)
	spawn_ring(world_pos, color, 24.0, 260.0, 0.52, 9.0)
	spawn_ring(world_pos, Color.WHITE, 18.0, 180.0, 0.34, 4.0)
	_pillars.append({"pos": Vector2(world_pos.x, 638.0), "color": color, "width": 116.0, "height": 640.0, "age": 0.0, "life": 0.48})
	spawn_burst(world_pos, color, 32, 160.0, 560.0, 7.5, 0.58, 180.0)
	_request_redraw()


func spawn_boss_death_nova(world_pos: Vector2, color: Color = Color(0.38, 1.0, 0.78)) -> void:
	spawn_stagger_break(world_pos)
	spawn_flipbook(&"singularity", world_pos, Vector2(420.0, 420.0), color, 0.72)
	pulse_light(world_pos, color, 2.5, 0.65, 9.0)
	spawn_ring(world_pos, color, 30.0, 340.0, 0.65, 10.0)
	_pillars.append({"pos": Vector2(world_pos.x, 638.0), "color": color, "width": 148.0, "height": 700.0, "age": 0.0, "life": 0.62})
	spawn_burst(world_pos, color, 40, 200.0, 620.0, 8.0, 0.68, 160.0)
	_request_redraw()


func spawn_hit_sparks(world_pos: Vector2, color: Color = Color(0.75, 0.94, 1.0)) -> void:
	spawn_burst(world_pos, color, 7, 110.0, 290.0, 3.8, 0.24, 160.0)


func _build_jagged_pts(a: Vector2, b: Vector2, segs: int, jitter: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var dir := (b - a).normalized()
	var perp := Vector2(-dir.y, dir.x)
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var base := a.lerp(b, t)
		if i > 0 and i < segs:
			base += perp * randf_range(-jitter, jitter)
		pts.append(base)
	return pts


func _on_interrupt_succeeded(target: Node2D, _spell_name: String) -> void:
	if target != null and is_instance_valid(target):
		spawn_interrupt_shatter(target.global_position + Vector2(0.0, -30.0), false)


func _on_last_second_interrupt(target: Node2D, _spell_name: String) -> void:
	if target != null and is_instance_valid(target):
		spawn_interrupt_shatter(target.global_position + Vector2(0.0, -36.0), true)


func _on_base_draw() -> void:
	if _base_canvas == null:
		return
	for d: Dictionary in _dust:
		var t := clampf(float(d["age"]) / float(d["life"]), 0.0, 1.0)
		var base_col: Color = d["color"]
		var a := base_col.a * (1.0 - t) * (1.0 - t * 0.4)
		var r := float(d["size"]) * (0.7 + t * 0.85)
		_base_canvas.draw_circle(d["pos"] as Vector2, r, Color(base_col.r, base_col.g, base_col.b, a))


func _on_glow_draw() -> void:
	if _glow_canvas == null:
		return

	# 0. Blender 3D Volumetric & Metallic Flipbook Sprite Strips (Additive Glow)
	for fb: Dictionary in _flipbooks:
		var tex: Texture2D = fb["tex"]
		if tex == null:
			continue
		var t := clampf(float(fb["age"]) / float(fb["life"]), 0.0, 1.0)
		var n_frames: int = int(fb["frames"])
		var fi := clampi(int(floorf(t * float(n_frames))), 0, n_frames - 1)
		var fw := float(tex.get_width()) / float(n_frames)
		var fh := float(tex.get_height())
		var src := Rect2(float(fi) * fw, 0.0, fw, fh)
		var sz: Vector2 = fb["size"]
		var pos: Vector2 = fb["pos"]
		var rot := float(fb["rot"])
		var flip_x := bool(fb["flip_x"])
		var c: Color = fb["color"]
		var fade := clampf(1.0 - maxf(0.0, (t - 0.68) / 0.32), 0.0, 1.0)
		_glow_canvas.draw_set_transform(pos, rot, Vector2(-1.0 if flip_x else 1.0, 1.0))
		_glow_canvas.draw_texture_rect_region(tex, Rect2(-sz * 0.5, sz), src, Color(c.r, c.g, c.b, c.a * fade))
		_glow_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 1. Rising Energy Pillars (Boss phase shifts, Last-Second Interrupts, Shockwaves)
	for pil: Dictionary in _pillars:
		var t := clampf(float(pil["age"]) / float(pil["life"]), 0.0, 1.0)
		var ease_out := 1.0 - pow(t, 1.6)
		var w := float(pil["width"]) * (1.0 - t * 0.62)
		var h := float(pil["height"])
		var base_p: Vector2 = pil["pos"]
		var c: Color = pil["color"]
		_glow_canvas.draw_rect(Rect2(base_p.x - w * 0.5, base_p.y - h, w, h), Color(c.r, c.g, c.b, 0.24 * ease_out))
		_glow_canvas.draw_rect(Rect2(base_p.x - w * 0.24, base_p.y - h, w * 0.48, h), Color(c.r, c.g, c.b, 0.42 * ease_out))
		_glow_canvas.draw_rect(Rect2(base_p.x - w * 0.09, base_p.y - h, w * 0.18, h), Color(1.0, 1.0, 1.0, 0.55 * ease_out))

	# 2. Luminous Expanding Shockwave Rings (outer halo + crisp core)
	for r: Dictionary in _rings:
		var t := clampf(float(r["age"]) / float(r["life"]), 0.0, 1.0)
		var rad := lerpf(float(r["start_r"]), float(r["end_r"]), 1.0 - pow(1.0 - t, 2.4))
		var base_col: Color = r["color"]
		var alpha := pow(1.0 - t, 1.35)
		var w := maxf(1.2, float(r["width"]) * (1.0 - t * 0.65))
		_glow_canvas.draw_arc(r["pos"] as Vector2, rad, 0.0, TAU, 44, Color(base_col.r, base_col.g, base_col.b, alpha * 0.38), w * 2.6)
		_glow_canvas.draw_arc(r["pos"] as Vector2, rad, 0.0, TAU, 44, Color(base_col.r, base_col.g, base_col.b, alpha * 0.92), w)

	# 3. Animated Sweeping Crescent Slash Arcs (Interrupt Kick & Cleaves)
	for s: Dictionary in _slashes:
		var t := clampf(float(s["age"]) / float(s["life"]), 0.0, 1.0)
		var alpha := pow(1.0 - t, 1.4)
		var dir_sign := float(s["facing"])
		var rad := float(s["radius"]) * (0.86 + t * 0.24)
		var center: Vector2 = s["pos"]
		var sweep := lerpf(0.45, 1.28, minf(1.0, t * 2.2))
		var mid_a := 0.0 if dir_sign > 0.0 else PI
		var a0 := mid_a - sweep
		var a1 := mid_a + sweep
		var c_out: Color = s["outer"]
		var c_in: Color = s["inner"]
		_glow_canvas.draw_arc(center, rad + 6.0, a0, a1, 24, Color(c_out.r, c_out.g, c_out.b, alpha * 0.42), 20.0 * (1.0 - t * 0.5))
		_glow_canvas.draw_arc(center, rad, a0, a1, 24, Color(c_out.r, c_out.g, c_out.b, alpha * 0.95), 9.5 * (1.0 - t * 0.55))
		_glow_canvas.draw_arc(center, rad - 8.0, a0 + 0.15, a1 - 0.15, 20, Color(c_in.r, c_in.g, c_in.b, alpha * 0.88), 5.0 * (1.0 - t * 0.5))
		_glow_canvas.draw_arc(center, rad - 2.0, a0 + 0.25, a1 - 0.25, 18, Color(1.0, 1.0, 1.0, alpha * 0.90), 2.6)

	# 4. Multi-layer Jagged Lightning Bolts
	for b: Dictionary in _bolts:
		var t := clampf(float(b["age"]) / float(b["life"]), 0.0, 1.0)
		var alpha := 1.0 - t
		var pts: PackedVector2Array = b["pts"]
		var c: Color = b["color"]
		var w := float(b["width"])
		_glow_canvas.draw_polyline(pts, Color(c.r, c.g, c.b, alpha * 0.42), w * 2.5, true)
		_glow_canvas.draw_polyline(pts, Color(c.r, c.g, c.b, alpha * 0.95), w, true)
		_glow_canvas.draw_polyline(pts, Color(1.0, 1.0, 1.0, alpha * 0.95), maxf(1.5, w * 0.36), true)

	# 5. Additive Star & Halo Impact Flares
	for f: Dictionary in _flares:
		var t := clampf(float(f["age"]) / float(f["life"]), 0.0, 1.0)
		var alpha := pow(1.0 - t, 1.5)
		var pos: Vector2 = f["pos"]
		var rad := float(f["radius"]) * (0.55 + t * 0.75)
		var c: Color = f["color"]
		_glow_canvas.draw_circle(pos, rad * 0.85, Color(c.r, c.g, c.b, alpha * 0.36))
		_glow_canvas.draw_circle(pos, rad * 0.38, Color(1.0, 1.0, 1.0, alpha * 0.85))
		if bool(f["star"]):
			var rot := float(f["rot"])
			for k in range(2):
				var v := Vector2.from_angle(rot + k * PI * 0.5) * rad * 1.45
				_glow_canvas.draw_line(pos - v, pos + v, Color(c.r, c.g, c.b, alpha * 0.82), 4.5 * (1.0 - t * 0.5), true)
				_glow_canvas.draw_line(pos - v * 0.65, pos + v * 0.65, Color(1.0, 1.0, 1.0, alpha * 0.95), 2.0, true)

	# 6. Velocity-Aligned Tapered Glowing Energy Streaks & Shards
	for p: Dictionary in _particles:
		var t := clampf(float(p["age"]) / float(p["life"]), 0.0, 1.0)
		var base_col: Color = p["color"]
		var alpha := pow(clampf(1.0 - t, 0.0, 1.0), 1.2)
		var sz := float(p["size"]) * (1.0 - t * 0.52)
		var pos: Vector2 = p["pos"]
		var vel: Vector2 = p["vel"]
		var spd := vel.length()
		if bool(p.get("streak", true)) and spd > 40.0:
			var tail := pos - vel.normalized() * clampf(spd * 0.048, sz * 1.6, 32.0)
			_glow_canvas.draw_line(tail, pos, Color(base_col.r, base_col.g, base_col.b, alpha * 0.45), sz * 1.85, true)
			_glow_canvas.draw_line(tail.lerp(pos, 0.35), pos, Color(base_col.r, base_col.g, base_col.b, alpha * 0.95), sz * 0.95, true)
			_glow_canvas.draw_circle(pos, sz * 0.55, Color(1.0, 1.0, 1.0, alpha * 0.9))
		else:
			var poly := PackedVector2Array([
				pos + Vector2(0.0, -sz),
				pos + Vector2(sz, 0.0),
				pos + Vector2(0.0, sz),
				pos + Vector2(-sz, 0.0),
			])
			_glow_canvas.draw_colored_polygon(poly, Color(base_col.r, base_col.g, base_col.b, alpha))
