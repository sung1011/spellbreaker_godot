class_name VoidGrimoire
extends EnemyBase

signal meteor_interrupted(grimoire: VoidGrimoire)

var _bob_time: float = 0.0
var _anchor_y: float = 0.0
var _spell_meteor: SpellData


func _init() -> void:
	display_name = "虚空魔典"
	max_hp = 110.0
	max_stagger = 40.0
	uses_stagger_bar = false
	immune_to_hard_stun = false
	is_main_boss = false
	body_size = Vector2(40.0, 46.0)


func _on_enemy_ready() -> void:
	_anchor_y = global_position.y
	_spell_meteor = SpellData.create(&"void_meteor", "灭团陨石 (快打断!)", 3.4, true, 32.0, 35.0)
	cast_bar.start_cast(_spell_meteor)


func _physics_process(delta: float) -> void:
	_tick_base_visuals(delta)
	_bob_time += delta * 3.5
	global_position.y = _anchor_y + sin(_bob_time) * 7.0
	queue_redraw()


func _on_cast_completed(_spell: SpellData) -> void:
	# Uninterrupted wipe mechanic: rain 4 large meteor telegraph strikes across arena
	CombatFeel.spawn_text(global_position + Vector2(0.0, -40.0), "陨石降临!", Color(1.0, 0.25, 0.35), 1.35)
	CombatFeel.shake(10.0, 0.35)
	var xs := [210.0, 490.0, 770.0, 1050.0]
	for x_pos in xs:
		var zone := TelegraphZone.new()
		var atk := CombatAttack.make(30.0, self, 0.0, false, 0.0, Vector2(0.0, -200.0), &"void_meteor")
		zone.setup_circle(
			Vector2(x_pos, 608.0),
			108.0,
			0.85,
			0.22,
			atk,
			true,
			Color(1.0, 0.2, 0.36),
			&"stun"
		)
		get_parent().add_child(zone)
	queue_free()


func _on_interrupted_penalty(_spell: SpellData) -> void:
	# Kicking the Grimoire shatters it instantly and transfers stagger damage to main Boss!
	meteor_interrupted.emit(self)
	queue_free()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_bob_time * 3.0)
	var col := Color(0.58, 0.24, 0.92).lerp(Color(0.22, 0.88, 1.0), pulse * 0.45)
	if _hit_flash_timer > 0.0:
		col = Color.WHITE

	# Floating spellbook visual
	draw_circle(Vector2.ZERO, 34.0 + pulse * 5.0, Color(0.24, 0.85, 1.0, 0.16))
	draw_rect(Rect2(-20.0, -23.0, 40.0, 46.0), col)
	draw_rect(Rect2(-20.0, -23.0, 40.0, 46.0), Color(1.0, 0.9, 0.4), false, 2.5)
	draw_line(Vector2(0.0, -21.0), Vector2(0.0, 21.0), Color(1.0, 0.95, 0.7), 2.0)
	_draw_status_overlays()
