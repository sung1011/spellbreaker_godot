class_name PlayerController
extends CharacterBody2D

const MOVE_SPEED := 330.0
const GROUND_ACCEL := 2800.0
const AIR_ACCEL := 1850.0
const GRAVITY := 1560.0
const MAX_FALL_SPEED := 860.0
const JUMP_VELOCITY := -615.0
const DOUBLE_JUMP_VELOCITY := -545.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.12
const ACTION_BUFFER_TIME := 0.14

const SHOOT_INTERVAL := 0.14
const CHARGE_SPEED := 840.0
const CHARGE_DURATION := 0.18
const CHARGE_IFRAMES := 0.16
const CHARGE_COOLDOWN := 2.5

const KICK_COOLDOWN := 4.0
const KICK_ACTIVE_TIME := 0.11

const SPELL_COOLDOWN := 7.0
const SPELL_CAST_TIME := 0.60
const SPELL_MOVE_SCALE := 0.45

var _charge_buffer_timer: float = 0.0
var _kick_buffer_timer: float = 0.0
var _spell_buffer_timer: float = 0.0

var health: HealthComponent
var status: StatusEffectComponent
var cast_bar: CastBarComponent
var hurtbox: HurtboxComponent
var kick_hitbox: HitboxComponent
var world_cast_bar: WorldCastBar
var charge_ability: ChargeAbilityComponent

var facing: int = 1
var aim_dir: Vector2 = Vector2.RIGHT
var free_mouse_aim: bool = false

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _jumps_left: int = 2

var _shoot_timer: float = 0.0
var _charge_cd: float:
	get:
		return charge_ability.get_cooldown_remaining() if charge_ability != null else 0.0
	set(value):
		if charge_ability == null:
			return
		if value <= 0.0:
			charge_ability.reset_full()
		else:
			charge_ability.current_charges = mini(charge_ability.current_charges, charge_ability.max_charges - 1)
			charge_ability.recharge_elapsed = clampf(charge_ability.recharge_time - value, 0.0, charge_ability.recharge_time)
var _charge_timer: float = 0.0
var _charge_dir: float = 1.0
var _afterimages: Array[Dictionary] = []

var _kick_cd: float = 0.0
var _kick_visual_timer: float = 0.0
var _kick_interrupted_cast: bool = false

var _spell_cd: float = 0.0
var _shockwave_ring_timer: float = 0.0
var _shockwave_ring_pos: Vector2 = Vector2.ZERO

var _hurt_iframe_timer: float = 0.0
var _muzzle_flash_timer: float = 0.0
var _perfect_dash_icd: float = 0.0
var _shot_combo_count: int = 0
var overcharge_ready: bool = false
var _spell_data: SpellData

const COMBAT_FX_SHADER := preload("res://assets/shaders/sprite_combat_fx.gdshader")
const TEX_IDLE := preload("res://assets/sprites/player_idle.png")
const TEX_RUN1 := preload("res://assets/sprites/player_run1.png")
const TEX_RUN2 := preload("res://assets/sprites/player_run2.png")
const TEX_RUN3 := preload("res://assets/sprites/player_run3.png")
const TEX_RUN4 := preload("res://assets/sprites/player_run4.png")
const TEX_JUMP := preload("res://assets/sprites/player_jump.png")
const TEX_FALL := preload("res://assets/sprites/player_fall.png")
const TEX_DASH := preload("res://assets/sprites/player_dash.png")
const TEX_KICK := preload("res://assets/sprites/player_kick.png")
const TEX_CAST := preload("res://assets/sprites/player_cast.png")

var _sprite: Sprite2D = null
var _sprite_mat: ShaderMaterial = null
var _lit_poses: Dictionary = {}
var _hero_light: PointLight2D = null
var _anim_clock: float = 0.0
var _was_on_floor: bool = true
var _squash_scale: Vector2 = Vector2.ONE
var _recoil_offset: Vector2 = Vector2.ZERO
var _step_dust_timer: float = 0.0
var _scarf_points: Array[Vector2] = []

