class_name PrayerPriest
extends EnemyBase
## Phase 2 add for High Inquisitor Vaelk: casts an interruptible Sanctum Heal on the Boss
## while Vaelk simultaneously casts a Purple Stun-Only chant (classic MMO dual-control check).

signal prayer_interrupted(priest: PrayerPriest)
signal prayer_completed(priest: PrayerPriest)

var _bob_time: float = 0.0
var _anchor_y: float = 0.0
var _spell_prayer: SpellData


func _init() -> void:
	display_name = "祈祷祭司"
	max_hp = 120.0
	max_stagger = 40.0
	uses_stagger_bar = false
	immune_to_hard_stun = false
	is_main_boss = false
	body_size = Vector2(36.0, 50.0)


func _on_enemy_ready() -> void:
	_anchor_y = global_position.y
	_spell_prayer = SpellData.create(&"sanctum_prayer", "圣殿复苏祷言 (快踢断!)", 2.7, true, 0.0, 25.0, false)
	cast_bar.start_cast(_spell_prayer)


func _physics_process(delta: float) -> void:
	_tick_base_visuals(delta)
	_bob_time += delta * 3.0
	global_position.y = _anchor_y + sin(_bob_time) * 5.0
	queue_redraw()


func _on_cast_completed(_spell: SpellData) -> void:
	prayer_completed.emit(self)
	queue_free()


func _on_interrupted_penalty(_spell: SpellData) -> void:
	prayer_interrupted.emit(self)
	queue_free()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_bob_time * 3.0)
	var col := Color(0.88, 0.72, 0.28).lerp(Color(0.28, 0.92, 1.0), pulse * 0.4)
	if _hit_flash_timer > 0.0:
		col = Color.WHITE

	# Sanctum acolyte silhouette
	draw_circle(Vector2.ZERO, 30.0 + pulse * 4.0, Color(1.0, 0.88, 0.36, 0.16))
	var poly := PackedVector2Array([
		Vector2(0.0, -26.0),
		Vector2(18.0, 0.0),
		Vector2(14.0, 24.0),
		Vector2(-14.0, 24.0),
		Vector2(-18.0, 0.0),
	])
	draw_colored_polygon(poly, col.darkened(0.15))
	draw_polyline(poly + PackedVector2Array([poly[0]]), Color(1.0, 0.94, 0.55), 2.5, true)
	_draw_status_overlays()
