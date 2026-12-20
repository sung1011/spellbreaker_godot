class_name ExplosiveOrb
extends EnemyBase
## Mythic+ 'Explosive' (易爆) affix orb:
## Casts a Cyan-Gold Interruptible 2.8s detonation; kicking or shooting it destroys it cleanly,
## while ignoring it triggers arena-wide AoE blast damage + mechanic failure!

var _spell_detonate: SpellData
var _pulse: float = 0.0
var _resolved: bool = false


func _init() -> void:
	display_name = "易爆火球"
	max_hp = 24.0
	max_stagger = 20.0
	uses_stagger_bar = false
	immune_to_hard_stun = false
	is_main_boss = false
	body_size = Vector2(30.0, 30.0)


func _on_enemy_ready() -> void:
	_spell_detonate = SpellData.create(&"explosive_orb", "易爆裂变 (快踢/点掉!)", 2.8, true, 20.0, 0.0, false)
	cast_bar.start_cast(_spell_detonate)


func _physics_process(delta: float) -> void:
	_tick_base_visuals(delta)
	_pulse += delta * 9.0
	queue_redraw()


func _on_cast_completed(spell: SpellData) -> void:
	if _resolved:
		return
	_resolved = true
	CombatStats.record_mechanic_failure("易爆火球未及时打断")
	var player := _get_player()
	if player != null and is_instance_valid(player):
		var p_hb := player.get_node_or_null("HurtboxComponent") as HurtboxComponent
		if p_hb != null:
			var diff := CombatStats.get_difficulty_profile()
			var dmg := spell.damage * float(diff["damage_mult"])
			p_hb.receive_hit(CombatAttack.make(dmg, self, 0.0, false, 0.0, Vector2(0.0, -140.0), &"explosive_orb"))
	CombatVfx.spawn_stagger_break(global_position)
	CombatFeel.shake(11.0, 0.28)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -28.0), "易爆球引爆!!", Color(1.0, 0.28, 0.24), 1.35)
	queue_free()


func _on_interrupted_penalty(_spell: SpellData) -> void:
	if _resolved:
		return
	_resolved = true
	CombatVfx.spawn_hit_sparks(global_position, Color(1.0, 0.88, 0.30))
	CombatFeel.spawn_text(global_position + Vector2(0.0, -24.0), "易爆球化解!", Color(0.35, 1.0, 0.72), 1.15)
	queue_free()


func _draw() -> void:
	var prog := cast_bar.get_progress() if cast_bar != null else 0.0
	var r := 14.0 + 3.0 * sin(_pulse) + prog * 4.0
	draw_circle(Vector2.ZERO, r + 5.0, Color(1.0, 0.56, 0.14, 0.28))
	draw_circle(Vector2.ZERO, r, Color(1.0, 0.76, 0.18))
	draw_circle(Vector2.ZERO, r * 0.55, Color(1.0, 0.98, 0.75))
	draw_arc(Vector2.ZERO, r + 2.0, 0.0, TAU, 24, Color(1.0, 0.30, 0.18), 2.2)
	_draw_status_overlays()
