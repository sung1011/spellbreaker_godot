class_name TwinArcanistsBoss
extends EnemyBase
## Boss 4: Twin Arcanists — Sol & Luna (双子魔导·索尔与露娜)
## Shared Health & Stagger Pool twin encounter:
## - Sol (ground/solar): Cyan-Gold Interruptible Solar Volley + Red Solar Pillar strikes.
## - Luna (elevated/lunar): Purple Stun-Only Lunar Resonance / Eclipse Nova.
## - P2 (<= 50% HP): Synchronized Dual-Cast (Sol Cyan-Gold + Luna Purple simultaneously; Mythic adds TetherLink!).

const GRAVITY := 1450.0
const SOL_ANCHORS: Array[Vector2] = [Vector2(260.0, 588.0), Vector2(640.0, 588.0), Vector2(1020.0, 588.0)]
const LUNA_ANCHORS: Array[Vector2] = [Vector2(310.0, 385.0), Vector2(970.0, 385.0)]

var phase: int = 1
var luna: TwinLunaPartner = null
var _facing: int = -1
var _action_timer: float = 1.2
var _pattern_index: int = 0
var _active_tether: TetherLink = null

var _spell_solar_volley: SpellData
var _spell_solar_pillars: SpellData


func _init() -> void:
	display_name = "双子魔导·索尔 & 露娜"
	max_hp = 900.0
	max_stagger = 115.0
	uses_stagger_bar = true
	immune_to_hard_stun = true
	is_main_boss = true
	body_size = Vector2(54.0, 78.0)
	sprite_path = "res://assets/sprites/twin_sol.png"
	sprite_scale = Vector2(0.84, 0.84)
	sprite_offset = Vector2(0.0, -12.0)
	is_floating = true


func _on_enemy_ready() -> void:
	_spell_solar_volley = SpellData.create(&"solar_volley", "日冕齐射 (快踢断!)", 2.1, true, 18.0, 35.0, false)
	_spell_solar_pillars = SpellData.create(&"solar_pillars", "日蚀光柱 (走位躲避)", 1.25, false, 22.0, 0.0, false)

	health.health_changed.connect(_on_health_changed)
	call_deferred("_spawn_luna_twin")


func _spawn_luna_twin() -> void:
	if get_parent() == null or health.is_dead:
		return
	luna = TwinLunaPartner.new()
	luna.name = "TwinLuna"
	luna.sol_boss = self
	luna.global_position = LUNA_ANCHORS[0] if global_position.x > 640.0 else LUNA_ANCHORS[1]
	get_parent().add_child(luna)
	luna.cast_bar.speed_scale = cast_bar.speed_scale
	# Raise high platforms immediately so player can jump up to contest Luna at all times
	GameEvents.arena_phase_changed.emit(2)


func _exit_tree() -> void:
	_cleanup_twin()
	super._exit_tree()


func _cleanup_twin() -> void:
	if _active_tether != null and is_instance_valid(_active_tether):
		_active_tether.cancel()
	_active_tether = null
	if luna != null and is_instance_valid(luna):
		luna.queue_free()
	luna = null


func _scaled_damage(base_dmg: float) -> float:
	var diff := CombatStats.get_difficulty_profile()
	return base_dmg * float(diff["damage_mult"])


func _physics_process(delta: float) -> void:
	_tick_base_visuals(delta)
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
	if luna != null and is_instance_valid(luna):
		luna.cast_bar.force_cancel()
	_cancel_all_telegraphs()
	_pattern_index = 0
	_action_timer = 1.05
	SfxSynth.play(&"stagger_break", 0.02, 2.2)
	CombatFeel.shake(12.0, 0.36)
	CombatFeel.chroma_pulse(0.017, 0.30)
	CombatVfx.spawn_boss_phase_burst(global_position, Color(1.0, 0.84, 0.32))
	if luna != null and is_instance_valid(luna):
		CombatVfx.spawn_boss_phase_burst(luna.global_position, Color(0.76, 0.44, 1.0))
	CombatFeel.spawn_text(Vector2(640.0, 240.0), "PHASE 2: 日月共振! (索尔踢断 + 露娜击晕!)", Color(0.98, 0.65, 1.0), 1.55)
	GameEvents.arena_phase_changed.emit(3)


func _execute_next_pattern() -> void:
	if phase == 1:
		match _pattern_index % 3:
			0:
				_reposition_twins()
				cast_bar.start_cast(_spell_solar_volley)
				_action_timer = 1.45
			1:
				if luna != null and is_instance_valid(luna):
					luna.start_purple_cast(false)
				cast_bar.start_cast(_spell_solar_pillars)
				_spawn_solar_pillars()
				_action_timer = 1.65
			2:
				_spawn_twin_tether()
				_action_timer = 1.55
	else:
		match _pattern_index % 3:
			0:
				# Signature P2 Twin Synchronized Dual-Cast: Sol Cyan-Gold + Luna Purple simultaneously!
				_reposition_twins()
				cast_bar.start_cast(_spell_solar_volley)
				if luna != null and is_instance_valid(luna):
					luna.start_purple_cast(true)
				if CombatStats.difficulty_tier == DifficultyConfig.Tier.MYTHIC:
					_spawn_twin_tether()
					CombatFeel.spawn_text(Vector2(640.0, 200.0), "史诗三线压迫：双读条 + 星界连线!", Color(0.88, 0.42, 1.0), 1.3)
				_action_timer = 1.75
			1:
				cast_bar.start_cast(_spell_solar_pillars)
				_spawn_solar_pillars()
				_action_timer = 1.35
			2:
				_spawn_twin_tether()
				if luna != null and is_instance_valid(luna):
					luna.start_purple_cast(false)
				_action_timer = 1.55

	_pattern_index += 1


