class_name EmberImp
extends EnemyBase
## Volatile Flamecaller add: chases player then casts a Purple Stun-Only Detonation.
## Stunning/interrupting it extinguishes the imp and transfers 20 stagger damage to Flamecaller Ragg!

signal imp_extinguished(imp: EmberImp)
signal imp_detonated(imp: EmberImp)

const GRAVITY := 1450.0
const CHASE_SPEED := 155.0

var _spell_self_destruct: SpellData
var _pulse: float = 0.0


func _init() -> void:
	display_name = "自爆火灵"
	max_hp = 95.0
	max_stagger = 35.0
	uses_stagger_bar = false
	immune_to_hard_stun = false
	is_main_boss = false
	body_size = Vector2(32.0, 36.0)
	sprite_path = "res://assets/sprites/ember_imp.png"
	sprite_scale = Vector2(0.72, 0.72)
	sprite_offset = Vector2(0.0, -4.0)
	is_floating = true


func _on_enemy_ready() -> void:
	_spell_self_destruct = SpellData.create(&"ember_detonate", "烈焰自爆 (需击晕!)", 2.55, false, 28.0, 20.0, true)


func _physics_process(delta: float) -> void:
	_tick_base_visuals(delta)
	_pulse += delta * 9.0
	velocity.y = minf(800.0, velocity.y + GRAVITY * delta)

	if is_incapacitated():
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	var player := _get_player()
	if player != null and not cast_bar.is_casting:
		var dx := player.global_position.x - global_position.x
		_set_visual_facing(1 if dx >= 0.0 else -1)
		if absf(dx) <= 135.0:
			velocity.x = 0.0
			cast_bar.start_cast(_spell_self_destruct)
		else:
			velocity.x = signf(dx) * CHASE_SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)

	move_and_slide()
	queue_redraw()


func _on_cast_completed(spell: SpellData) -> void:
	var diff := CombatStats.get_difficulty_profile()
	var dmg := spell.damage * float(diff["damage_mult"])
	var zone := TelegraphZone.new()
	var atk := CombatAttack.make(dmg, self, 0.0, false, 0.0, Vector2(0.0, -220.0), &"ember_detonate")
	zone.setup_circle(global_position, 145.0, 0.15, 0.22, atk, true, Color(1.0, 0.36, 0.14), &"stun")
	get_parent().add_child(zone)
	CombatFeel.shake(9.0, 0.26)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -44.0), "火灵自爆!", Color(1.0, 0.32, 0.16), 1.3)
	imp_detonated.emit(self)
	queue_free()


func _on_interrupted_penalty(_spell: SpellData) -> void:
	CombatFeel.spawn_text(global_position + Vector2(0.0, -44.0), "火灵熄灭!", Color(0.38, 1.0, 0.72), 1.2)
	imp_extinguished.emit(self)
	queue_free()


func _draw() -> void:
	var r := 24.0 + 3.0 * sin(_pulse)
	var col := Color(1.0, 0.42, 0.14) if not cast_bar.is_casting else Color(0.86, 0.32, 1.0)
	draw_circle(Vector2.ZERO, r, Color(col.r, col.g, col.b, 0.16))
	_draw_status_overlays()
