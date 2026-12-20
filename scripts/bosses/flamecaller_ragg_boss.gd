class_name FlamecallerRaggBoss
extends EnemyBase
## Boss 3: Flamecaller Ragg (炎魔唤法者·拉格) — 2-Phase Raid Boss focused on
## Delayed Fire Circles, Cyan-Gold Interruptible Flame Nova, Tether Link snapping, and Purple Ember Imp adds.

const GRAVITY := 1450.0
const ANCHORS: Array[Vector2] = [Vector2(280.0, 588.0), Vector2(640.0, 588.0), Vector2(1000.0, 588.0)]

var phase: int = 1
var _facing: int = -1
var _action_timer: float = 1.15
var _pattern_index: int = 0
var _nova_pulse: float = 0.0
var _active_tether: TetherLink = null
var _active_imps: Array[EmberImp] = []

var _spell_magma_circles: SpellData
var _spell_flame_nova: SpellData
var _spell_searing_tether: SpellData


func _init() -> void:
	display_name = "炎魔唤法者·拉格"
	max_hp = 720.0
	max_stagger = 100.0
	uses_stagger_bar = true
	immune_to_hard_stun = true
	is_main_boss = true
	body_size = Vector2(58.0, 84.0)


func _on_enemy_ready() -> void:
	_spell_magma_circles = SpellData.create(&"magma_circles", "熔岩火圈 (走位躲避)", 1.15, false, 20.0, 0.0, false)
	_spell_flame_nova = SpellData.create(&"flame_nova", "烈焰新星 (快踢断!)", 2.05, true, 24.0, 35.0, false)
	_spell_searing_tether = SpellData.create(&"searing_tether", "灼热锁链 (拉开扯断!)", 1.10, false, 24.0, 0.0, false)
	health.health_changed.connect(_on_health_changed)


func _exit_tree() -> void:
	_clear_summons()
	super._exit_tree()


func _clear_summons() -> void:
	if _active_tether != null and is_instance_valid(_active_tether):
		_active_tether.cancel()
	_active_tether = null
	for imp in _active_imps.duplicate():
		if is_instance_valid(imp):
			imp.queue_free()
	_active_imps.clear()


func _scaled_damage(base_dmg: float) -> float:
	var diff := CombatStats.get_difficulty_profile()
	return base_dmg * float(diff["damage_mult"])


func _physics_process(delta: float) -> void:
	_tick_base_visuals(delta)
	if cast_bar.is_casting and cast_bar.current_spell != null and cast_bar.current_spell.id == &"flame_nova":
		_nova_pulse += delta * 8.0

	velocity.y = minf(800.0, velocity.y + GRAVITY * delta)
	velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)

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


func _on_health_changed(current: float, max_val: float) -> void:
	if phase == 1 and current > 0.0 and (current / maxf(1.0, max_val)) <= 0.50:
		_enter_phase_two()


func _enter_phase_two() -> void:
	phase = 2
	cast_bar.force_cancel()
	_cancel_all_telegraphs()
	_pattern_index = 0
	_action_timer = 1.05
	SfxSynth.play(&"stagger_break", 0.02, 2.0)
	CombatFeel.shake(12.0, 0.36)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -78.0), "PHASE 2: 熔核狂怒 (自爆火灵登场!)", Color(1.0, 0.44, 0.16), 1.55)
	GameEvents.arena_phase_changed.emit(2)
	_reposition_anchor()


func _execute_next_pattern() -> void:
	if phase == 1:
		match _pattern_index % 3:
			0:
				cast_bar.start_cast(_spell_magma_circles)
				_spawn_magma_circles()
				_action_timer = 1.45
			1:
				cast_bar.start_cast(_spell_searing_tether)
				_action_timer = 1.55
			2:
				_reposition_anchor()
				cast_bar.start_cast(_spell_flame_nova)
				_action_timer = 1.45
	else:
		match _pattern_index % 3:
			0:
				# P2 signature: Summon Purple EmberImp + cast Searing Tether simultaneously
				_spawn_ember_imp()
				cast_bar.start_cast(_spell_searing_tether)
				_action_timer = 1.65
			1:
				cast_bar.start_cast(_spell_magma_circles)
				_spawn_magma_circles()
				_action_timer = 1.35
			2:
				_reposition_anchor()
				cast_bar.start_cast(_spell_flame_nova)
				_action_timer = 1.45

	_pattern_index += 1


func _reposition_anchor() -> void:
	var player := _get_player()
	var best_pos: Vector2 = ANCHORS[1]
	var best_dist := -1.0
	for anchor: Vector2 in ANCHORS:
		if anchor.distance_to(global_position) < 90.0:
			continue
		var d: float = anchor.distance_to(player.global_position) if player != null else randf()
		if d > best_dist:
			best_dist = d
			best_pos = anchor
	global_position = best_pos
	SfxSynth.play(&"charge", 0.06, -2.0)


func _spawn_magma_circles() -> void:
	var player := _get_player()
	var base_x := player.global_position.x if player != null else 640.0
	var is_mythic := CombatStats.difficulty_tier == DifficultyConfig.Tier.MYTHIC
	var offsets: Array[float] = []
	if is_mythic:
		offsets = [-340.0, -170.0, 0.0, 170.0, 340.0]
	else:
		offsets = [-180.0, 0.0, 180.0]
	for off: float in offsets:
		var x_pos := clampf(base_x + off, 120.0, 1160.0)
		var zone := TelegraphZone.new()
		var atk := CombatAttack.make(_scaled_damage(20.0), self, 0.0, false, 0.0, Vector2(0.0, -210.0), &"magma_circle")
		zone.setup_circle(Vector2(x_pos, 616.0), 78.0, 1.05, 0.24, atk, true, Color(1.0, 0.36, 0.14), &"stun")
		get_parent().add_child(zone)
		_register_telegraph(zone)


