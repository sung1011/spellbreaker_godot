class_name VoidWeaverBoss
extends EnemyBase

const GRAVITY := 1450.0
const ANCHORS := [Vector2(250.0, 588.0), Vector2(640.0, 588.0), Vector2(1030.0, 588.0)]
const GRIMOIRE_SPOTS := [Vector2(310.0, 390.0), Vector2(970.0, 390.0)]

var phase: int = 1
var _facing: int = -1
var _action_timer: float = 1.2
var _pattern_index: int = 0
var _hug_timer: float = 0.0
var _anti_hug_cd: float = 0.0
var _blink_fx_timer: float = 0.0
var _siphon_pulse: float = 0.0
var _active_grimoires: Array[VoidGrimoire] = []

var _spell_void_laser: SpellData
var _spell_void_siphon: SpellData
var _spell_void_barrage: SpellData
var _spell_floor_corruption: SpellData


func _init() -> void:
	display_name = "虚空织法者·艾尔德"
	max_hp = 680.0
	max_stagger = 100.0
	uses_stagger_bar = true
	immune_to_hard_stun = true
	is_main_boss = true
	body_size = Vector2(58.0, 84.0)


func _on_enemy_ready() -> void:
	_spell_void_laser = SpellData.create(&"void_laser", "虚空射线 (不可打断)", 1.45, false, 24.0, 0.0)
	_spell_void_siphon = SpellData.create(&"void_siphon", "虚空虹吸 (打断回血!)", 2.15, true, 18.0, 35.0)
	_spell_void_barrage = SpellData.create(&"void_barrage", "虚空弹幕", 1.15, false, 15.0, 0.0)
	_spell_floor_corruption = SpellData.create(&"floor_corruption", "虚空腐化", 1.25, false, 22.0, 0.0)
	health.health_changed.connect(_on_health_changed)


func _exit_tree() -> void:
	for g in _active_grimoires.duplicate():
		if is_instance_valid(g):
			g.queue_free()
	_active_grimoires.clear()
	super._exit_tree()


func _physics_process(delta: float) -> void:
	_tick_base_visuals(delta)
	_anti_hug_cd = maxf(0.0, _anti_hug_cd - delta)
	_blink_fx_timer = maxf(0.0, _blink_fx_timer - delta)
	if cast_bar.is_casting and cast_bar.current_spell != null and cast_bar.current_spell.id == &"void_siphon":
		_siphon_pulse += delta * 8.0

	velocity.y = minf(800.0, velocity.y + GRAVITY * delta)
	velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)

	if is_incapacitated():
		_hug_timer = 0.0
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

	# Active close-range anti-hug attack (replaces unfair contact damage with clear telegraphed counterplay!)
	if global_position.distance_to(player.global_position) < 108.0 and not cast_bar.is_casting:
		_hug_timer += delta
		if _hug_timer >= 1.15 and _anti_hug_cd <= 0.0:
			_hug_timer = 0.0
			_trigger_void_shockwave()
	else:
		_hug_timer = maxf(0.0, _hug_timer - delta * 1.5)

	if cast_bar.is_casting:
		move_and_slide()
		queue_redraw()
		return

	_action_timer -= delta
	if _action_timer <= 0.0:
		_execute_next_pattern()

	move_and_slide()
	queue_redraw()


func _on_health_changed(current: float, max_val: float) -> void:
	if phase == 1 and current > 0.0 and (current / maxf(1.0, max_val)) <= 0.5:
		_enter_phase_two()


func _enter_phase_two() -> void:
	phase = 2
	cast_bar.force_cancel()
	_cancel_all_telegraphs()
	_action_timer = 1.1
	_pattern_index = 0
	SfxSynth.play(&"stagger_break", 0.02, 2.0)
	CombatFeel.shake(12.0, 0.4)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -76.0), "PHASE 2: 虚空降临!", Color(0.82, 0.42, 1.0), 1.55)
	GameEvents.arena_phase_changed.emit(2)
	_teleport_to_furthest_anchor()


func _execute_next_pattern() -> void:
	if phase == 1:
		match _pattern_index % 4:
			0:
				_fire_spread_volley(4)
				_action_timer = 1.35
			1:
				cast_bar.start_cast(_spell_void_laser)
				_spawn_laser_telegraph()
				_action_timer = 1.5
			2:
				_teleport_to_furthest_anchor()
				cast_bar.start_cast(_spell_void_siphon)
				_action_timer = 1.45
			3:
				_fire_spread_volley(5)
				_teleport_to_furthest_anchor()
				_action_timer = 1.2
	else:
		match _pattern_index % 4:
			0:
				# Signature Phase 2 dual-cast raid mechanic: Summon Void Grimoire on high platform + barrage
				_spawn_void_grimoire()
				cast_bar.start_cast(_spell_void_barrage)
				_action_timer = 1.7
			1:
				cast_bar.start_cast(_spell_floor_corruption)
				_spawn_floor_corruption_telegraphs()
				_action_timer = 1.35
			2:
				_teleport_to_furthest_anchor()
				cast_bar.start_cast(_spell_void_siphon)
				_action_timer = 1.45
			3:
				cast_bar.start_cast(_spell_void_laser)
				_spawn_laser_telegraph()
				_action_timer = 1.35

	_pattern_index += 1


