class_name SoakTower
extends Node2D
## MMO Raid Soak Tower mechanic: stand inside the glowing rune pillar before expiry to absorb it,
## or suffer arena-wide punishment damage.

signal soaked(tower: SoakTower, player: Node2D)
signal exploded(tower: SoakTower)

@export var duration: float = 4.2
@export var soak_radius: float = 52.0
@export var soak_hold_required: float = 0.28
@export var penalty_damage: float = 22.0

var elapsed: float = 0.0
var soak_progress: float = 0.0
var resolved: bool = false
var _player_inside: bool = false
var _pulse: float = 0.0
var _owner_boss: Node2D = null


func setup(p_pos: Vector2, p_duration: float = 4.2, p_penalty_damage: float = 22.0, p_owner_boss: Node2D = null) -> void:
	global_position = p_pos
	duration = maxf(1.2, p_duration)
	penalty_damage = p_penalty_damage
	_owner_boss = p_owner_boss


func _ready() -> void:
	add_to_group("soak_towers")


func _physics_process(delta: float) -> void:
	if resolved:
		return
	var player := _find_player()
	var is_in := false
	if player != null and is_instance_valid(player):
		var dx := absf(player.global_position.x - global_position.x)
		var dy := absf(player.global_position.y - (global_position.y - 24.0))
		is_in = (dx <= soak_radius and dy <= 76.0)
	tick(delta, is_in, player)
	queue_redraw()


func tick(delta: float, player_inside: bool, player: Node2D = null) -> void:
	if resolved or delta <= 0.0:
		return
	_pulse += delta * 7.0
	_player_inside = player_inside
	elapsed += delta

	if player_inside:
		soak_progress += delta
		if soak_progress >= soak_hold_required:
			_resolve_soaked(player)
			return
	else:
		soak_progress = maxf(0.0, soak_progress - delta * 0.5)

	if elapsed >= duration:
		_resolve_exploded(player)


func _resolve_soaked(player: Node2D) -> void:
	resolved = true
	CombatStats.record_soak_completed()
	SfxSynth.play(&"interrupt", 0.04, 1.0)
	CombatVfx.spawn_ring(global_position + Vector2(0.0, -32.0), Color(0.35, 1.0, 0.72), 18.0, 120.0, 0.30, 4.5)
	CombatVfx.spawn_burst(global_position + Vector2(0.0, -32.0), Color(0.35, 1.0, 0.72), 16, 120.0, 340.0)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -78.0), "踩圈成功! 充能+1 & Boss削韧!", Color(0.35, 1.0, 0.72), 1.2)
	if player != null and player is PlayerController:
		var p := player as PlayerController
		p.charge_ability.grant_charge(1)
		p.status.apply_damage_buff(1.2, 2.5)
	soaked.emit(self, player)
	queue_free()


func _resolve_exploded(player: Node2D) -> void:
	resolved = true
	CombatStats.record_mechanic_failure()
	SfxSynth.play(&"laser", 0.02, 2.5)
	CombatVfx.spawn_ring(global_position + Vector2(0.0, -32.0), Color(1.0, 0.24, 0.36), 24.0, 220.0, 0.36, 6.0)
	CombatVfx.spawn_burst(global_position + Vector2(0.0, -32.0), Color(1.0, 0.28, 0.36), 22, 180.0, 460.0)
	CombatFeel.shake(11.0, 0.32)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -86.0), "漏踩爆炸! 全场惩罚!", Color(1.0, 0.24, 0.36), 1.4)
	if player != null and is_instance_valid(player) and player is PlayerController:
		var p := player as PlayerController
		var atk := CombatAttack.make(penalty_damage, _owner_boss, 0.0, false, 0.0, Vector2(0.0, -180.0), &"soak_explosion")
		p.hurtbox.receive_hit(atk)
	exploded.emit(self)
	queue_free()


func cancel() -> void:
	resolved = true
	queue_free()


func _find_player() -> Node2D:
	var tree := get_tree()
	if tree == null:
		return null
	var players := tree.get_nodes_in_group("player")
	return players[0] as Node2D if players.size() > 0 else null


func _draw() -> void:
	var rem := maxf(0.0, duration - elapsed)
	var ratio := clampf(elapsed / maxf(0.05, duration), 0.0, 1.0)
	var col := Color(0.32, 1.0, 0.72) if _player_inside else Color(1.0, 0.78, 0.24)
	if rem < 1.2 and not _player_inside:
		col = Color(1.0, 0.26, 0.38)

	var pillar_h := 168.0
	var pulse_w := soak_radius * (0.86 + 0.08 * sin(_pulse))
	# Layered luminous gothic light pillar (outer halo + mid shaft + bright center core)
	draw_rect(Rect2(-pulse_w * 0.95, -pillar_h, pulse_w * 1.9, pillar_h), Color(col.r, col.g, col.b, 0.09))
	draw_rect(Rect2(-pulse_w * 0.62, -pillar_h, pulse_w * 1.24, pillar_h), Color(col.r, col.g, col.b, 0.18))
	draw_rect(Rect2(-pulse_w * 0.16, -pillar_h, pulse_w * 0.32, pillar_h), Color(1.0, 0.98, 0.88, 0.24))

	# Rising glowing energy motes inside the pillar
	for k in range(5):
		var cyc := fmod(_pulse * 0.22 + float(k) * 0.2, 1.0)
		var mx := sin(_pulse * 0.9 + float(k) * 2.1) * (soak_radius * 0.55)
		var my := -12.0 - cyc * (pillar_h - 24.0)
		draw_circle(Vector2(mx, my), 3.6 * (1.0 - cyc * 0.5), Color(col.r, col.g, col.b, (1.0 - cyc) * 0.75))

	# Perspective floor rune ring at pillar base
	draw_set_transform(Vector2(0.0, -4.0), 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, soak_radius, Color(col.r, col.g, col.b, 0.28))
	draw_arc(Vector2.ZERO, soak_radius, 0.0, TAU, 36, col, 3.2)
	draw_arc(Vector2.ZERO, soak_radius * 0.74, _pulse * 0.45, _pulse * 0.45 + PI * 1.35, 24, Color(1.0, 1.0, 1.0, 0.72), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Countdown bar hovering cleanly above pillar
	var bar_w := soak_radius * 2.0
	draw_rect(Rect2(-bar_w * 0.5 - 1.5, -pillar_h - 15.5, bar_w + 3.0, 11.0), Color(0.04, 0.06, 0.12, 0.92))
	draw_rect(Rect2(-bar_w * 0.5, -pillar_h - 14.0, bar_w * (1.0 - ratio), 8.0), col)
	draw_rect(Rect2(-bar_w * 0.5, -pillar_h - 14.0, bar_w * (1.0 - ratio), 2.5), Color(1.0, 1.0, 1.0, 0.32))
	draw_rect(Rect2(-bar_w * 0.5, -pillar_h - 14.0, bar_w, 8.0), col.lightened(0.28), false, 1.4)

	if soak_progress > 0.0:
		var cap := clampf(soak_progress / maxf(0.05, soak_hold_required), 0.0, 1.0)
		draw_rect(Rect2(-bar_w * 0.5, -26.0, bar_w * cap, 6.0), Color(0.45, 1.0, 0.82))

	var font := ThemeDB.fallback_font
	if font != null:
		var lbl := "踩圈 %.1fs" % rem if not _player_inside else "吸收中..."
		draw_string(font, Vector2(-60.0 + 1.0, -pillar_h - 21.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 12, Color(0.02, 0.03, 0.06, 0.9))
		draw_string(font, Vector2(-60.0, -pillar_h - 22.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 12, col)