var _active_kick_cd_max: float = KICK_COOLDOWN
var _active_kick_dmg_mult: float = 1.0
var _active_shoot_interval: float = SHOOT_INTERVAL
var _active_bullet_dmg_mult: float = 1.0
var _active_cast_move_scale: float = SPELL_MOVE_SCALE
var _active_spell_cd_max: float = SPELL_COOLDOWN
var _active_shockwave_radius: float = 210.0
var _active_shockwave_dmg_mult: float = 1.0
var _active_shockwave_stagger: float = 45.0
var _active_stun_duration: float = 1.8
var _interrupt_lightning_enabled: bool = false
var _active_interrupt_lightning_dmg: float = 48.0
var _lightning_arcs: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("player")
	# Layer 2 = PlayerBody, Mask 1 = World ONLY (no solid enemy collision / no contact damage)
	collision_layer = 2
	collision_mask = 1

	var body_col := CollisionShape2D.new()
	var body_rect := RectangleShape2D.new()
	body_rect.size = Vector2(28.0, 46.0)
	body_col.shape = body_rect
	add_child(body_col)

	health = HealthComponent.new()
	health.max_hp = 120.0
	health.current_hp = 120.0
	add_child(health)
	health.died.connect(_on_died)

	status = StatusEffectComponent.new()
	add_child(status)

	cast_bar = CastBarComponent.new()
	add_child(cast_bar)
	cast_bar.cast_completed.connect(_on_spell_cast_completed)

	charge_ability = ChargeAbilityComponent.new()
	charge_ability.configure(&"charge", 2, CHARGE_COOLDOWN)
	add_child(charge_ability)

	# Hurtbox: Layer 4 = PlayerHurtbox (8), Mask 0
	hurtbox = HurtboxComponent.new()
	hurtbox.collision_layer = 8
	hurtbox.collision_mask = 0
	var hurt_col := CollisionShape2D.new()
	var hurt_rect := RectangleShape2D.new()
	hurt_rect.size = Vector2(24.0, 42.0)
	hurt_col.shape = hurt_rect
	hurtbox.add_child(hurt_col)
	add_child(hurtbox)
	hurtbox.hit_received.connect(_on_hit_received)
	hurtbox.attack_evaded.connect(_on_attack_evaded)

	# Kick Hitbox: Layer 6 = PlayerHitbox (32), Mask 5 = EnemyHurtbox (16)
	kick_hitbox = HitboxComponent.new()
	kick_hitbox.collision_layer = 32
	kick_hitbox.collision_mask = 16
	kick_hitbox.monitoring = false
	kick_hitbox.monitorable = false
	var kick_col := CollisionShape2D.new()
	var kick_rect := RectangleShape2D.new()
	kick_rect.size = Vector2(114.0, 76.0)
	kick_col.shape = kick_rect
	kick_col.position = Vector2(46.0, 0.0)
	kick_hitbox.add_child(kick_col)
	add_child(kick_hitbox)

	_lit_poses = {
		"idle": NormalMapUtil.wrap_lit_texture(TEX_IDLE, "res://assets/normals/player_idle_n.png", 0.52),
		"run1": NormalMapUtil.wrap_lit_texture(TEX_RUN1, "res://assets/normals/player_run1_n.png", 0.52),
		"run2": NormalMapUtil.wrap_lit_texture(TEX_RUN2, "res://assets/normals/player_run2_n.png", 0.52),
		"run3": NormalMapUtil.wrap_lit_texture(TEX_RUN3, "res://assets/normals/player_run3_n.png", 0.52),
		"run4": NormalMapUtil.wrap_lit_texture(TEX_RUN4, "res://assets/normals/player_run4_n.png", 0.52),
		"jump": NormalMapUtil.wrap_lit_texture(TEX_JUMP, "res://assets/normals/player_jump_n.png", 0.52),
		"fall": NormalMapUtil.wrap_lit_texture(TEX_FALL, "res://assets/normals/player_fall_n.png", 0.52),
		"dash": NormalMapUtil.wrap_lit_texture(TEX_DASH, "res://assets/normals/player_dash_n.png", 0.52),
		"kick": NormalMapUtil.wrap_lit_texture(TEX_KICK, "res://assets/normals/player_kick_n.png", 0.52),
		"cast": NormalMapUtil.wrap_lit_texture(TEX_CAST, "res://assets/normals/player_cast_n.png", 0.52),
	}

	_sprite = Sprite2D.new()
	_sprite.name = "PlayerSprite"
	_sprite.texture = _lit_poses["idle"]
	_sprite.position = Vector2(0.0, -18.0)
	_sprite.scale = Vector2(0.49, 0.49)
	_sprite.z_index = 4
	_sprite_mat = ShaderMaterial.new()
	_sprite_mat.shader = COMBAT_FX_SHADER
	_sprite.material = _sprite_mat
	add_child(_sprite)

	_hero_light = PointLight2D.new()
	_hero_light.name = "HeroArcaneLight"
	_hero_light.texture = NormalMapUtil.get_radial_light_texture()
	_hero_light.texture_scale = 3.2
	_hero_light.energy = 0.62
	_hero_light.height = 48.0
	_hero_light.color = Color(0.36, 0.88, 1.0)
	_hero_light.position = Vector2(12.0, -24.0)
	add_child(_hero_light)

	for i in range(6):
		_scarf_points.append(global_position)

	world_cast_bar = WorldCastBar.new()
	world_cast_bar.is_player_bar = true
	world_cast_bar.bar_size = Vector2(110.0, 10.0)
	world_cast_bar.position = Vector2(0.0, -52.0)
	world_cast_bar.z_index = 26
	add_child(world_cast_bar)
	world_cast_bar.bind(cast_bar)

	_spell_data = SpellData.create(&"arcane_shockwave", "奥术震荡波", SPELL_CAST_TIME, false, 48.0, 45.0, false)
	_spell_data.bar_color = Color(0.68, 0.42, 1.0)

	apply_talent_profile(CombatStats.get_talent_profile())

	GameEvents.player_interrupt_succeeded.connect(_on_interrupt_succeeded)
	GameEvents.player_last_second_interrupt.connect(_on_last_second_interrupt)
	GameEvents.raid_mechanic_completed.connect(_on_raid_mechanic_completed)
	GameEvents.player_damaged.emit(health.current_hp, health.max_hp)


func apply_talent_profile(profile: Dictionary) -> void:
	_active_kick_cd_max = float(profile.get("kick_cd", KICK_COOLDOWN))
	_active_kick_dmg_mult = float(profile.get("kick_dmg_mult", 1.0))
	_active_shoot_interval = SHOOT_INTERVAL * float(profile.get("shoot_interval_mult", 1.0))
	_active_bullet_dmg_mult = float(profile.get("bullet_dmg_mult", 1.0))
	_active_cast_move_scale = float(profile.get("cast_move_scale", SPELL_MOVE_SCALE))
	_active_spell_cd_max = float(profile.get("spell_cd", SPELL_COOLDOWN))
	_active_shockwave_radius = float(profile.get("shockwave_radius", 210.0))
	_active_shockwave_dmg_mult = float(profile.get("shockwave_dmg_mult", 1.0))
	_active_shockwave_stagger = float(profile.get("shockwave_stagger", 45.0))
	_active_stun_duration = float(profile.get("stun_duration", 1.8))
	_interrupt_lightning_enabled = bool(profile.get("interrupt_lightning", false))
	_active_interrupt_lightning_dmg = float(profile.get("interrupt_lightning_dmg", 48.0))
	if charge_ability != null:
		charge_ability.configure(&"charge", int(profile.get("max_charges", 2)), CHARGE_COOLDOWN)


func queue_action_buffer(action_name: StringName) -> void:
	match action_name:
		&"charge":
			_charge_buffer_timer = ACTION_BUFFER_TIME
		&"interrupt":
			_kick_buffer_timer = ACTION_BUFFER_TIME
		&"cast_spell":
			_spell_buffer_timer = ACTION_BUFFER_TIME


