class_name ArchonSingularityBoss
extends EnemyBase
## Boss 5: Archon of Singularity (大断法审判长·奥术奇点) — Ultimate 3-Phase Raid Finale!
## - Phase 1 (100%-65% HP): Singularity Decree (Cyan-Gold Kick) + Sweeping Laser Walls (Red Dodge) + 1 Mirror Clone.
## - Phase 2 (65%-30% HP): Raises high platforms, deploys SoakTower + Sweeping Laser Wall + Dual Mirror Clones (Cyan + Purple).
## - Phase 3 (<=30% HP): Singularity Collapse Soft Enrage (25s Normal/Heroic, 20s Mythic + TetherLink), accelerated casts & Purple/Cyan burst chains!

const GRAVITY := 1420.0
const ANCHORS: Array[Vector2] = [Vector2(250.0, 586.0), Vector2(640.0, 586.0), Vector2(1030.0, 586.0)]

var phase: int = 1
var enrage_timer: float = -1.0
var enrage_triggered: bool = false

var _facing: int = -1
var _action_timer: float = 1.1
var _pattern_index: int = 0
var _active_mirrors: Array[ArcaneMirrorEcho] = []
var _active_soaks: Array[SoakTower] = []
var _active_tether: TetherLink = null
var _pulse: float = 0.0

var _spell_decree: SpellData
var _spell_laser_wall: SpellData
var _spell_singularity_pulse: SpellData


func _init() -> void:
	display_name = "大断法审判长·奥术奇点"
	max_hp = 1750.0
	max_stagger = 145.0
	uses_stagger_bar = true
	immune_to_hard_stun = true
	is_main_boss = true
	body_size = Vector2(60.0, 86.0)
	sprite_path = "res://assets/sprites/archon_singularity.png"
	sprite_scale = Vector2(0.86, 0.86)
	sprite_offset = Vector2(0.0, -14.0)
	is_floating = true


func _on_enemy_ready() -> void:
	_spell_decree = SpellData.create(&"singularity_decree", "奇点裁决 (快踢断!)", 2.0, true, 22.0, 36.0, false)
	_spell_laser_wall = SpellData.create(&"laser_wall", "扫荡光墙 (跳/冲躲避)", 1.15, false, 24.0, 0.0, false)
	_spell_singularity_pulse = SpellData.create(&"singularity_collapse", "时空奇点震荡 (击晕打断!)", 2.8, false, 18.0, 42.0, true, true)

	health.health_changed.connect(_on_health_changed)


func _exit_tree() -> void:
	_cleanup_summons()
	super._exit_tree()


func _cleanup_summons() -> void:
	for m in _active_mirrors:
		if is_instance_valid(m):
			m.queue_free()
	_active_mirrors.clear()
	for s in _active_soaks:
		if is_instance_valid(s):
			s.queue_free()
	_active_soaks.clear()
	if _active_tether != null and is_instance_valid(_active_tether):
		_active_tether.cancel()
	_active_tether = null


func _scaled_damage(base_dmg: float) -> float:
	var diff := CombatStats.get_difficulty_profile()
	var mult := 1.45 if enrage_triggered else 1.0
	return base_dmg * float(diff["damage_mult"]) * mult


func _physics_process(delta: float) -> void:
	_tick_base_visuals(delta)
	_pulse += delta * 5.0
	velocity.y = minf(800.0, velocity.y + GRAVITY * delta)
	velocity.x = move_toward(velocity.x, 0.0, 950.0 * delta)

	if phase >= 3 and enrage_timer > 0.0 and not health.is_dead:
		enrage_timer = maxf(0.0, enrage_timer - delta)
		if enrage_timer <= 0.0 and not enrage_triggered:
			_trigger_soft_enrage()

	if is_incapacitated():
		move_and_slide()
		queue_redraw()
		return

	var player := _get_player()
	if player == null:
		move_and_slide()
		queue_redraw()
		return

	if not cast_bar.is_casting:
		_facing = 1 if player.global_position.x >= global_position.x else -1

	if cast_bar.is_casting:
		move_and_slide()
		queue_redraw()
		return

	_action_timer -= delta
	if _action_timer <= 0.0:
		_execute_next_pattern()

	move_and_slide()
	queue_redraw()