func _spawn_searing_tether() -> void:
	if _active_tether != null and is_instance_valid(_active_tether):
		_active_tether.cancel()
	var player := _get_player()
	if player == null:
		return
	var diff := CombatStats.get_difficulty_profile()
	var tether_dur := 3.9 * float(diff["soak_time_mult"])
	var tether := TetherLink.new()
	tether.setup(self, player, tether_dur, 430.0, _scaled_damage(24.0))
	get_parent().add_child(tether)
	_active_tether = tether
	tether.tether_broken.connect(func(_t: TetherLink, _p: Node2D) -> void:
		_active_tether = null
		if not health.is_dead:
			stagger.apply_stagger_damage(20.0)
	)
	tether.tether_detonated.connect(func(_t: TetherLink) -> void:
		_active_tether = null
	)


func _spawn_ember_imp() -> void:
	var is_mythic := CombatStats.difficulty_tier == DifficultyConfig.Tier.MYTHIC
	var cap := 4 if is_mythic else 2
	if _active_imps.size() >= cap:
		return
	var dirs: Array[float] = []
	if is_mythic:
		dirs = [-1.0, 1.0]
		CombatFeel.spawn_text(global_position + Vector2(0.0, -86.0), "史诗机制：双自爆火灵夹击!", Color(0.88, 0.42, 1.0), 1.3)
	else:
		dirs = [float(_facing)]
	for d: float in dirs:
		var spawn_x := clampf(global_position.x + d * 105.0, 140.0, 1140.0)
		var imp := EmberImp.new()
		imp.global_position = Vector2(spawn_x, 595.0)
		get_parent().add_child(imp)
		_active_imps.append(imp)
		imp.imp_extinguished.connect(func(i: EmberImp) -> void:
			_active_imps.erase(i)
			if not health.is_dead:
				stagger.apply_stagger_damage(20.0)
				CombatFeel.spawn_text(global_position + Vector2(0.0, -84.0), "火灵熄灭! Boss -20 破防!", Color(0.4, 1.0, 0.72), 1.15)
		)
		imp.imp_detonated.connect(func(i: EmberImp) -> void:
			_active_imps.erase(i)
		)
		imp.defeated.connect(func(e: EnemyBase) -> void:
			_active_imps.erase(e)
		)


func _on_cast_completed(spell: SpellData) -> void:
	if spell.id == &"searing_tether":
		_spawn_searing_tether()
	elif spell.id == &"flame_nova":
		# Uninterrupted Flame Nova fires a 10-way radial ring of fireballs!
		CombatFeel.shake(10.0, 0.28)
		CombatFeel.spawn_text(global_position + Vector2(0.0, -76.0), "烈焰新星爆发!", Color(1.0, 0.32, 0.14), 1.35)
		for i in range(10):
			var dir := Vector2.RIGHT.rotated(float(i) * (TAU / 10.0))
			var atk := CombatAttack.make(_scaled_damage(spell.damage), self, 0.0, false, 0.0, dir * 180.0, &"flame_nova")
			var bolt := ProjectileBullet.new()
			bolt.configure(global_position, dir, 390.0, atk, false, Color(1.0, 0.42, 0.14), 8.5, 2.6)
			get_parent().add_child(bolt)
		SfxSynth.play(&"laser", 0.04, 1.5)


func _on_interrupted_penalty(_spell: SpellData) -> void:
	_action_timer = 1.6


func _draw() -> void:
	# Interruptible Flame Nova expanding warning ring
	if cast_bar.is_casting and cast_bar.current_spell != null and cast_bar.current_spell.id == &"flame_nova":
		var r := lerpf(32.0, 108.0, fmod(_nova_pulse * 0.28, 1.0))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(1.0, 0.48, 0.16, 0.8), 3.0)
		draw_arc(Vector2.ZERO, r * 0.65, 0.0, TAU, 28, Color(1.0, 0.88, 0.28, 0.7), 2.0)

	var body_col := Color(0.68, 0.22, 0.12) if phase == 1 else Color(0.84, 0.18, 0.10)
	if stagger.is_staggered:
		body_col = Color(0.52, 0.44, 0.34)
	if _hit_flash_timer > 0.0:
		body_col = Color.WHITE

	var half := body_size * 0.5
	var draw_h := body_size.y * (0.72 if stagger.is_staggered else 1.0)
	var rect := Rect2(-half.x, half.y - draw_h, body_size.x, draw_h)
	var trim_col := Color(1.0, 0.68, 0.22) if phase == 1 else Color(1.0, 0.38, 0.16)

	draw_rect(rect, body_col)
	draw_rect(rect, trim_col, false, 3.0)

	# Flame horns silhouette
	var top_y := rect.position.y
	draw_line(Vector2(-20.0, top_y), Vector2(-28.0, top_y - 16.0), trim_col, 4.0)
	draw_line(Vector2(20.0, top_y), Vector2(28.0, top_y - 16.0), trim_col, 4.0)

	# Molten core visor
	var visor_x := 8.0 if _facing > 0 else -20.0
	draw_rect(Rect2(visor_x, top_y + 18.0, 12.0, 7.0), Color(1.0, 0.94, 0.48))

	_draw_status_overlays()