func reset_for_encounter(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	facing = 1
	aim_dir = Vector2.RIGHT
	apply_talent_profile(CombatStats.get_talent_profile())
	_charge_timer = 0.0
	_charge_buffer_timer = 0.0
	_kick_buffer_timer = 0.0
	_spell_buffer_timer = 0.0
	_kick_cd = 0.0
	_kick_visual_timer = 0.0
	_kick_interrupted_cast = false
	_spell_cd = 0.0
	_hurt_iframe_timer = 0.0
	_perfect_dash_icd = 0.0
	_shot_combo_count = 0
	overcharge_ready = false
	_jumps_left = 2
	_lightning_arcs.clear()
	for i in range(_scarf_points.size()):
		_scarf_points[i] = spawn_pos
	_squash_scale = Vector2.ONE
	cast_bar.force_cancel()
	kick_hitbox.disarm()
	status.reset_all()
	health.reset_full(120.0)
	hurtbox.invulnerable = false
	GameEvents.player_damaged.emit(health.current_hp, health.max_hp)


func get_cooldown_state() -> Dictionary:
	return {
		"charge_cd": charge_ability.get_cooldown_remaining(),
		"charge_max": CHARGE_COOLDOWN,
		"charge_cur": charge_ability.current_charges,
		"charge_cap": charge_ability.max_charges,
		"kick_cd": _kick_cd,
		"kick_max": _active_kick_cd_max,
		"spell_cd": _spell_cd,
		"spell_max": _active_spell_cd_max,
		"buff_rem": status.damage_buff_remaining,
		"buff_max": maxf(0.01, status.damage_buff_total),
		"buff_mult": status.damage_buff_multiplier,
	}


func _physics_process(delta: float) -> void:
	if health.is_dead:
		velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
		velocity.y = minf(MAX_FALL_SPEED, velocity.y + GRAVITY * delta)
		move_and_slide()
		_update_player_visuals(delta)
		queue_redraw()
		return

	_tick_timers(delta)
	_handle_aim_and_movement(delta)
	_handle_actions()
	_apply_soft_enemy_separation(delta)
	move_and_slide()
	_update_player_visuals(delta)
	queue_redraw()


func _tick_timers(delta: float) -> void:
	_shoot_timer = maxf(0.0, _shoot_timer - delta)
	_kick_cd = maxf(0.0, _kick_cd - delta)
	_spell_cd = maxf(0.0, _spell_cd - delta)
	_charge_buffer_timer = maxf(0.0, _charge_buffer_timer - delta)
	_kick_buffer_timer = maxf(0.0, _kick_buffer_timer - delta)
	_spell_buffer_timer = maxf(0.0, _spell_buffer_timer - delta)
	_muzzle_flash_timer = maxf(0.0, _muzzle_flash_timer - delta)
	_shockwave_ring_timer = maxf(0.0, _shockwave_ring_timer - delta)
	_perfect_dash_icd = maxf(0.0, _perfect_dash_icd - delta)

	if _kick_visual_timer > 0.0:
		_kick_visual_timer -= delta
		if _kick_visual_timer <= 0.0:
			kick_hitbox.disarm()
			if not _kick_interrupted_cast:
				GameEvents.player_interrupt_whiffed.emit()
			_kick_interrupted_cast = false

	if _hurt_iframe_timer > 0.0:
		_hurt_iframe_timer = maxf(0.0, _hurt_iframe_timer - delta)

	if _charge_timer > 0.0:
		_charge_timer = maxf(0.0, _charge_timer - delta)
		_afterimages.append({"pos": global_position, "alpha": 0.55})
		if _charge_timer <= 0.0:
			velocity.x *= 0.45
			_trigger_charge_landing_blast()

	hurtbox.invulnerable = (_hurt_iframe_timer > 0.0) or (_charge_timer > (CHARGE_DURATION - CHARGE_IFRAMES))

	for i in range(_afterimages.size() - 1, -1, -1):
		_afterimages[i]["alpha"] -= delta * 3.2
		if _afterimages[i]["alpha"] <= 0.0:
			_afterimages.remove_at(i)

	for i in range(_lightning_arcs.size() - 1, -1, -1):
		_lightning_arcs[i]["timer"] -= delta
		if _lightning_arcs[i]["timer"] <= 0.0:
			_lightning_arcs.remove_at(i)


func _handle_aim_and_movement(delta: float) -> void:
	var input_x := Input.get_axis("move_left", "move_right")
	var input_y := Input.get_axis("move_up", "move_down")

	if absf(input_x) > 0.15:
		facing = 1 if input_x > 0.0 else -1

	var raw_aim := Vector2(input_x, input_y)
	if free_mouse_aim:
		var to_mouse := get_global_mouse_position() - global_position
		if to_mouse.length_squared() > 4.0:
			aim_dir = to_mouse.normalized()
			facing = 1 if aim_dir.x >= 0.0 else -1
	elif raw_aim.length() > 0.2:
		# Snap cleanly to 8 directions for crisp Run & Gun feel
		var snapped_angle := roundf(raw_aim.angle() / (PI * 0.25)) * (PI * 0.25)
		aim_dir = Vector2.RIGHT.rotated(snapped_angle)
	else:
		aim_dir = Vector2(float(facing), 0.0)

	if is_on_floor():
		_coyote_timer = COYOTE_TIME
		_jumps_left = 2
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if Input.is_action_just_pressed("jump"):
		if Input.is_action_pressed("move_down") and is_on_floor():
			# Drop through one-way platforms smoothly
			position.y += 4.0
		else:
			_jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	if _charge_timer > 0.0:
		# Dash-Jump momentum carry: jumping during dash launches smoothly with wind streaks!
		if _jump_buffer_timer > 0.0 and (_coyote_timer > 0.0 or _jumps_left > 0):
			_charge_timer = 0.0
			_jump_buffer_timer = 0.0
			velocity.y = JUMP_VELOCITY * 0.96
			velocity.x = _charge_dir * MOVE_SPEED * 1.45
			_jumps_left = maxi(0, _jumps_left - 1)
			_squash_scale = Vector2(0.84, 1.22)
			CombatVfx.spawn_streaks(global_position + Vector2(0.0, 14.0), Vector2(-_charge_dir, 0.25), 0.45, Color(0.32, 0.94, 1.0), 8, 120.0, 320.0, 3.6, 0.24)
			return
		velocity = Vector2(_charge_dir * CHARGE_SPEED, 0.0)
		return

	var move_scale := _active_cast_move_scale if cast_bar.is_casting else 1.0
	var target_vx := input_x * MOVE_SPEED * move_scale
	var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
	velocity.x = move_toward(velocity.x, target_vx, accel * delta)

	if _jump_buffer_timer > 0.0:
		if _coyote_timer > 0.0:
			velocity.y = JUMP_VELOCITY
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			_jumps_left = 1
			CombatVfx.spawn_dust_puff(global_position + Vector2(0.0, 22.0), Color(0.64, 0.78, 0.96, 0.45), 6, 85.0)
		elif _jumps_left > 0:
			velocity.y = DOUBLE_JUMP_VELOCITY
			_jump_buffer_timer = 0.0
			_jumps_left -= 1
			_squash_scale = Vector2(0.86, 1.18)
			CombatVfx.spawn_ring(global_position + Vector2(0.0, 18.0), Color(0.32, 0.92, 1.0), 8.0, 42.0, 0.22, 3.2)

	if Input.is_action_just_released("jump") and velocity.y < -120.0:
		velocity.y *= 0.48

	# Apex hang-time for crisp platforming precision + fast-fall when holding down in air
	var grav_scale := 1.0
	if cast_bar.is_casting and velocity.y > 0.0:
		grav_scale = 0.55
	elif not is_on_floor() and absf(velocity.y) < 95.0:
		grav_scale = 0.68
	elif not is_on_floor() and velocity.y > 40.0 and Input.is_action_pressed("move_down"):
		grav_scale = 1.48
	velocity.y = minf(MAX_FALL_SPEED, velocity.y + GRAVITY * grav_scale * delta)


func _handle_actions() -> void:
	if Input.is_action_just_pressed("charge"):
		_charge_buffer_timer = ACTION_BUFFER_TIME
	if Input.is_action_just_pressed("interrupt"):
		_kick_buffer_timer = ACTION_BUFFER_TIME
	if Input.is_action_just_pressed("cast_spell"):
		_spell_buffer_timer = ACTION_BUFFER_TIME

	# 1. Charge (multi-charge; can cancel own cast to dodge emergency mechanics)
	if _charge_buffer_timer > 0.0 and charge_ability.can_use() and _charge_timer <= 0.0:
		_charge_buffer_timer = 0.0
		if cast_bar.is_casting:
			cast_bar.force_cancel()
		charge_ability.consume()
		var dir := Input.get_axis("move_left", "move_right")
		_charge_dir = (1.0 if dir > 0.0 else -1.0) if absf(dir) > 0.1 else float(facing)
		facing = int(_charge_dir)
		_charge_timer = CHARGE_DURATION
		_squash_scale = Vector2(1.28, 0.76)
		CombatFeel.camera_kick(Vector2(_charge_dir * 4.5, 0.0))
		CombatVfx.spawn_streaks(global_position, Vector2(-_charge_dir, 0.0), 0.5, Color(0.28, 0.94, 1.0), 10, 160.0, 420.0, 4.2, 0.24)
		CombatVfx.spawn_dust_puff(global_position + Vector2(0.0, 20.0), Color(0.55, 0.76, 0.96, 0.45), 6, 110.0)
		SfxSynth.play(&"charge", 0.04)
		return

	# 2. Interrupt Kick (fast, reactive, with crisp forward lunge)
	if _kick_buffer_timer > 0.0 and _kick_cd <= 0.0:
		_kick_buffer_timer = 0.0
		if cast_bar.is_casting:
			cast_bar.force_cancel()
		_perform_interrupt_kick()

	# 3. Cast Spell (Arcane Shockwave - Stun & Heavy Stagger)
	if _spell_buffer_timer > 0.0 and _spell_cd <= 0.0 and not cast_bar.is_casting and _charge_timer <= 0.0:
		_spell_buffer_timer = 0.0
		cast_bar.start_cast(_spell_data)
		SfxSynth.play(&"cast_interruptible", 0.03, -4.0)

	# 4. Run & Gun Primary Fire
	if Input.is_action_pressed("shoot") and _shoot_timer <= 0.0 and not cast_bar.is_casting and _charge_timer <= 0.0:
		_fire_primary_shot()


func _fire_primary_shot() -> void:
	_shoot_timer = _active_shoot_interval
	var relic_eff := CombatStats.get_relic_effects()
	var hp_bonus := (1.0 + float(relic_eff["high_hp_weapon_bonus"])) if health.get_ratio() >= 0.75 else 1.0
	var muzzle := global_position + aim_dir * 24.0 + Vector2(0.0, -4.0)

	if overcharge_ready:
		# Mega Man X inspired Overcharged Piercing Rail-Shot!
		overcharge_ready = false
		_shot_combo_count = 0
		_muzzle_flash_timer = 0.11
		_recoil_offset = (-aim_dir * 6.2).limit_length(6.5)
		var rail_dmg := 34.0 * _active_bullet_dmg_mult * hp_bonus * status.damage_buff_multiplier
		var rail_atk := CombatAttack.make(rail_dmg, self, 16.0, false, 0.0, aim_dir * 165.0, &"player_rail_shot")
		var rail := ProjectileBullet.new()
		rail.pierce_count = 2
		rail.configure(muzzle, aim_dir, 1080.0, rail_atk, true, Color(1.0, 0.90, 0.34), 10.5, 1.5)
		get_parent().add_child(rail)
		CombatVfx.spawn_impact_flare(muzzle, Color(1.0, 0.90, 0.34), aim_dir, 1.25)
		CombatFeel.camera_kick(-aim_dir * 4.2)
		CombatFeel.shake(4.5, 0.12)
		SfxSynth.play(&"rail_shot", 0.04, 1.5)
		return

	_shot_combo_count += 1
	if _shot_combo_count >= 7:
		_shot_combo_count = 0
		overcharge_ready = true
		SfxSynth.play(&"skill_ready", 0.03, -5.0)

	_muzzle_flash_timer = 0.065
	_recoil_offset = (-aim_dir * 3.2).limit_length(3.5)
	var dmg := 12.0 * _active_bullet_dmg_mult * hp_bonus * status.damage_buff_multiplier
	var atk := CombatAttack.make(dmg, self, 2.5, false, 0.0, aim_dir * 45.0, &"player_shot")
	var bullet := ProjectileBullet.new()
	var col := Color(1.0, 0.88, 0.35) if status.damage_buff_remaining > 0.0 else Color(0.28, 0.94, 1.0)
	bullet.configure(muzzle, aim_dir, 840.0, atk, true, col, 5.5, 1.4)
	get_parent().add_child(bullet)
	CombatVfx.spawn_streaks(muzzle, aim_dir, 0.55, col, 3, 95.0, 220.0, 2.4, 0.12)
	SfxSynth.play(&"shoot", 0.08, -4.0)


func _perform_interrupt_kick() -> void:
	_kick_cd = _active_kick_cd_max
	_kick_visual_timer = KICK_ACTIVE_TIME + 0.06
	_kick_interrupted_cast = false
	kick_hitbox.scale.x = float(facing)
	# Tactile forward lunge + crisp Air-Kick Stall when contesting elevated casters!
	velocity.x = float(facing) * maxf(absf(velocity.x), 210.0) + float(facing) * 145.0
	if not is_on_floor():
		velocity.y = minf(velocity.y, -135.0)
	_squash_scale = Vector2(1.24, 0.82)
	CombatFeel.camera_kick(Vector2(float(facing) * 5.5, 0.0))
	CombatVfx.spawn_slash_arc(global_position + Vector2(float(facing) * 32.0, -4.0), facing, Color(1.0, 0.88, 0.28), Color(0.28, 0.96, 1.0), 58.0, 0.22)
	var dmg := 18.0 * _active_kick_dmg_mult * status.damage_buff_multiplier
	var atk := CombatAttack.make(dmg, self, 12.0, true, 0.0, Vector2(float(facing) * 180.0, -60.0), &"interrupt_kick")
	kick_hitbox.arm(atk)
	SfxSynth.play(&"kick", 0.06)


func _on_spell_cast_completed(_spell: SpellData) -> void:
	_spell_cd = _active_spell_cd_max
	_shockwave_ring_timer = 0.35
	_shockwave_ring_pos = global_position + Vector2(float(facing) * 28.0, 0.0)
	var relic_eff := CombatStats.get_relic_effects()
	var dmg := _spell_data.damage * _active_shockwave_dmg_mult * float(relic_eff["shockwave_damage_mult"]) * status.damage_buff_multiplier
	var stagger_val := _active_shockwave_stagger * float(relic_eff["shockwave_stagger_mult"])
	var atk := CombatAttack.make(dmg, self, stagger_val, true, _active_stun_duration, Vector2(float(facing) * 120.0, -80.0), &"arcane_shockwave")

	var radius := _active_shockwave_radius
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		if enemy.global_position.distance_to(_shockwave_ring_pos) <= radius:
			var enemy_hurtbox := enemy.get_node_or_null("HurtboxComponent") as HurtboxComponent
			if enemy_hurtbox != null:
				enemy_hurtbox.receive_hit(atk)

	CombatVfx.spawn_shockwave(_shockwave_ring_pos, radius, Color(0.76, 0.44, 1.0))
	SfxSynth.play(&"stun", 0.04, 2.2)
	CombatFeel.hitstop(0.06, 0.07)
	CombatFeel.shake(9.0, 0.24)
	CombatFeel.camera_kick(Vector2(float(facing) * 6.5, -2.5))
	CombatFeel.chroma_pulse(0.011, 0.22)


func _trigger_charge_landing_blast() -> void:
	var relic_eff := CombatStats.get_relic_effects()
	var blast_dmg := float(relic_eff["charge_landing_blast_damage"])
	if blast_dmg <= 0.0:
		return
	var atk := CombatAttack.make(blast_dmg * status.damage_buff_multiplier, self, 14.0, false, 0.0, Vector2(float(facing) * 90.0, -40.0), &"phase_nova_blast")
	var hit_any := false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
		if (enemy as Node2D).global_position.distance_to(global_position) <= 150.0:
			var hb := enemy.get_node_or_null("HurtboxComponent") as HurtboxComponent
			if hb != null:
				hb.receive_hit(atk)
				hit_any = true
	CombatVfx.spawn_ring(global_position, Color(0.26, 0.94, 1.0), 14.0, 148.0, 0.28, 4.5)
	CombatVfx.spawn_burst(global_position, Color(0.24, 0.90, 1.0), 12, 120.0, 320.0, 4.2, 0.28, 120.0)
	if hit_any:
		CombatFeel.spawn_text(global_position + Vector2(0.0, -48.0), "残影爆破!", Color(0.28, 0.92, 1.0), 1.08)


func _on_interrupt_succeeded(target: Node2D, _spell_name: String) -> void:
	# Core WoW/Action dopamine loop: restore a Charge + +25% damage buff + prime Overcharged Rail-Shot!
	_kick_interrupted_cast = true
	overcharge_ready = true
	charge_ability.grant_charge(1)
	status.apply_damage_buff(1.25, 3.0)
	var relic_eff := CombatStats.get_relic_effects()
	var cdr := float(relic_eff["interrupt_spell_cdr"])
	if cdr > 0.0 and _spell_cd > 0.0:
		_spell_cd = maxf(0.0, _spell_cd - cdr)
		CombatFeel.spawn_text(global_position + Vector2(0.0, -96.0), "时序回流 -%.1fs 击晕CD" % cdr, Color(1.0, 0.88, 0.34), 0.98)
	Input.start_joy_vibration(0, 0.35, 0.65, 0.16)
	var is_last_sec := target != null and is_instance_valid(target) and (target is EnemyBase) and (target as EnemyBase).cast_bar.last_interrupt_was_last_second
	if not is_last_sec:
		CombatFeel.spawn_text(global_position + Vector2(0.0, -64.0), "冲锋+1 · 穿透重炮就绪!", Color(0.35, 1.0, 0.72), 1.05)

	# Breaker Talent Perk: Chain Lightning zaps nearby enemies on every interrupt!
	if _interrupt_lightning_enabled and target != null and is_instance_valid(target):
		_trigger_interrupt_chain_lightning(target)


func _trigger_interrupt_chain_lightning(origin_target: Node2D) -> void:
	var zapped := 0
	var zap_atk := CombatAttack.make(_active_interrupt_lightning_dmg * status.damage_buff_multiplier, self, 20.0, false, 0.0, Vector2.ZERO, &"breaker_lightning")
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if zapped >= 2 or not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
		var e2d := enemy as Node2D
		if e2d.global_position.distance_to(origin_target.global_position) <= 440.0:
			var hb := e2d.get_node_or_null("HurtboxComponent") as HurtboxComponent
			if hb != null:
				hb.receive_hit(zap_atk)
				CombatVfx.spawn_lightning(global_position + Vector2(0.0, -10.0), e2d.global_position, Color(1.0, 0.94, 0.38), 0.26, 1)
				_lightning_arcs.append({"from": global_position, "to": e2d.global_position, "timer": 0.24})
				zapped += 1
	if zapped > 0:
		CombatFeel.spawn_text(origin_target.global_position + Vector2(0.0, -76.0), "断法连锁闪电!", Color(1.0, 0.94, 0.42), 1.15)


func _on_last_second_interrupt(_target: Node2D, _spell_name: String) -> void:
	status.apply_damage_buff(1.35, 4.0)
	var relic_eff := CombatStats.get_relic_effects()
	var heal_amt := float(relic_eff["last_second_heal"])
	if heal_amt > 0.0 and not health.is_dead:
		health.heal(heal_amt)
		GameEvents.player_damaged.emit(health.current_hp, health.max_hp)
		CombatFeel.spawn_text(global_position + Vector2(0.0, -104.0), "压哨虹吸 +%d HP!" % int(heal_amt), Color(0.35, 1.0, 0.72), 1.1)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -82.0), "压哨断法! +35% 伤害", Color(1.0, 0.92, 0.32), 1.25)