func _execute_next_pattern() -> void:
	_pattern_index += 1
	if phase == 1:
		match _pattern_index % 3:
			1:
				_teleport_to_furthest_anchor()
				cast_bar.start_cast(_spell_decree)
				_action_timer = 1.35
			2:
				cast_bar.start_cast(_spell_laser_wall)
				_spawn_sweeping_laser_walls(false)
				_action_timer = 1.30
			_:
				_spawn_mirror_wave(1)
				_teleport_to_furthest_anchor()
				_action_timer = 1.65
	elif phase == 2:
		match _pattern_index % 3:
			1:
				_teleport_to_furthest_anchor()
				_spawn_soak_tower()
				cast_bar.start_cast(_spell_laser_wall)
				_spawn_sweeping_laser_walls(true)
				_action_timer = 1.35
			2:
				_spawn_mirror_wave(2)
				cast_bar.start_cast(_spell_decree)
				_action_timer = 1.45
			_:
				cast_bar.start_cast(_spell_singularity_pulse)
				_action_timer = 1.35
	else:
		# Phase 3: High-pressure enrage chain spaced cleanly against Kick (4s) & Stun (7s) CDs
		if CombatStats.difficulty_tier == DifficultyConfig.Tier.MYTHIC and (_active_tether == null or not is_instance_valid(_active_tether)):
			_spawn_singularity_tether()
		match _pattern_index % 3:
			1:
				_teleport_to_furthest_anchor()
				cast_bar.start_cast(_spell_decree)
				_action_timer = 1.25
			2:
				_spawn_sweeping_laser_walls(true)
				cast_bar.start_cast(_spell_singularity_pulse)
				_action_timer = 1.45
			_:
				_spawn_mirror_wave(2)
				cast_bar.start_cast(_spell_laser_wall)
				_spawn_sweeping_laser_walls(false)
				_action_timer = 1.50


func _teleport_to_furthest_anchor() -> void:
	var old_pos := global_position
	var player := _get_player()
	var best := ANCHORS[0]
	var best_dist := -1.0
	for pt: Vector2 in ANCHORS:
		var d := pt.distance_to(player.global_position) if player != null else 0.0
		if d > best_dist:
			best_dist = d
			best = pt
	CombatVfx.spawn_ring(old_pos, Color(0.35, 0.90, 1.0), 52.0, 10.0, 0.22, 3.8)
	global_position = best
	CombatVfx.spawn_lightning(old_pos, best, Color(0.42, 0.94, 1.0), 0.18)
	CombatVfx.spawn_ring(best, Color(1.0, 0.88, 0.34), 14.0, 82.0, 0.26, 4.2)
	CombatVfx.spawn_hit_sparks(global_position, Color(0.55, 0.92, 1.0))


func _spawn_sweeping_laser_walls(dual_beams: bool) -> void:
	if get_parent() == null:
		return
	var atk := CombatAttack.make(_scaled_damage(24.0), self, 0.0, false, 0.0, Vector2(0.0, -140.0), &"singularity_laser_wall")
	# Low horizontal laser sweep (jump over or dash through!)
	var low_beam := TelegraphZone.new()
	low_beam.setup_box(Vector2(640.0, 594.0), Vector2(1180.0, 44.0), 1.05, 0.22, atk, 0.0, true, Color(1.0, 0.22, 0.42), &"laser")
	get_parent().add_child(low_beam)
	_register_telegraph(low_beam)
	if dual_beams:
		var mid_x := 420.0 if (_pattern_index % 2 == 0) else 860.0
		var v_beam := TelegraphZone.new()
		v_beam.setup_box(Vector2(mid_x, 360.0), Vector2(72.0, 580.0), 1.15, 0.22, atk, 0.0, true, Color(1.0, 0.34, 0.22), &"laser")
		get_parent().add_child(v_beam)
		_register_telegraph(v_beam)


func _spawn_mirror_wave(count: int) -> void:
	if get_parent() == null:
		return
	# Clear stale dead mirror refs
	for i in range(_active_mirrors.size() - 1, -1, -1):
		if not is_instance_valid(_active_mirrors[i]):
			_active_mirrors.remove_at(i)
	if _active_mirrors.size() >= 2:
		return

	var spawn_positions: Array[Vector2] = [Vector2(310.0, 396.0), Vector2(970.0, 396.0)]
	for i in range(mini(count, 2)):
		var m := ArcaneMirrorEcho.new()
		m.name = "ArcaneMirror_%d_%d" % [_pattern_index, i]
		var is_purple := (i == 1) or (count == 1 and (_pattern_index % 2 == 0))
		m.configure_mirror(self, is_purple)
		m.global_position = spawn_positions[i]
		get_parent().add_child(m)
		m.cast_bar.speed_scale = cast_bar.speed_scale
		_active_mirrors.append(m)


func _spawn_soak_tower() -> void:
	if get_parent() == null:
		return
	var tower := SoakTower.new()
	var x_pos := 360.0 if global_position.x > 640.0 else 920.0
	tower.setup(Vector2(x_pos, 638.0), 5.0, _scaled_damage(24.0), self)
	get_parent().add_child(tower)
	_active_soaks.append(tower)


func _spawn_singularity_tether() -> void:
	var player := _get_player()
	if get_parent() == null or player == null:
		return
	var dist := global_position.distance_to(player.global_position)
	var break_dist := clampf(maxf(460.0, dist + 180.0), 460.0, 860.0)
	_active_tether = TetherLink.new()
	_active_tether.setup(self, player, 4.2, break_dist, _scaled_damage(22.0))
	get_parent().add_child(_active_tether)


