class_name TwinLunaPartner
extends EnemyBase
## Lunar half of the Twin Arcanists Boss (月蚀魔导·露娜).
## Shares Health & Stagger pool directly with her twin Sol (TwinArcanistsBoss) and specializes in
## elevated Purple Stun-Only resonance casts and Lunar Tether links.

var sol_boss: TwinArcanistsBoss = null
var _hover_time: float = 0.0
var _anchor_pos: Vector2 = Vector2(970.0, 385.0)
var _spell_lunar_resonance: SpellData
var _spell_eclipse_nova: SpellData


func _init() -> void:
	display_name = "月蚀魔导·露娜"
	max_hp = 9999.0  # Damage is forwarded directly to Sol's shared Boss HP pool
	max_stagger = 100.0
	uses_stagger_bar = false
	immune_to_hard_stun = true
	is_main_boss = false
	body_size = Vector2(48.0, 66.0)


func _on_enemy_ready() -> void:
	_anchor_pos = global_position
	_spell_lunar_resonance = SpellData.create(&"lunar_resonance", "月蚀共鸣 (需击晕!)", 2.65, false, 20.0, 40.0, true)
	_spell_eclipse_nova = SpellData.create(&"eclipse_nova", "月蚀新星 (需击晕!)", 2.50, false, 26.0, 45.0, true)


func set_anchor(pos: Vector2) -> void:
	_anchor_pos = pos
	global_position = pos


func start_purple_cast(use_nova: bool) -> void:
	if cast_bar.is_casting or (sol_boss != null and sol_boss.is_incapacitated()):
		return
	cast_bar.start_cast(_spell_eclipse_nova if use_nova else _spell_lunar_resonance)


func _physics_process(delta: float) -> void:
	_tick_base_visuals(delta)
	_hover_time += delta * 2.8
	if sol_boss != null and is_instance_valid(sol_boss) and sol_boss.stagger.is_staggered:
		cast_bar.force_cancel()
	global_position.y = _anchor_pos.y + sin(_hover_time) * 8.0
	queue_redraw()


func _on_hit_received(attack: CombatAttack) -> void:
	if sol_boss == null or not is_instance_valid(sol_boss) or sol_boss.health.is_dead:
		return

	_hit_flash_timer = 0.08
	var is_bonus_window := sol_boss.stagger.is_staggered
	var dealt := sol_boss.health.apply_damage(attack.damage)
	if dealt > 0.0:
		if attack.source != null and attack.source.is_in_group("player"):
			GameEvents.player_damage_dealt.emit(dealt, is_bonus_window)
		var num_col := Color(1.0, 0.86, 0.25) if is_bonus_window else Color(0.86, 0.68, 1.0)
		CombatFeel.spawn_text(global_position + Vector2(randf_range(-14.0, 14.0), -40.0), "%d" % int(roundf(dealt)), num_col, 1.2 if is_bonus_window else 0.92)
		CombatVfx.spawn_hit_sparks(global_position, num_col)
		SfxSynth.play(&"hit", 0.1, -3.0)

	# Interrupt check on Luna's Purple Stun-Only casts
	if (attack.can_interrupt or attack.stun_duration > 0.0) and cast_bar.is_casting:
		cast_bar.try_interrupt(attack.stun_duration > 0.0)

	# Forward stagger damage to shared Twin Stagger pool
	if attack.stagger_damage > 0.0:
		sol_boss.stagger.apply_stagger_damage(attack.stagger_damage)


func _on_cast_completed(spell: SpellData) -> void:
	if sol_boss == null or not is_instance_valid(sol_boss) or sol_boss.health.is_dead:
		return
	var diff := CombatStats.get_difficulty_profile()
	var dmg := spell.damage * float(diff["damage_mult"])
	var player := _get_player()
	var count := 8 if spell.id == &"eclipse_nova" else 5
	for i in range(count):
		var angle := float(i) * (TAU / float(count))
		var dir := Vector2.RIGHT.rotated(angle)
		var atk := CombatAttack.make(dmg, self, 0.0, false, 0.0, dir * 150.0, spell.id)
		var bolt := ProjectileBullet.new()
		bolt.configure(global_position, dir, 340.0, atk, false, Color(0.82, 0.42, 1.0), 8.0, 3.0, player if count == 5 else null, 1.6)
		get_parent().add_child(bolt)
	SfxSynth.play(&"laser", 0.04, 1.0)


func _on_interrupted_penalty(spell: SpellData) -> void:
	if sol_boss != null and is_instance_valid(sol_boss) and not sol_boss.health.is_dead:
		sol_boss.stagger.apply_stagger_damage(spell.stagger_on_interrupt)
		CombatFeel.spawn_text(global_position + Vector2(0.0, -56.0), "月蚀中断! 双子 -%d 破防!" % int(spell.stagger_on_interrupt), Color(0.88, 0.62, 1.0), 1.2)


func _draw() -> void:
	var col := Color(0.46, 0.22, 0.72)
	if sol_boss != null and is_instance_valid(sol_boss) and sol_boss.stagger.is_staggered:
		col = Color(0.55, 0.48, 0.34)
	if _hit_flash_timer > 0.0:
		col = Color.WHITE

	# Crescent moon halo + geometric caster body
	draw_arc(Vector2(0.0, -40.0), 14.0, 0.3, PI * 1.7, 24, Color(0.88, 0.62, 1.0), 3.5)
	var poly := PackedVector2Array([
		Vector2(0.0, -32.0),
		Vector2(22.0, -4.0),
		Vector2(16.0, 32.0),
		Vector2(-16.0, 32.0),
		Vector2(-22.0, -4.0),
	])
	draw_colored_polygon(poly, col)
	draw_polyline(poly + PackedVector2Array([poly[0]]), Color(0.88, 0.64, 1.0), 2.5, true)
	draw_circle(Vector2(0.0, -10.0), 6.0, Color(1.0, 0.95, 0.65))
