class_name TetherLink
extends Node2D
## MMO Raid Tether mechanic: stretches an energy chain between an anchor (usually Boss) and the Player.
## Pull away beyond break_distance before expiry to snap it for bonus Charge & Boss Stagger,
## otherwise it detonates for heavy penalty damage.

signal tether_broken(tether: TetherLink, player: Node2D)
signal tether_detonated(tether: TetherLink)

@export var duration: float = 3.8
@export var break_distance: float = 430.0
@export var penalty_damage: float = 24.0

var elapsed: float = 0.0
var resolved: bool = false
var _anchor: Node2D = null
var _target: Node2D = null
var _anchor_pos: Vector2 = Vector2.ZERO
var _target_pos: Vector2 = Vector2.ZERO
var _pulse: float = 0.0


func setup(p_anchor: Node2D, p_target: Node2D, p_duration: float = 3.8, p_break_distance: float = 430.0, p_penalty_damage: float = 24.0) -> void:
	_anchor = p_anchor
	_target = p_target
	duration = maxf(1.2, p_duration)
	break_distance = maxf(160.0, p_break_distance)
	penalty_damage = p_penalty_damage
	if _anchor != null and is_instance_valid(_anchor):
		_anchor_pos = _anchor.global_position
	if _target != null and is_instance_valid(_target):
		_target_pos = _target.global_position


func _ready() -> void:
	add_to_group("tether_links")


func _physics_process(delta: float) -> void:
	if resolved:
		return
	if _anchor == null or not is_instance_valid(_anchor) or _target == null or not is_instance_valid(_target):
		cancel()
		return
	_anchor_pos = _anchor.global_position
	_target_pos = _target.global_position
	tick(delta, _anchor_pos.distance_to(_target_pos), _target)
	queue_redraw()


func tick(delta: float, current_distance: float, player: Node2D = null) -> void:
	if resolved or delta <= 0.0:
		return
	_pulse += delta * 9.0
	elapsed += delta

	if current_distance >= break_distance:
		_resolve_broken(player)
		return

	if elapsed >= duration:
		_resolve_detonated(player)


func _resolve_broken(player: Node2D) -> void:
	resolved = true
	CombatStats.record_tether_broken()
	SfxSynth.play(&"interrupt", 0.04, 1.5)
	CombatFeel.hitstop(0.04, 0.08)
	var mid := (_anchor_pos + _target_pos) * 0.5
	CombatVfx.spawn_burst(mid, Color(0.35, 1.0, 0.72), 16, 130.0, 360.0)
	CombatVfx.spawn_ring(mid, Color(0.35, 1.0, 0.72), 14.0, 100.0, 0.28, 4.0)
	CombatFeel.spawn_text(mid + Vector2(0.0, -34.0), "连线拉断! 充能+1 & Boss削韧!", Color(0.35, 1.0, 0.72), 1.2)
	if player != null and player is PlayerController:
		var p := player as PlayerController
		p.charge_ability.grant_charge(1)
	tether_broken.emit(self, player)
	queue_free()


func _resolve_detonated(player: Node2D) -> void:
	resolved = true
	CombatStats.record_mechanic_failure()
	SfxSynth.play(&"laser", 0.03, 2.0)
	CombatVfx.spawn_burst(_target_pos, Color(1.0, 0.32, 0.16), 20, 150.0, 420.0)
	CombatFeel.shake(10.0, 0.30)
	CombatFeel.spawn_text(_target_pos + Vector2(0.0, -56.0), "连线引爆!", Color(1.0, 0.24, 0.34), 1.35)
	if player != null and is_instance_valid(player) and player is PlayerController:
		var p := player as PlayerController
		var dir := (_target_pos - _anchor_pos).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.LEFT
		var atk := CombatAttack.make(penalty_damage, _anchor, 0.0, false, 0.0, dir * 240.0 + Vector2(0.0, -140.0), &"tether_detonate")
		p.hurtbox.receive_hit(atk)
	tether_detonated.emit(self)
	queue_free()


func cancel() -> void:
	resolved = true
	queue_free()


func _draw() -> void:
	if resolved:
		return
	var dist := _anchor_pos.distance_to(_target_pos)
	var stretch := clampf(dist / maxf(1.0, break_distance), 0.0, 1.0)
	var rem := maxf(0.0, duration - elapsed)

	# Color shifts from dangerous fiery orange/red to bright cyan-green as you near snap distance
	var col := Color(1.0, 0.36, 0.16).lerp(Color(0.32, 1.0, 0.72), stretch)
	var thickness := lerpf(5.5, 2.0, stretch) + 0.8 * sin(_pulse)

	# Draw dual-layer glowing plasma tether polyline
	var segs := 12
	var pts := PackedVector2Array()
	var dir := (_target_pos - _anchor_pos).normalized()
	var perp := Vector2(-dir.y, dir.x)
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var base_p := _anchor_pos.lerp(_target_pos, t)
		var amp := (1.0 - stretch * 0.65) * 10.0 * sin(t * PI)
		var jitter := sin(_pulse * 1.6 + float(i) * 2.1) * amp
		pts.append(base_p + perp * jitter)
	draw_polyline(pts, Color(col.r, col.g, col.b, 0.34), maxf(5.0, thickness * 2.8), true)
	draw_polyline(pts, col, maxf(2.0, thickness), true)
	draw_polyline(pts, Color(1.0, 0.98, 0.94, 0.85), maxf(1.2, thickness * 0.38), true)
	for pt: Vector2 in [_anchor_pos, _target_pos]:
		draw_circle(pt, 16.0, Color(col.r, col.g, col.b, 0.25))
		draw_circle(pt, 8.5, col)
		draw_circle(pt, 4.0, Color.WHITE)

	var font := ThemeDB.fallback_font
	if font != null:
		var mid := (_anchor_pos + _target_pos) * 0.5
		var pct := int(roundf(stretch * 100.0))
		var pill := Rect2(mid.x - 68.0, mid.y - 29.0, 136.0, 19.0)
		draw_rect(pill, Color(0.03, 0.05, 0.10, 0.84))
		draw_rect(pill, Color(col.r, col.g, col.b, 0.65), false, 1.0)
		draw_string(font, mid + Vector2(-72.0, -15.0), "拉开扯断 %d%% (%.1fs)" % [pct, rem], HORIZONTAL_ALIGNMENT_CENTER, 144.0, 11.5, col)