func _on_raid_mechanic_completed(_kind: StringName) -> void:
	if health.is_dead:
		return
	var relic_eff := CombatStats.get_relic_effects()
	var heal_amt := float(relic_eff["mechanic_clear_heal"])
	if heal_amt > 0.0:
		health.heal(heal_amt)
		GameEvents.player_damaged.emit(health.current_hp, health.max_hp)
		CombatFeel.spawn_text(global_position + Vector2(0.0, -56.0), "机制守护 +%d HP" % int(heal_amt), Color(0.55, 0.95, 1.0), 1.05)


func _on_attack_evaded(_attack: CombatAttack) -> void:
	# Perfect Dash: phasing through an active enemy attack during Charge i-frames!
	if health.is_dead or _charge_timer <= 0.0 or _perfect_dash_icd > 0.0:
		return
	_perfect_dash_icd = 0.65
	charge_ability.grant_charge(1)
	overcharge_ready = true
	SfxSynth.play(&"perfect_dash", 0.03, 2.0)
	CombatFeel.hitstop(0.06, 0.06)
	CombatFeel.slow_motion(0.22, 0.45)
	CombatFeel.chroma_pulse(0.015, 0.24)
	CombatFeel.impact_frame(Color(0.32, 0.96, 1.0), 0.06)
	CombatVfx.spawn_ring(global_position, Color(0.32, 0.96, 1.0), 14.0, 128.0, 0.30, 5.5)
	CombatVfx.spawn_burst(global_position, Color(1.0, 0.92, 0.38), 16, 140.0, 420.0, 5.2, 0.36, 120.0)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -76.0), "极限闪避!! 充能+1 & 重炮就绪", Color(0.36, 0.98, 1.0), 1.32)
	GameEvents.player_perfect_dash.emit(global_position)