func _reposition_twins() -> void:
	var player := _get_player()
	var sol_target: Vector2 = SOL_ANCHORS[0] if (player != null and player.global_position.x > 640.0) else SOL_ANCHORS[2]
	CombatVfx.spawn_burst(global_position, Color(1.0, 0.84, 0.28), 10, 80.0, 240.0)
	global_position = sol_target
	CombatVfx.spawn_ring(sol_target, Color(1.0, 0.86, 0.34), 14.0, 68.0, 0.22, 3.5)
	if luna != null and is_instance_valid(luna):
		var luna_target: Vector2 = LUNA_ANCHORS[1] if sol_target.x < 640.0 else LUNA_ANCHORS[0]
		CombatVfx.spawn_burst(luna.global_position, Color(0.76, 0.42, 1.0), 10, 80.0, 240.0)
		luna.set_anchor(luna_target)
		CombatVfx.spawn_ring(luna_target, Color(0.78, 0.48, 1.0), 14.0, 68.0, 0.22, 3.5)
	SfxSynth.play(&"charge", 0.06, -2.0)


func _spawn_solar_pillars() -> void:
	var player := _get_player()
	var px := player.global_position.x if player != null else 640.0
	for off: float in [-190.0, 0.0, 190.0]:
		var x_pos := clampf(px + off, 120.0, 1160.0)
		var zone := TelegraphZone.new()
		var atk := CombatAttack.make(_scaled_damage(22.0), self, 0.0, false, 0.0, Vector2(0.0, -210.0), &"solar_pillar")
		zone.setup_box(Vector2(x_pos, 478.0), Vector2(88.0, 320.0), 1.15, 0.24, atk, 0.0, true, Color(1.0, 0.78, 0.22), &"laser")
		get_parent().add_child(zone)
		_register_telegraph(zone)


func _spawn_twin_tether() -> void:
	if _active_tether != null and is_instance_valid(_active_tether):
		_active_tether.cancel()
	var player := _get_player()
	if player == null:
		return
	var anchor: Node2D = luna if (luna != null and is_instance_valid(luna)) else self
	var diff := CombatStats.get_difficulty_profile()
	var tether := TetherLink.new()
	tether.setup(anchor, player, 3.8 * float(diff["soak_time_mult"]), 430.0, _scaled_damage(22.0))
	get_parent().add_child(tether)
	_active_tether = tether
	tether.tether_broken.connect(func(_t: TetherLink, _p: Node2D) -> void:
		_active_tether = null
		if not health.is_dead:
			stagger.apply_stagger_damage(22.0)
	)
	tether.tether_detonated.connect(func(_t: TetherLink) -> void:
		_active_tether = null
	)


func _on_cast_completed(spell: SpellData) -> void:
	if spell.id == &"solar_volley":
		var player := _get_player()
		for i in range(6):
			var spread := (float(i) - 2.5) * 0.22
			var base_a := 0.0 if _facing > 0 else PI
			var dir := Vector2.RIGHT.rotated(base_a + spread)
			var atk := CombatAttack.make(_scaled_damage(spell.damage), self, 0.0, false, 0.0, dir * 140.0, &"solar_volley")
			var bolt := ProjectileBullet.new()
			bolt.configure(global_position + Vector2(0.0, -16.0), dir, 350.0, atk, false, Color(1.0, 0.86, 0.28), 7.5, 3.0, player, 1.8)
			get_parent().add_child(bolt)
		SfxSynth.play(&"shoot", 0.05)


func _on_interrupted_penalty(_spell: SpellData) -> void:
	_action_timer = 1.6


func _on_died() -> void:
	_cleanup_twin()
	super._on_died()


func _draw() -> void:
	_set_visual_facing(_facing)
	# Glowing animated astral link beam connecting Sol & Luna to communicate Shared Health Pool
	if luna != null and is_instance_valid(luna):
		var to_luna := luna.global_position - global_position
		draw_line(Vector2.ZERO, to_luna, Color(0.95, 0.72, 1.0, 0.16), 9.0, true)
		draw_line(Vector2.ZERO, to_luna, Color(1.0, 0.88, 0.55, 0.48), 2.6, true)
		var now_t := float(Time.get_ticks_msec()) * 0.001
		for k in range(3):
			var frac := fmod(now_t * 0.65 + float(k) / 3.0, 1.0)
			var bead := to_luna * frac
			var bcol := Color(1.0, 0.88, 0.36).lerp(Color(0.76, 0.44, 1.0), frac)
			draw_circle(bead, 7.0, Color(bcol.r, bcol.g, bcol.b, 0.28))
			draw_circle(bead, 3.4, bcol)
	_draw_status_overlays()