func _on_cast_completed(spell: SpellData) -> void:
	var player := _get_player()
	if player == null or get_parent() == null:
		return
	if spell.id == &"singularity_decree":
		var dir := (player.global_position - global_position).normalized()
		var atk := CombatAttack.make(_scaled_damage(spell.damage), self, 0.0, false, 0.0, dir * 160.0, &"singularity_decree")
		for angle: float in [-0.28, -0.14, 0.0, 0.14, 0.28]:
			var b := ProjectileBullet.new()
			b.configure(global_position, dir.rotated(angle), 470.0, atk, false, Color(0.35, 0.94, 1.0), 8.0, 2.2)
			get_parent().add_child(b)
		SfxSynth.play(&"laser", 0.04)
	elif spell.id == &"singularity_collapse":
		var atk := CombatAttack.make(_scaled_damage(26.0), self, 0.0, false, 0.0, Vector2(0.0, -180.0), &"singularity_collapse")
		var pulse_zone := TelegraphZone.new()
		pulse_zone.setup_circle(player.global_position, 130.0, 0.45, 0.20, atk, true, Color(0.82, 0.36, 1.0), &"stun")
		get_parent().add_child(pulse_zone)
		_register_telegraph(pulse_zone)


func _on_interrupted_penalty(_spell: SpellData) -> void:
	_action_timer = maxf(_action_timer, 1.55)


func _on_health_changed(current_hp: float, max_hp_val: float) -> void:
	var ratio := current_hp / maxf(1.0, max_hp_val)
	if phase == 1 and ratio <= 0.65:
		phase = 2
		BgmSynth.set_intensity(2)
		GameEvents.arena_phase_changed.emit(2)
		CombatFeel.shake(12.0, 0.32)
		CombatFeel.zoom_punch(0.055, 0.30)
		CombatFeel.chroma_pulse(0.017, 0.30)
		CombatVfx.spawn_boss_phase_burst(global_position, Color(0.45, 0.78, 1.0))
		CombatFeel.spawn_text(Vector2(640.0, 200.0), "P2 律法联动：符文塔 + 双镜像同步降临!", Color(0.75, 0.48, 1.0), 1.45)
		_spawn_mirror_wave(2)
		_spawn_soak_tower()
	elif phase == 2 and ratio <= 0.30:
		phase = 3
		BgmSynth.set_intensity(3)
		GameEvents.arena_phase_changed.emit(3)
		var is_mythic := CombatStats.difficulty_tier == DifficultyConfig.Tier.MYTHIC
		enrage_timer = 26.0 if is_mythic else 30.0
		cast_bar.speed_scale *= 1.18
		CombatFeel.shake(14.0, 0.38)
		CombatFeel.zoom_punch(0.07, 0.36)
		CombatFeel.chroma_pulse(0.020, 0.36)
		CombatVfx.spawn_boss_phase_burst(global_position, Color(1.0, 0.28, 0.48))
		CombatFeel.screen_flash(Color(1.0, 0.28, 0.45, 0.32), 0.35)
		CombatFeel.spawn_text(Vector2(640.0, 195.0), "P3 奇点坍缩！%.0fs 软狂暴倒计时!" % enrage_timer, Color(1.0, 0.32, 0.46), 1.55)
		if is_mythic:
			_spawn_singularity_tether()


func _trigger_soft_enrage() -> void:
	enrage_triggered = true
	cast_bar.speed_scale *= 1.25
	CombatFeel.shake(15.0, 0.4)
	CombatFeel.chroma_pulse(0.022, 0.42)
	CombatVfx.spawn_boss_phase_burst(global_position, Color(1.0, 0.16, 0.24))
	CombatFeel.screen_flash(Color(1.0, 0.16, 0.24, 0.42), 0.42)
	CombatFeel.spawn_text(Vector2(640.0, 210.0), "奇点狂暴! 施法加速 & 伤害 +45%!", Color(1.0, 0.22, 0.30), 1.6)


func _draw() -> void:
	_set_visual_facing(_facing)
	var half := body_size * 0.5
	var body_col := Color(0.95, 0.24, 0.38) if enrage_triggered else (Color(0.54, 0.28, 0.96) if phase >= 3 else (Color(0.28, 0.56, 0.96) if phase == 2 else Color(0.22, 0.78, 0.95)))
	# Rotating outer singularity rings
	draw_arc(Vector2.ZERO, 60.0 + 4.0 * sin(_pulse), _pulse, _pulse + PI * 1.4, 28, Color(body_col.r, body_col.g, body_col.b, 0.65), 3.0)
	draw_arc(Vector2.ZERO, 48.0, -_pulse * 1.3, -_pulse * 1.3 + PI * 1.2, 24, Color(1.0, 0.88, 0.34, 0.75), 2.5)

	# P3 Enrage countdown floating below Archon
	if phase >= 3:
		var font := ThemeDB.fallback_font
		if font != null:
			var etxt := "★ 已狂暴! ★" if enrage_triggered else "坍缩狂暴 %.1fs" % enrage_timer
			draw_string(font, Vector2(-78.0, half.y + 18.0), etxt, HORIZONTAL_ALIGNMENT_CENTER, 156.0, 12.0, Color(1.0, 0.32, 0.42))

	_draw_status_overlays()