func _on_hit_received(attack: CombatAttack) -> void:
	var dealt := health.apply_damage(attack.damage)
	if dealt <= 0.0:
		return
	CombatStats.record_player_hit(attack.tag, dealt, health.current_hp)
	if cast_bar.is_casting:
		cast_bar.force_cancel()
	_hurt_iframe_timer = 0.75
	velocity += attack.knockback
	SfxSynth.play(&"player_hurt", 0.05, 1.8)
	CombatFeel.hitstop(0.055, 0.07)
	CombatFeel.shake(10.0, 0.26)
	CombatFeel.chroma_pulse(0.015, 0.26)
	CombatFeel.screen_flash(Color(1.0, 0.16, 0.26, 0.22), 0.20)
	CombatVfx.spawn_impact_flare(global_position, Color(1.0, 0.28, 0.38), Vector2.UP, 1.2)
	Input.start_joy_vibration(0, 0.5, 0.8, 0.20)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -34.0), "-%d" % int(roundf(dealt)), Color(1.0, 0.32, 0.42), 1.18)
	GameEvents.player_damaged.emit(health.current_hp, health.max_hp)


func _on_died() -> void:
	cast_bar.force_cancel()
	kick_hitbox.disarm()
	CombatFeel.shake(13.0, 0.38)
	CombatFeel.chroma_pulse(0.020, 0.36)
	GameEvents.player_died.emit()


