class_name InquisitorVaelkBoss
extends EnemyBase
## 3-Phase MMO Raid Boss: High Inquisitor Vaelk (大裁判官·瓦尔克)
## P1 (100%-65%): Cyan-Gold interruptible Judgment Sear, Red Lance Charge (bait into ArenaPillar for 3.2s crash stun!), melee Cleave.
## P2 (65%-30%): Raises platforms + summons PrayerPriest (Cyan-Gold heal) while casting Purple Zealot Chant (Stun-only) + Soak Towers.
## P3 (30%-0%): +20% cast haste, double Lance Charge combo -> Cyan-Gold Final Verdict + Soak Tower pressure.

const GRAVITY := 1450.0
const CHARGE_SPEED := 920.0
const PRIEST_SPOTS := [Vector2(310.0, 392.0), Vector2(970.0, 392.0)]
const SOAK_XS := [320.0, 640.0, 960.0]

var phase: int = 1
var is_charging: bool = false
var _facing: int = -1
var _charge_dir: float = -1.0
var _charge_timer: float = 0.0
var _charges_queued: int = 0
var _action_timer: float = 1.15
var _pattern_index: int = 0
var _cleave_cd: float = 0.0
var _zealot_buff_timer: float = 0.0
var _base_diff_cast_speed: float = 1.0

var _charge_hitbox: HitboxComponent
var _active_priest: PrayerPriest = null
var _active_towers: Array[SoakTower] = []

var _spell_judgment_sear: SpellData
var _spell_lance_charge: SpellData
var _spell_zealot_chant: SpellData
var _spell_final_verdict: SpellData


func _init() -> void:
	display_name = "大裁判官·瓦尔克"
	max_hp = 1280.0
	max_stagger = 120.0
	uses_stagger_bar = true
	immune_to_hard_stun = true
	is_main_boss = true
	body_size = Vector2(56.0, 82.0)
	sprite_path = "res://assets/sprites/inquisitor_vaelk.png"
	sprite_scale = Vector2(0.82, 0.82)
	sprite_offset = Vector2(0.0, -14.0)


func _on_enemy_ready() -> void:
	_base_diff_cast_speed = cast_bar.speed_scale

	_spell_judgment_sear = SpellData.create(&"judgment_sear", "审判灼烧 (可打断)", 2.0, true, 16.0, 35.0, false)
	_spell_lance_charge = SpellData.create(&"lance_charge", "圣枪冲锋 (引撞立柱!)", 1.35, false, 26.0, 0.0, false)
	_spell_zealot_chant = SpellData.create(&"zealot_chant", "狂热颂歌 (需击晕!)", 2.75, false, 0.0, 45.0, true)
	_spell_final_verdict = SpellData.create(&"final_verdict", "终末祷言 (极限断法!)", 2.15, true, 24.0, 40.0, false)

	# Dedicated hitbox enabled ONLY during active Lance Charge dash (preserves Zero Contact Damage otherwise)
	_charge_hitbox = HitboxComponent.new()
	_charge_hitbox.collision_layer = 64
	_charge_hitbox.collision_mask = 8
	_charge_hitbox.monitoring = false
	_charge_hitbox.monitorable = false
	var c_col := CollisionShape2D.new()
	var c_rect := RectangleShape2D.new()
	c_rect.size = Vector2(72.0, 74.0)
	c_col.shape = c_rect
	_charge_hitbox.add_child(c_col)
	add_child(_charge_hitbox)

	health.health_changed.connect(_on_health_changed)


func _exit_tree() -> void:
	_clear_summons()
	super._exit_tree()


func _clear_summons() -> void:
	if _active_priest != null and is_instance_valid(_active_priest):
		_active_priest.queue_free()
	_active_priest = null
	for tower in _active_towers.duplicate():
		if is_instance_valid(tower):
			tower.cancel()
	_active_towers.clear()


func _scaled_damage(base_dmg: float) -> float:
	var diff := CombatStats.get_difficulty_profile()
	var zealot_mult := 1.25 if _zealot_buff_timer > 0.0 else 1.0
	return base_dmg * float(diff["damage_mult"]) * zealot_mult


func _update_cast_speed_scale() -> void:
	var phase_mult := 1.20 if phase >= 3 else 1.0
	var zealot_mult := 1.25 if _zealot_buff_timer > 0.0 else 1.0
	cast_bar.speed_scale = _base_diff_cast_speed * phase_mult * zealot_mult