func _teleport_to_furthest_anchor() -> void:
	var player := _get_player()
	var best_pos: Vector2 = ANCHORS[1]
	var best_dist := -1.0
	for anchor_var in ANCHORS:
		var anchor: Vector2 = anchor_var
		if anchor.distance_to(global_position) < 90.0:
			continue
		var d: float = anchor.distance_to(player.global_position) if player != null else randf()
		if d > best_dist:
			best_dist = d
			best_pos = anchor
	global_position = best_pos
	_blink_fx_timer = 0.25
	SfxSynth.play(&"charge", 0.08, -3.0)


func _trigger_void_shockwave() -> void:
	_anti_hug_cd = 3.2
	var zone := TelegraphZone.new()
	var player := _get_player()
	var push_dir := 1.0 if (player != null and player.global_position.x >= global_position.x) else -1.0
	var atk := CombatAttack.make(20.0, self, 0.0, false, 0.0, Vector2(push_dir * 340.0, -190.0), &"void_shockwave")
	zone.setup_circle(
		global_position,
		128.0,
		0.62,
		0.16,
		atk,
		true,
		Color(1.0, 0.24, 0.42),
		&"stun"
	)
	zone.follow_node = self
	get_parent().add_child(zone)
	_register_telegraph(zone)


func _spawn_laser_telegraph() -> void:
	var player := _get_player()
	var target_pos := player.global_position if player != null else (global_position + Vector2(float(_facing) * 400.0, 0.0))
	var dir := (target_pos - global_position).normalized()
	var beam_len := 980.0
	var zone := TelegraphZone.new()
	var atk := CombatAttack.make(24.0, self, 0.0, false, 0.0, dir * 240.0, &"void_laser")
	zone.setup_box(
		global_position + dir * (beam_len * 0.5),
		Vector2(beam_len, 42.0),
		_spell_void_laser.cast_time,
		0.24,
		atk,
		dir.angle(),
		true,
		Color(1.0, 0.18, 0.38),
		&"laser"
	)
	get_parent().add_child(zone)
	_register_telegraph(zone)


func _spawn_floor_corruption_telegraphs() -> void:
	var player := _get_player()
	var base_x := player.global_position.x if player != null else 640.0
	var offsets := [-210.0, 0.0, 210.0]
	for off in offsets:
		var x_pos := clampf(base_x + off, 120.0, 1160.0)
		var zone := TelegraphZone.new()
		var atk := CombatAttack.make(22.0, self, 0.0, false, 0.0, Vector2(0.0, -200.0), &"floor_corruption")
		zone.setup_box(
			Vector2(x_pos, 616.0),
			Vector2(130.0, 44.0),
			_spell_floor_corruption.cast_time,
			0.35,
			atk,
			0.0,
			true,
			Color(0.86, 0.2, 0.92),
			&"laser"
		)
		get_parent().add_child(zone)
		_register_telegraph(zone)


func _spawn_void_grimoire() -> void:
	var is_mythic := CombatStats.difficulty_tier == DifficultyConfig.Tier.MYTHIC
	var spots: Array[Vector2] = []
	if is_mythic:
		if _active_grimoires.size() >= 2:
			return
		spots = [GRIMOIRE_SPOTS[0], GRIMOIRE_SPOTS[1]]
		CombatFeel.spawn_text(Vector2(640.0, 210.0), "史诗机制：左右双虚空魔典同步降临!", Color(0.88, 0.42, 1.0), 1.35)
	else:
		if not _active_grimoires.is_empty():
			return
		spots = [GRIMOIRE_SPOTS[0] if global_position.x > 640.0 else GRIMOIRE_SPOTS[1]]

	for spot: Vector2 in spots:
		var grimoire := VoidGrimoire.new()
		grimoire.global_position = spot
		get_parent().add_child(grimoire)
		grimoire.meteor_interrupted.connect(_on_grimoire_interrupted)
		grimoire.tree_exited.connect(func() -> void: _active_grimoires.erase(grimoire))
		_active_grimoires.append(grimoire)
		if not is_mythic:
			CombatFeel.spawn_text(spot + Vector2(0.0, -52.0), "高台魔典出现! 快冲锋打断!", Color(0.28, 0.92, 1.0), 1.2)