func _apply_soft_enemy_separation(delta: float) -> void:
	# Soft pushback prevents sitting dead-center inside an enemy while preserving ZERO contact damage
	if _charge_timer > 0.0:
		return
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
		var enemy_2d := enemy as Node2D
		var diff: Vector2 = global_position - enemy_2d.global_position
		if absf(diff.x) < 34.0 and absf(diff.y) < 42.0:
			var push_dir := -1.0 if diff.x < 0.0 else 1.0
			if absf(diff.x) < 2.0:
				push_dir = -float(facing)
			velocity.x += push_dir * 480.0 * delta


func _update_player_visuals(delta: float) -> void:
	_anim_clock += delta
	_recoil_offset = _recoil_offset.lerp(Vector2.ZERO, minf(1.0, delta * 26.0))
	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor:
		_squash_scale = Vector2(1.24, 0.78)
		CombatVfx.spawn_dust_puff(global_position + Vector2(0.0, 22.0), Color(0.64, 0.78, 0.96, 0.52), 7, 115.0)
	elif not on_floor and _was_on_floor and velocity.y < -150.0:
		_squash_scale = Vector2(0.84, 1.20)
	_was_on_floor = on_floor
	_squash_scale = _squash_scale.lerp(Vector2.ONE, minf(1.0, delta * 15.0))

	# Footstep stone dust puffs when sprinting
	if on_floor and absf(velocity.x) > 140.0 and _charge_timer <= 0.0:
		_step_dust_timer -= delta
		if _step_dust_timer <= 0.0:
			_step_dust_timer = 0.22
			CombatVfx.spawn_dust_puff(global_position + Vector2(-float(facing) * 8.0, 22.0), Color(0.56, 0.68, 0.86, 0.36), 3, 45.0)
	else:
		_step_dust_timer = 0.04

	if _sprite != null:
		_sprite.flip_h = facing < 0
		var target_key := "idle"
		if _charge_timer > 0.0:
			target_key = "dash"
		elif _kick_visual_timer > 0.0:
			target_key = "kick"
		elif cast_bar.is_casting:
			target_key = "cast"
		elif not on_floor:
			target_key = "jump" if velocity.y < 40.0 else "fall"
		elif absf(velocity.x) > 35.0:
			var run_keys := ["run1", "run2", "run3", "run4"]
			target_key = run_keys[int(_anim_clock * 12.0) % 4]
		_sprite.texture = _lit_poses.get(target_key, TEX_IDLE)

		if _hero_light != null:
			_hero_light.position = Vector2(float(facing) * 18.0, -24.0)
			if overcharge_ready or status.damage_buff_remaining > 0.0:
				_hero_light.color = Color(1.0, 0.86, 0.34)
				_hero_light.energy = 0.64 + 0.10 * sin(_anim_clock * 10.0)
				_hero_light.texture_scale = 3.5
			elif cast_bar.is_casting:
				_hero_light.color = Color(0.76, 0.44, 1.0)
				_hero_light.energy = 0.68
				_hero_light.texture_scale = 3.6
			else:
				_hero_light.color = Color(0.34, 0.88, 1.0)
				_hero_light.energy = 0.44 + 0.06 * sin(_anim_clock * 4.0)
				_hero_light.texture_scale = 3.0

		var breath := sin(_anim_clock * 4.2) * 0.022 if (on_floor and absf(velocity.x) < 20.0) else 0.0
		_sprite.scale = Vector2(0.49 * _squash_scale.x * (1.0 + breath), 0.49 * _squash_scale.y * (1.0 - breath))
		_sprite.position = Vector2(0.0, -18.0) + _recoil_offset
		_sprite.visible = true

		if _sprite_mat != null:
			var iframe_alpha := 0.48 if (_hurt_iframe_timer > 0.0 and int(Time.get_ticks_msec() / 65) % 2 == 0) else 1.0
			_sprite_mat.set_shader_parameter("warp_alpha", iframe_alpha)
			_sprite_mat.set_shader_parameter("hit_flash", 0.88 if _hurt_iframe_timer > 0.65 else 0.0)
			if status.damage_buff_remaining > 0.0:
				_sprite_mat.set_shader_parameter("rim_color", Color(1.0, 0.86, 0.28, 1.0))
				_sprite_mat.set_shader_parameter("rim_strength", 0.95)
				_sprite_mat.set_shader_parameter("inner_glow", 0.45)
			elif _charge_timer > 0.0:
				_sprite_mat.set_shader_parameter("rim_color", Color(0.28, 0.94, 1.0, 1.0))
				_sprite_mat.set_shader_parameter("rim_strength", 1.0)
				_sprite_mat.set_shader_parameter("inner_glow", 0.55)
			elif _kick_visual_timer > 0.0:
				_sprite_mat.set_shader_parameter("rim_color", Color(1.0, 0.88, 0.30, 1.0))
				_sprite_mat.set_shader_parameter("rim_strength", 0.95)
				_sprite_mat.set_shader_parameter("inner_glow", 0.35)
			elif cast_bar.is_casting:
				_sprite_mat.set_shader_parameter("rim_color", Color(0.74, 0.44, 1.0, 1.0))
				_sprite_mat.set_shader_parameter("rim_strength", 0.92)
				_sprite_mat.set_shader_parameter("inner_glow", 0.50)
			else:
				_sprite_mat.set_shader_parameter("rim_strength", 0.0)
				_sprite_mat.set_shader_parameter("inner_glow", 0.0)

	# Flowing cyan energy scarf physics chain (used for high-speed Dash ribbon)
	if _scarf_points.size() >= 6:
		var anchor := global_position + Vector2(-float(facing) * 8.0, -22.0)
		_scarf_points[0] = anchor
		for i in range(1, _scarf_points.size()):
			var prev: Vector2 = _scarf_points[i - 1]
			var spd_boost := clampf(absf(velocity.x) / 360.0, 0.8, 1.75)
			var wind := Vector2(-float(facing) * 14.5 * spd_boost, sin(_anim_clock * 9.0 + float(i) * 0.85) * 3.8 + 1.4)
			var target: Vector2 = prev + wind * 0.62
			_scarf_points[i] = _scarf_points[i].lerp(target, minf(1.0, delta * 25.0))
			var seg := _scarf_points[i] - prev
			if seg.length() > 11.5:
				_scarf_points[i] = prev + seg.normalized() * 11.5