func _physics_process(delta: float) -> void:
	_tick_base_visuals(delta)
	_cleave_cd = maxf(0.0, _cleave_cd - delta)
	if _zealot_buff_timer > 0.0:
		_zealot_buff_timer = maxf(0.0, _zealot_buff_timer - delta)
		_update_cast_speed_scale()

	velocity.y = minf(820.0, velocity.y + GRAVITY * delta)

	if is_incapacitated():
		if is_charging:
			_stop_charge()
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	if is_charging:
		_process_charge_dash(delta)
		move_and_slide()
		queue_redraw()
		return

	var player := _get_player()
	if player == null:
		move_and_slide()
		queue_redraw()
		return

	var dx := player.global_position.x - global_position.x
	if not cast_bar.is_casting:
		_facing = 1 if dx >= 0.0 else -1

	if cast_bar.is_casting:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		move_and_slide()
		queue_redraw()
		return

	# Close-range telegraphed Discipline Cleave (encourages dashing through Vaelk's body!)
	if absf(dx) < 118.0 and _cleave_cd <= 0.0 and _active_telegraphs.is_empty():
		_trigger_discipline_cleave()
		velocity.x = 0.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)

	_action_timer -= delta
	if _action_timer <= 0.0:
		_execute_next_pattern()

	move_and_slide()
	queue_redraw()


func _on_health_changed(current: float, max_val: float) -> void:
	if current <= 0.0 or max_val <= 0.0:
		return
	var ratio := current / max_val
	if phase == 1 and ratio <= 0.65:
		_enter_phase(2)
	elif phase == 2 and ratio <= 0.30:
		_enter_phase(3)


func _enter_phase(new_phase: int) -> void:
	phase = new_phase
	_charges_queued = 0
	if is_charging:
		_stop_charge()
	cast_bar.force_cancel()
	_cancel_all_telegraphs()
	_pattern_index = 0
	_action_timer = 1.0
	_update_cast_speed_scale()
	SfxSynth.play(&"stagger_break", 0.02, 2.2)
	CombatFeel.shake(12.0, 0.38)
	CombatFeel.chroma_pulse(0.016, 0.28)
	if phase == 2:
		CombatVfx.spawn_boss_phase_burst(global_position, Color(1.0, 0.82, 0.28))
		CombatFeel.spawn_text(global_position + Vector2(0.0, -78.0), "PHASE 2: 圣殿双控试炼!", Color(1.0, 0.84, 0.32), 1.55)
		GameEvents.arena_phase_changed.emit(2)
	elif phase == 3:
		CombatVfx.spawn_boss_phase_burst(global_position, Color(1.0, 0.28, 0.36))
		CombatFeel.spawn_text(global_position + Vector2(0.0, -78.0), "PHASE 3: 终末裁决 (+20% 施法加速)!", Color(1.0, 0.32, 0.42), 1.6)
		GameEvents.arena_phase_changed.emit(3)


func _execute_next_pattern() -> void:
	if phase == 1:
		match _pattern_index % 3:
			0:
				_begin_lance_charge_windup(1)
				_action_timer = 1.4
			1:
				cast_bar.start_cast(_spell_judgment_sear)
				_action_timer = 1.4
			2:
				_trigger_discipline_cleave()
				_action_timer = 1.15
	elif phase == 2:
		match _pattern_index % 3:
			0:
				# Classic MMO dual-control check: Priest casts Cyan-Gold heal + Boss casts Purple stun-only chant!
				_spawn_prayer_priest()
				cast_bar.start_cast(_spell_zealot_chant)
				_action_timer = 1.65
			1:
				_spawn_soak_tower()
				_begin_lance_charge_windup(1)
				_action_timer = 1.45
			2:
				cast_bar.start_cast(_spell_judgment_sear)
				_action_timer = 1.35
	else:
		match _pattern_index % 3:
			0:
				# P3 climax: Double Lance Charge chain!
				_begin_lance_charge_windup(2)
				_action_timer = 1.25
			1:
				_spawn_soak_tower()
				cast_bar.start_cast(_spell_final_verdict)
				_action_timer = 1.35
			2:
				cast_bar.start_cast(_spell_zealot_chant)
				_action_timer = 1.35

	_pattern_index += 1


func _begin_lance_charge_windup(count: int) -> void:
	var player := _get_player()
	if player != null:
		_facing = 1 if player.global_position.x >= global_position.x else -1
	_charge_dir = float(_facing)
	_charges_queued = maxi(1, count)
	cast_bar.start_cast(_spell_lance_charge)


func _start_charge_dash() -> void:
	is_charging = true
	_charge_timer = 0.85
	var atk := CombatAttack.make(
		_scaled_damage(_spell_lance_charge.damage),
		self,
		0.0,
		false,
		0.0,
		Vector2(_charge_dir * 380.0, -210.0),
		&"lance_charge"
	)
	_charge_hitbox.arm(atk)
	CombatFeel.impact_frame(Color(1.0, 0.72, 0.24), 0.065)
	CombatVfx.spawn_ring(global_position, Color(1.0, 0.72, 0.22), 18.0, 88.0, 0.22, 4.5)
	CombatVfx.spawn_burst(global_position, Color(1.0, 0.56, 0.20), 16, 120.0, 360.0)
	SfxSynth.play(&"charge", 0.03, 2.0)