func _on_grimoire_interrupted(grimoire: VoidGrimoire) -> void:
	# Rewarding the P2 raid mechanic: breaking the add transfers big stagger damage to main boss!
	_active_grimoires.erase(grimoire)
	if not health.is_dead:
		stagger.apply_stagger_damage(35.0)
		CombatFeel.spawn_text(global_position + Vector2(0.0, -82.0), "魔典碎裂! Boss -35 破防!", Color(1.0, 0.88, 0.28), 1.2)


func _fire_spread_volley(count: int) -> void:
	var player := _get_player()
	var base_dir := (player.global_position - global_position).normalized() if player != null else Vector2(float(_facing), 0.0)
	for i in count:
		var offset := (float(i) - float(count - 1) * 0.5) * 0.22
		var dir := base_dir.rotated(offset)
		var atk := CombatAttack.make(14.0, self, 0.0, false, 0.0, dir * 130.0, &"void_bolt")
		var bolt := ProjectileBullet.new()
		bolt.configure(global_position + Vector2(0.0, -14.0), dir, 390.0, atk, false, Color(0.82, 0.32, 1.0), 7.5, 2.8)
		get_parent().add_child(bolt)
	SfxSynth.play(&"shoot", 0.06)


func _on_cast_completed(spell: SpellData) -> void:
	if spell.id == &"void_siphon":
		var healed := health.heal(max_hp * 0.10)
		CombatFeel.spawn_text(global_position + Vector2(0.0, -68.0), "+%d HP (未打断!)" % int(roundf(healed)), Color(0.38, 1.0, 0.52), 1.25)
		# Radial punishment burst
		for i in 8:
			var dir := Vector2.RIGHT.rotated(i * (TAU / 8.0))
			var atk := CombatAttack.make(16.0, self, 0.0, false, 0.0, dir * 150.0, &"siphon_burst")
			var bolt := ProjectileBullet.new()
			bolt.configure(global_position, dir, 360.0, atk, false, Color(1.0, 0.3, 0.55), 8.0, 2.5)
			get_parent().add_child(bolt)
	elif spell.id == &"void_barrage":
		_fire_spread_volley(6)


func _on_interrupted_penalty(_spell: SpellData) -> void:
	_action_timer = 1.65


func _draw() -> void:
	# Teleport blink aura
	if _blink_fx_timer > 0.0:
		var a := _blink_fx_timer / 0.25
		draw_circle(Vector2.ZERO, 64.0 * (1.2 - a * 0.5), Color(0.68, 0.3, 1.0, a * 0.5))

	# Interruptible Siphon visual pull rings (screams "KICK ME!")
	if cast_bar.is_casting and cast_bar.current_spell != null and cast_bar.current_spell.id == &"void_siphon":
		var r := lerpf(92.0, 26.0, fmod(_siphon_pulse * 0.25, 1.0))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(0.22, 0.9, 1.0, 0.8), 3.0)
		draw_arc(Vector2.ZERO, r * 0.65, 0.0, TAU, 28, Color(1.0, 0.86, 0.28, 0.65), 2.0)

	var body_col := Color(0.36, 0.16, 0.58) if phase == 1 else Color(0.56, 0.12, 0.48)
	if stagger.is_staggered:
		body_col = Color(0.58, 0.48, 0.3)
	if _hit_flash_timer > 0.0:
		body_col = Color.WHITE

	var half := body_size * 0.5
	var draw_h := body_size.y * (0.72 if stagger.is_staggered else 1.0)
	var rect := Rect2(-half.x, half.y - draw_h, body_size.x, draw_h)

	# Boss cloak & shoulder silhouette
	draw_rect(rect, body_col)
	var trim_col := Color(0.85, 0.55, 1.0) if phase == 1 else Color(1.0, 0.38, 0.62)
	draw_rect(rect, trim_col, false, 3.0)

	# Crown / Halo
	var crown_y := rect.position.y - 8.0
	draw_line(Vector2(-18.0, crown_y), Vector2(0.0, crown_y - 10.0), trim_col, 3.0)
	draw_line(Vector2(0.0, crown_y - 10.0), Vector2(18.0, crown_y), trim_col, 3.0)

	# Glowing Void Eyes
	var eye_offset := 8.0 if _facing > 0 else -16.0
	var eye_col := Color(1.0, 0.88, 0.28) if (cast_bar.is_casting and cast_bar.current_spell.interruptible) else Color(1.0, 0.28, 0.45)
	draw_rect(Rect2(eye_offset, rect.position.y + 18.0, 14.0, 7.0), eye_col)

	_draw_status_overlays()
