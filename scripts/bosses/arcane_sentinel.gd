class_name ArcaneSentinel
extends EnemyBase

const GRAVITY := 1450.0
const MOVE_SPEED := 115.0

var _decision_timer: float = 0.85
var _melee_cd: float = 0.0
var _facing: int = -1
var _spell_homing_bolts: SpellData
var _spell_floor_wave: SpellData
var _spell_arcane_ward: SpellData


func _init() -> void:
	display_name = "精英·奥术巡逻兵"
	max_hp = 240.0
	max_stagger = 80.0
	uses_stagger_bar = true
	immune_to_hard_stun = false
	is_main_boss = false
	body_size = Vector2(46.0, 66.0)


func _on_enemy_ready() -> void:
	_spell_homing_bolts = SpellData.create(&"homing_bolts", "奥术追踪弹", 1.85, true, 16.0, 35.0)
	_spell_floor_wave = SpellData.create(&"arcane_wave", "奥术地波", 1.35, false, 20.0, 0.0)
	_spell_arcane_ward = SpellData.create(&"arcane_ward", "奥术护盾 (需击晕!)", 2.35, false, 0.0, 40.0, true)


func _physics_process(delta: float) -> void:
	_tick_base_visuals(delta)
	_melee_cd = maxf(0.0, _melee_cd - delta)
	velocity.y = minf(800.0, velocity.y + GRAVITY * delta)

	if is_incapacitated():
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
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

	# Maintain tactical spacing & punish careless hugging with clear telegraphed melee cleave
	var dist := absf(dx)
	if dist < 115.0 and _melee_cd <= 0.0 and _active_telegraphs.is_empty():
		_trigger_melee_cleave()
		velocity.x = 0.0
	elif dist > 260.0:
		velocity.x = move_toward(velocity.x, float(_facing) * MOVE_SPEED, 600.0 * delta)
	elif dist < 145.0:
		velocity.x = move_toward(velocity.x, -float(_facing) * MOVE_SPEED * 0.55, 600.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)

	_decision_timer -= delta
	if _decision_timer <= 0.0 and _active_telegraphs.is_empty():
		_decision_timer = randf_range(2.3, 3.0)
		var roll := randf()
		if roll < 0.45:
			cast_bar.start_cast(_spell_homing_bolts)
		elif roll < 0.75:
			cast_bar.start_cast(_spell_arcane_ward)
		else:
			cast_bar.start_cast(_spell_floor_wave)

	move_and_slide()
	queue_redraw()


func _trigger_melee_cleave() -> void:
	_melee_cd = 2.4
	var zone := TelegraphZone.new()
	var atk := CombatAttack.make(18.0, self, 0.0, false, 0.0, Vector2(float(_facing) * 260.0, -140.0), &"sentinel_cleave")
	zone.setup_box(
		global_position + Vector2(float(_facing) * 62.0, -4.0),
		Vector2(106.0, 62.0),
		0.58,
		0.14,
		atk,
		0.0,
		true,
		Color(1.0, 0.24, 0.34),
		&"kick"
	)
	zone.follow_node = self
	zone.follow_offset = Vector2(float(_facing) * 62.0, -4.0)
	get_parent().add_child(zone)
	_register_telegraph(zone)


func _on_cast_completed(spell: SpellData) -> void:
	var player := _get_player()
	if spell.id == &"homing_bolts":
		for i in 5:
			var angle := (-0.5 + i * 0.25) + (0.0 if _facing > 0 else PI)
			var dir := Vector2.RIGHT.rotated(angle)
			var atk := CombatAttack.make(14.0, self, 0.0, false, 0.0, dir * 130.0, &"homing_bolt")
			var bolt := ProjectileBullet.new()
			bolt.configure(
				global_position + Vector2(float(_facing) * 18.0, -18.0),
				dir,
				290.0,
				atk,
				false,
				Color(0.32, 0.85, 1.0),
				7.5,
				3.4,
				player,
				2.3
			)
			get_parent().add_child(bolt)
		SfxSynth.play(&"shoot", 0.05)
	elif spell.id == &"arcane_wave":
		# Wide low ground wave that player jumps over
		var zone := TelegraphZone.new()
		var atk := CombatAttack.make(20.0, self, 0.0, false, 0.0, Vector2(float(_facing) * 220.0, -180.0), &"floor_wave")
		zone.setup_box(
			global_position + Vector2(float(_facing) * 220.0, 18.0),
			Vector2(420.0, 32.0),
			0.35,
			0.22,
			atk,
			0.0,
			true,
			Color(1.0, 0.22, 0.42),
			&"laser"
		)
		get_parent().add_child(zone)
		_register_telegraph(zone)
	elif spell.id == &"arcane_ward":
		var healed := health.heal(28.0)
		stagger.current_stagger = minf(stagger.max_stagger, stagger.current_stagger + 35.0)
		CombatFeel.spawn_text(global_position + Vector2(0.0, -64.0), "护盾完成! +%d HP & 韧性恢复" % int(roundf(healed)), Color(0.78, 0.44, 1.0), 1.15)
		SfxSynth.play(&"cast_uninterruptible", 0.03)


func _on_interrupted_penalty(_spell: SpellData) -> void:
	# Interrupting the elite grants a clean mini-stun reward
	status.apply_stun(1.4)
	_decision_timer = 1.6


func _draw() -> void:
	var col := Color(0.32, 0.45, 0.78)
	if stagger.is_staggered:
		col = Color(0.55, 0.48, 0.35)
	elif status.is_stunned():
		col = Color(0.52, 0.40, 0.72)
	if _hit_flash_timer > 0.0:
		col = Color.WHITE

	var half := body_size * 0.5
	var draw_h := body_size.y * (0.78 if stagger.is_staggered else 1.0)
	var rect := Rect2(-half.x, half.y - draw_h, body_size.x, draw_h)
	draw_rect(rect, col)
	draw_rect(rect, Color(0.75, 0.86, 1.0), false, 2.0)

	# Sentinel eye / visor
	var eye_x := 8.0 if _facing > 0 else -18.0
	var eye_col := Color(1.0, 0.85, 0.25) if cast_bar.is_casting else Color(1.0, 0.35, 0.45)
	draw_rect(Rect2(eye_x, rect.position.y + 12.0, 12.0, 8.0), eye_col)

	# Arcane staff silhouette
	var staff_x := float(_facing) * 26.0
	draw_line(Vector2(staff_x, rect.position.y + 4.0), Vector2(staff_x, half.y), Color(0.82, 0.9, 1.0), 3.5)
	draw_circle(Vector2(staff_x, rect.position.y + 2.0), 6.0, eye_col)

	_draw_status_overlays()