func _process_charge_dash(delta: float) -> void:
	velocity.x = _charge_dir * CHARGE_SPEED
	_charge_timer -= delta
	if randf() < 0.65:
		CombatVfx.spawn_streaks(global_position + Vector2(-_charge_dir * 24.0, randf_range(-16.0, 16.0)), Vector2(-_charge_dir, 0.0), 0.35, Color(1.0, 0.68, 0.22), 3, 140.0, 320.0, 4.0, 0.18)

	# Check collision with intact Sanctum Pillars -> self-stun crash reward!
	for node in get_tree().get_nodes_in_group("arena_pillars"):
		if node is ArenaPillar:
			var pillar := node as ArenaPillar
			if pillar.overlaps_charge_actor(global_position, body_size.x * 0.5):
				if pillar.trigger_crash(self):
					_on_pillar_crash()
					return

	# Stop at outer arena walls or timer end
	if _charge_timer <= 0.0 or (global_position.x <= 82.0 and _charge_dir < 0.0) or (global_position.x >= 1198.0 and _charge_dir > 0.0):
		_stop_charge()
		_charges_queued -= 1
		if _charges_queued > 0 and not is_incapacitated():
			_begin_lance_charge_windup(_charges_queued)


func _stop_charge() -> void:
	is_charging = false
	_charge_timer = 0.0
	velocity.x = 0.0
	if _charge_hitbox != null:
		_charge_hitbox.disarm()


func _on_pillar_crash() -> void:
	_stop_charge()
	_charges_queued = 0
	CombatFeel.chroma_pulse(0.018, 0.28)
	CombatVfx.spawn_ring(global_position, Color(1.0, 0.86, 0.28), 24.0, 175.0, 0.34, 6.0)
	CombatVfx.spawn_burst(global_position, Color(1.0, 0.82, 0.32), 26, 160.0, 460.0)
	# Apply heavy stagger + force crash vulnerability window (3.2s)
	var broken := stagger.apply_stagger_damage(45.0)
	if not broken and not stagger.is_staggered:
		# Force a dedicated pillar-crash stagger window even if stagger bar wasn't empty yet!
		stagger.is_staggered = true
		stagger._stagger_timer = 3.2
		stagger.stagger_broken.emit(3.2)


func _trigger_discipline_cleave() -> void:
	_cleave_cd = 2.6
	var zone := TelegraphZone.new()
	var atk := CombatAttack.make(
		_scaled_damage(20.0),
		self,
		0.0,
		false,
		0.0,
		Vector2(float(_facing) * 300.0, -160.0),
		&"discipline_cleave"
	)
	zone.setup_box(
		global_position + Vector2(float(_facing) * 76.0, -6.0),
		Vector2(132.0, 74.0),
		0.62,
		0.15,
		atk,
		0.0,
		true,
		Color(1.0, 0.24, 0.34),
		&"kick"
	)
	zone.follow_node = self
	zone.follow_offset = Vector2(float(_facing) * 76.0, -6.0)
	get_parent().add_child(zone)
	_register_telegraph(zone)


func _spawn_prayer_priest() -> void:
	if _active_priest != null and is_instance_valid(_active_priest):
		return
	var spot: Vector2 = PRIEST_SPOTS[0] if global_position.x > 640.0 else PRIEST_SPOTS[1]
	var priest := PrayerPriest.new()
	priest.global_position = spot
	get_parent().add_child(priest)
	priest.prayer_interrupted.connect(_on_priest_interrupted)
	priest.prayer_completed.connect(_on_priest_completed)
	_active_priest = priest
	CombatFeel.spawn_text(spot + Vector2(0.0, -56.0), "祭司祈祷! 踢断祭司 + 击晕 Boss 紫条!", Color(1.0, 0.9, 0.38), 1.2)


func _on_priest_interrupted(_priest: PrayerPriest) -> void:
	_active_priest = null
	if not health.is_dead:
		stagger.apply_stagger_damage(25.0)
		CombatFeel.spawn_text(global_position + Vector2(0.0, -84.0), "祈祷破除! Boss -25 破防!", Color(0.4, 1.0, 0.72), 1.15)


func _on_priest_completed(_priest: PrayerPriest) -> void:
	_active_priest = null
	if not health.is_dead:
		var healed := health.heal(health.max_hp * 0.10)
		CombatFeel.spawn_text(global_position + Vector2(0.0, -84.0), "圣殿复苏! +%d HP" % int(roundf(healed)), Color(0.45, 1.0, 0.55), 1.25)