func _draw() -> void:
	# Soft ground contact shadow
	if is_on_floor():
		draw_set_transform(Vector2(0.0, 23.0), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, 24.0, Color(0.02, 0.03, 0.07, 0.62))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Subtle diegetic aim direction chevron arc near player (clear in both 8-way & 360 mouse aim)
	if not health.is_dead:
		var aim_ang := aim_dir.angle()
		var aim_col := Color(1.0, 0.88, 0.34, 0.55) if status.damage_buff_remaining > 0.0 else Color(0.32, 0.92, 1.0, 0.42)
		draw_arc(Vector2(0.0, -14.0), 42.0, aim_ang - 0.24, aim_ang + 0.24, 10, aim_col, 2.2)
		var tip := Vector2(0.0, -14.0) + aim_dir * 47.0
		draw_circle(tip, 2.5, Color(aim_col.r, aim_col.g, aim_col.b, 0.78))

	# Translucent Sprite-Silhouette Dash Afterimages
	for ghost in _afterimages:
		var offset: Vector2 = ghost["pos"] - global_position
		var a: float = ghost["alpha"]
		var draw_w := 94.0
		var rect := Rect2(offset + Vector2(-draw_w * 0.5, -draw_w * 0.5 - 18.0), Vector2(draw_w, draw_w))
		if facing < 0:
			rect = Rect2(offset + Vector2(draw_w * 0.5, -draw_w * 0.5 - 18.0), Vector2(-draw_w, draw_w))
		draw_texture_rect(TEX_DASH, rect, false, Color(0.24, 0.92, 1.0, a * 0.56))

	# Subtle arcane slipstream ribbon ONLY during high-speed Charge Dash (hand-drawn cape handles idle/run!)
	if _charge_timer > 0.0 and _scarf_points.size() >= 2 and not health.is_dead:
		var scarf_col := Color(1.0, 0.88, 0.28, 0.85) if status.damage_buff_remaining > 0.0 else Color(0.26, 0.92, 1.0, 0.85)
		for i in range(_scarf_points.size() - 1):
			var p1: Vector2 = _scarf_points[i] - global_position
			var p2: Vector2 = _scarf_points[i + 1] - global_position
			var w := lerpf(5.5, 1.4, float(i) / float(_scarf_points.size() - 1))
			draw_line(p1, p2, Color(scarf_col.r, scarf_col.g, scarf_col.b, 0.30), w + 4.0, true)
			draw_line(p1, p2, scarf_col, w, true)

	# Empowered interrupt aura
	if status.damage_buff_remaining > 0.0:
		draw_arc(Vector2(0.0, -14.0), 46.0, _anim_clock * 4.5, _anim_clock * 4.5 + PI * 1.4, 28, Color(1.0, 0.86, 0.28, 0.78), 2.6)

	# Casting arcane glyph beneath player
	if cast_bar.is_casting:
		var p := cast_bar.get_progress()
		var r := lerpf(44.0, 26.0, p)
		draw_circle(Vector2(0.0, -2.0), r, Color(0.68, 0.36, 1.0, 0.14))
		draw_arc(Vector2(0.0, -2.0), r, 0.0, TAU, 36, Color(0.80, 0.54, 1.0, 0.92), 2.8)
		draw_arc(Vector2(0.0, -2.0), r * 0.72, -_anim_clock * 5.0, -_anim_clock * 5.0 + PI * 1.3, 24, Color(1.0, 0.92, 0.55, 0.75), 1.8)

	# Diegetic Overcharged Rail-Shot glowing plasma orb at arm-cannon tip!
	if overcharge_ready and not health.is_dead:
		var cannon_tip := aim_dir * 34.0 + Vector2(0.0, -14.0)
		var pulse_r := 11.0 + 3.0 * sin(_anim_clock * 16.0)
		draw_circle(cannon_tip, pulse_r * 1.4, Color(1.0, 0.88, 0.30, 0.28))
		draw_arc(cannon_tip, pulse_r, _anim_clock * 9.0, _anim_clock * 9.0 + PI * 1.5, 18, Color(1.0, 0.94, 0.45, 0.95), 2.4)
		draw_circle(cannon_tip, 5.2, Color(1.0, 0.99, 0.88, 0.95))

	# Crisp cross-star muzzle flare at arm-cannon tip
	if _muzzle_flash_timer > 0.0:
		var gun_end := aim_dir * 34.0 + Vector2(0.0, -14.0)
		var m_col := Color(1.0, 0.88, 0.35) if status.damage_buff_remaining > 0.0 else Color(0.28, 0.94, 1.0)
		var perp := Vector2(-aim_dir.y, aim_dir.x)
		draw_circle(gun_end, 15.0, Color(m_col.r, m_col.g, m_col.b, 0.42))
		draw_line(gun_end - aim_dir * 6.0, gun_end + aim_dir * 18.0, Color(1.0, 0.98, 0.85, 0.95), 4.5, true)
		draw_line(gun_end - perp * 11.0, gun_end + perp * 11.0, Color(m_col.r, m_col.g, m_col.b, 0.88), 3.0, true)
		draw_circle(gun_end, 6.5, Color(1.0, 0.99, 0.90, 0.98))

	# Mini Phase Charge crystal pips beneath player
	if charge_ability != null:
		for i in range(charge_ability.max_charges):
			var pip_x := (float(i) - float(charge_ability.max_charges - 1) * 0.5) * 14.0
			var filled := i < charge_ability.current_charges
			var col := Color(0.28, 0.94, 1.0) if filled else Color(0.24, 0.30, 0.42, 0.65)
			var pts := PackedVector2Array([
				Vector2(pip_x, 28.0), Vector2(pip_x + 4.5, 32.5),
				Vector2(pip_x, 37.0), Vector2(pip_x - 4.5, 32.5),
			])
			draw_colored_polygon(pts, col)
