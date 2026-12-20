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
	var col := Color(0.32, 1.0, 0.68) if _player_inside else Color(1.0, 0.76, 0.22)
	if rem < 1.2 and not _player_inside:
		col = Color(1.0, 0.28, 0.36)

	var pillar_h := 130.0
	var pulse_w := soak_radius * (0.85 + 0.08 * sin(_pulse))
	# Vertical translucent beam
	draw_rect(Rect2(-pulse_w * 0.75, -pillar_h, pulse_w * 1.5, pillar_h), Color(col.r, col.g, col.b, 0.18))
	draw_rect(Rect2(-soak_radius, -14.0, soak_radius * 2.0, 14.0), Color(col.r, col.g, col.b, 0.38))
	draw_rect(Rect2(-soak_radius, -14.0, soak_radius * 2.0, 14.0), col, false, 2.5)

	# Countdown shrinking inner bar (shows remaining time before explosion)
	var bar_w := soak_radius * 2.0
	draw_rect(Rect2(-bar_w * 0.5, -pillar_h - 14.0, bar_w, 8.0), Color(0.06, 0.08, 0.14, 0.9))
	draw_rect(Rect2(-bar_w * 0.5, -pillar_h - 14.0, bar_w * (1.0 - ratio), 8.0), col)
	draw_rect(Rect2(-bar_w * 0.5, -pillar_h - 14.0, bar_w, 8.0), col.lightened(0.25), false, 1.5)

	# Soak capture progress bar when player is standing inside
	if soak_progress > 0.0:
		var cap := clampf(soak_progress / maxf(0.05, soak_hold_required), 0.0, 1.0)
		draw_rect(Rect2(-bar_w * 0.5, -24.0, bar_w * cap, 6.0), Color(0.45, 1.0, 0.8))

	var font := ThemeDB.fallback_font
	if font != null:
		var lbl := "踩圈 %.1fs" % rem if not _player_inside else "吸收中..."
		draw_string(font, Vector2(-60.0, -pillar_h - 20.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 12, col)