func _spawn_soak_tower() -> void:
	var diff := CombatStats.get_difficulty_profile()
	var soak_dur := 4.4 * float(diff["soak_time_mult"])
	var is_mythic := CombatStats.difficulty_tier == DifficultyConfig.Tier.MYTHIC
	var spawn_xs: Array[float] = []
	if is_mythic:
		spawn_xs = [320.0, 960.0]
		CombatFeel.spawn_text(Vector2(640.0, 210.0), "史诗机制：双制裁符文塔降临!", Color(0.88, 0.42, 1.0), 1.3)
	else:
		spawn_xs = [float(SOAK_XS[randi() % SOAK_XS.size()])]

	for x_pos: float in spawn_xs:
		var tower := SoakTower.new()
		tower.setup(Vector2(x_pos, 638.0), soak_dur, _scaled_damage(22.0), self)
		get_parent().add_child(tower)
		_active_towers.append(tower)
		tower.soaked.connect(func(_t: SoakTower, _p: Node2D) -> void:
			_active_towers.erase(tower)
			if not health.is_dead:
				stagger.apply_stagger_damage(20.0)
		)
		tower.exploded.connect(func(_t: SoakTower) -> void:
			_active_towers.erase(tower)
		)

	if is_mythic and phase >= 3:
		_spawn_mythic_fire_walls()


func _spawn_mythic_fire_walls() -> void:
	for edge_x: float in [115.0, 1165.0]:
		var zone := TelegraphZone.new()
		var atk := CombatAttack.make(_scaled_damage(24.0), self, 0.0, false, 0.0, Vector2(0.0, -200.0), &"mythic_sanctum_fire")
		zone.setup_box(Vector2(edge_x, 560.0), Vector2(150.0, 156.0), 1.1, 0.45, atk, 0.0, true, Color(1.0, 0.24, 0.24), &"laser")
		get_parent().add_child(zone)
		_register_telegraph(zone)


func _on_cast_completed(spell: SpellData) -> void:
	if spell.id == &"lance_charge":
		_start_charge_dash()
	elif spell.id == &"judgment_sear" or spell.id == &"final_verdict":
		var player := _get_player()
		var count := 7 if spell.id == &"final_verdict" else 5
		for i in count:
			var spread := (float(i) - float(count - 1) * 0.5) * 0.24
			var base_a := 0.0 if _facing > 0 else PI
			var dir := Vector2.RIGHT.rotated(base_a + spread)
			var atk := CombatAttack.make(_scaled_damage(spell.damage), self, 0.0, false, 0.0, dir * 140.0, spell.id)
			var bolt := ProjectileBullet.new()
			bolt.configure(global_position + Vector2(0.0, -18.0), dir, 330.0, atk, false, Color(1.0, 0.78, 0.25), 7.5, 3.2, player, 2.2)
			get_parent().add_child(bolt)
		SfxSynth.play(&"shoot", 0.05)
	elif spell.id == &"zealot_chant":
		_zealot_buff_timer = 6.0
		_update_cast_speed_scale()
		CombatFeel.spawn_text(global_position + Vector2(0.0, -82.0), "狂热颂歌生效! 伤害与施法加速!", Color(0.86, 0.42, 1.0), 1.3)
		SfxSynth.play(&"stagger_break", 0.03, 1.0)


func _on_interrupted_penalty(_spell: SpellData) -> void:
	_action_timer = 1.55


func _draw() -> void:
	var dir_now := int(_charge_dir) if is_charging else _facing
	_set_visual_facing(dir_now)

	# Lance Charge lock-on track telegraph during windup
	if cast_bar.is_casting and cast_bar.current_spell != null and cast_bar.current_spell.id == &"lance_charge":
		var p := cast_bar.get_progress()
		var track_len := 980.0
		var start_x := 0.0
		var end_x := _charge_dir * track_len
		var rect_x := minf(start_x, end_x)
		var track_rect := Rect2(rect_x, -36.0, track_len, 72.0)
		draw_rect(track_rect, Color(1.0, 0.2, 0.3, 0.14 + 0.24 * p))
		draw_line(Vector2(0.0, 0.0), Vector2(end_x, 0.0), Color(1.0, 0.45, 0.38, 0.75 + 0.25 * p), 4.0)
		draw_rect(track_rect, Color(1.0, 0.28, 0.38, 0.9), false, 2.5)

	# Blazing spear charge shock-cone when charging
	if is_charging:
		var cone := PackedVector2Array([
			Vector2(_charge_dir * 72.0, -4.0),
			Vector2(_charge_dir * 12.0, -34.0),
			Vector2(_charge_dir * 12.0, 26.0),
		])
		draw_colored_polygon(cone, Color(1.0, 0.72, 0.22, 0.42))

	# Zealot buff aura
	if _zealot_buff_timer > 0.0:
		draw_arc(Vector2.ZERO, 58.0, 0.0, TAU, 36, Color(0.86, 0.38, 1.0, 0.8), 3.5)

	_draw_status_overlays()
