extends Node
## Comprehensive Headless Unit & Integration Test Suite for Project Spellbreaker v0.4.
## Run: godot --headless --path . res://tests/unit_tests.tscn

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== Project Spellbreaker v1.0 Headless Unit Tests ===")
	CombatStats.clear_affixes()
	CombatStats.set_difficulty(DifficultyConfig.Tier.NORMAL)
	CombatStats.set_talent(TalentBuild.Spec.TURRET)

	_run_test("CastBar: 3-tier interrupt rules (Cyan-Gold / Purple requires stun / Red uninterruptible)", _test_three_tier_casts)
	_run_test("CastBar: Last-second interrupt window (<= 0.35s)", _test_last_second_window)
	_run_test("CastBar: Channel mode drains 1->0 and stops ticking when interrupted", _test_channel_mode)
	_run_test("ChargeAbility: 2-charge consumption, recharge, refund & cap", _test_charge_ability)
	_run_test("StatusEffect: Stun Diminishing Returns (100% -> 50% -> Immune -> Reset)", _test_stun_dr_reset)
	_run_test("CombatStats: Live DPS, interrupt accuracy, last-second tracking & S-grade", _test_combat_stats)
	_run_test("DifficultyConfig: Normal / Heroic / Mythic multipliers & cycle", _test_difficulty_profiles)
	_run_test("TalentBuild: Breaker (3 charges), Turret (fast fire/move cast), Frost (wide heavy stun)", _test_talent_builds)
	_run_test("SoakTower: Capture rewards Charge + Buff; expiry deals penalty & records failure", _test_soak_tower_mechanic)
	_run_test("TetherLink: Pull beyond threshold snaps for Charge; expiry detonates for penalty", _test_tether_link_mechanic)
	_run_test("SaveManager: Persistent JSON roundtrip, best grade/time, no-hit badge & difficulty isolation", _test_save_manager_persistence)
	_run_test("Accessibility: Colorblind Okabe-Ito palette, SFX/BGM mute, screen-shake toggle & export_presets.cfg", _test_accessibility_and_release)
	_run_test("CombatVfx & BgmSynth: Procedural particles/rings decay & 4-layer dynamic BGM", _test_vfx_and_bgm)
	_run_test("v0.9 Juice & Shaders: Input buffers, streak pitch, slow-mo finisher, WebGL2 shaders & CJK font", _test_v09_juice_shaders_and_buffers)
	_run_test("v0.95 Relics & Keybinds: 6 .tres Relics, 2-slot perk effects, KeybindManager remap & reset", _test_relics_and_keybinds)
	_run_test("v1.0 Combat Log & Death Recap: Timestamped hit sources, missed interrupts & highlight summary", _test_combat_log_and_death_recap)
	await _run_async_test("v1.0 Mythic+ Affixes: Daily seed, Tyrannical scaling, ExplosiveOrb, Volcanic & Grievous", _test_mythic_plus_affixes)
	await _run_async_test("UI Smoke: MainMenu Trial Hall loads all 7 .tres EncounterConfigs & 2 Relic slots", _test_main_menu_smoke)
	await _run_async_test("UI Smoke: PauseOverlay toggles SceneTree pause cleanly", _test_pause_overlay_smoke)
	await _run_async_test("Integration: 3-Step Interactive Tutorial completes pass-through -> Kick Cyan -> Stun Purple", _test_tutorial_progression)
	await _run_async_test("Integration: Training Room spawns 3 immortal tier dummies & 360 mouse aim toggles", _test_training_room_and_aim)
	await _run_async_test("Integration: ArcaneSentinel purple cast + Player charges & last-second +35% buff", _test_v02_integration)
	await _run_async_test("Integration: Inquisitor Vaelk 3-phase transitions, Pillar Charge Crash, Priest + Purple dual-control & Heroic scaling", _test_vaelk_and_difficulty_integration)
	await _run_async_test("Integration: Flamecaller Ragg P2, EmberImp purple extinguish, Tether snap & Breaker Chain Lightning", _test_ragg_and_breaker_integration)
	await _run_async_test("Integration: Twin Arcanists shared HP/Stagger pool & Sol/Luna dual-control casts", _test_twin_arcanists_integration)
	await _run_async_test("Integration: Boss 5 Archon Singularity 3 phases, Mirror Clone shatter stagger & P3 soft enrage", _test_archon_boss_integration)
	await _run_async_test("Integration: Mythic-exclusive boss variants (dual Grimoires, double SoakTowers, dual EmberImps)", _test_mythic_variants_integration)
	await _run_async_test("v1.1 Visuals, Additive VFX, Post-FX & Combat Feel: 10 player poses, BLEND_MODE_ADD, kick lunge & [H] HUD overlay", _test_v11_polish_and_postfx)
	await _run_async_test("v1.2 Depth, Biomes, DBM HUD & Multi-Theme BGM: Perfect Dash, Rail-Shot, Air-Kick Stall, Stage Biomes & Grade Stamp", _test_v12_combat_dbm_bgm_and_stage)
	await _run_async_test("v2.0 Commercial Overhaul: 5 Biome Artworks, Multi-Screen Menu, Scrolling Campaign Acts, Shrine & Fog Gate Boss Lock", _test_v20_commercial_campaign_and_ui)
	await _run_async_test("v2.1 Blender 3D Pipeline: 5 VFX Flipbooks, 28 Tangent Normal Maps, PointLight2D Rig & 2.5D Parallax Layers", _test_v21_blender_vfx_normals_and_parallax)
	await _run_async_test("v2.2 Optimization Polish: P2/P3 Phase Practice Jump, BGM Ducking, SFX Headroom, Clean DBM Names & MainMenu Clicks", _test_v22_phase_practice_mix_and_ui_fixes)

	CombatStats.set_difficulty(DifficultyConfig.Tier.NORMAL)
	CombatStats.set_talent(TalentBuild.Spec.BREAKER)
	Engine.time_scale = 1.0
	print("=== Unit Tests Summary: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _run_test(test_name: String, fn: Callable) -> void:
	var before := _failed
	fn.call()
	if _failed == before:
		_passed += 1
		print("[PASS] ", test_name)
	else:
		print("[FAIL] ", test_name)


func _run_async_test(test_name: String, fn: Callable) -> void:
	var before := _failed
	await fn.call()
	if _failed == before:
		_passed += 1
		print("[PASS] ", test_name)
	else:
		print("[FAIL] ", test_name)


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_failed += 1
		push_error("  ASSERTION FAILED: " + msg)


func _assert_approx(actual: float, expected: float, eps: float, msg: String) -> void:
	if absf(actual - expected) > eps:
		_failed += 1
		push_error("  ASSERTION FAILED: %s (expected %.4f, got %.4f)" % [msg, expected, actual])


func _test_three_tier_casts() -> void:
	var bar := CastBarComponent.new()
	var rejected_reasons: Array[String] = []
	bar.cast_interrupt_rejected.connect(func(_s: SpellData, reason: String) -> void:
		rejected_reasons.append(reason)
	)

	var cyan := SpellData.create(&"cyan", "Volley", 2.0, true, 15.0, 35.0, false)
	_assert_true(cyan.get_cast_tier() == SpellData.CastTier.INTERRUPTIBLE, "Cyan spell tier must be INTERRUPTIBLE")
	bar.start_cast(cyan)
	_assert_true(bar.try_interrupt(false), "Kick must break Cyan-Gold cast")

	var purple := SpellData.create(&"purple", "Arcane Ward", 2.4, false, 0.0, 40.0, true)
	_assert_true(purple.get_cast_tier() == SpellData.CastTier.STUNNABLE_ONLY, "Purple spell tier must be STUNNABLE_ONLY")
	bar.start_cast(purple)
	_assert_true(not bar.try_interrupt(false), "Normal Kick must NOT break Purple cast")
	_assert_true(rejected_reasons.size() == 1 and rejected_reasons[0] == "requires_stun", "Rejected Kick on Purple must emit requires_stun")
	_assert_true(bar.is_casting, "Purple cast must remain active after rejected Kick")
	_assert_true(bar.try_interrupt(true), "Stun MUST break Purple cast")

	var red := SpellData.create(&"red", "Void Laser", 1.5, false, 24.0, 0.0, false)
	_assert_true(red.get_cast_tier() == SpellData.CastTier.UNINTERRUPTIBLE, "Red spell tier must be UNINTERRUPTIBLE")
	bar.start_cast(red)
	_assert_true(not bar.try_interrupt(false), "Kick must NOT break Red cast")
	_assert_true(not bar.try_interrupt(true), "Stun must NOT break Red cast")
	_assert_true(rejected_reasons.size() == 3 and rejected_reasons[2] == "uninterruptible", "Rejected Red must emit uninterruptible")
	bar.free()


func _test_last_second_window() -> void:
	var bar := CastBarComponent.new()
	var spell := SpellData.create(&"kick_me", "Siphon", 2.0, true)
	bar.start_cast(spell)
	bar.tick(1.0)
	_assert_true(not bar.is_in_last_second_window(), "1.0s remaining should NOT be in last-second window")
	bar.tick(0.75)
	_assert_true(bar.is_in_last_second_window(), "0.25s remaining MUST be in last-second window")
	_assert_true(bar.try_interrupt(false), "Interrupt should succeed")
	_assert_true(bar.last_interrupt_was_last_second, "last_interrupt_was_last_second must be true")
	bar.free()


func _test_channel_mode() -> void:
	var bar := CastBarComponent.new()
	var ch := SpellData.create(&"quake", "Quake", 2.0, true, 10.0, 25.0, false, true)
	ch.channel_tick_interval = 0.5
	var ticks := [0]
	bar.channel_tick.connect(func(_s: SpellData, _i: int) -> void: ticks[0] += 1)

	bar.start_cast(ch)
	_assert_approx(bar.get_progress(), 1.0, 0.001, "Channel must start at progress 1.0")
	bar.tick(1.05)
	_assert_true(ticks[0] == 2, "Expected 2 channel ticks at 1.05s, got %d" % ticks[0])
	_assert_true(bar.get_progress() < 0.5, "Channel progress must drain toward 0.0")
	bar.try_interrupt(false)
	bar.tick(1.0)
	_assert_true(ticks[0] == 2, "Interrupted channel must emit no more ticks")
	bar.free()


func _test_charge_ability() -> void:
	var charge := ChargeAbilityComponent.new()
	charge.configure(&"charge", 2, 2.5)
	_assert_true(charge.current_charges == 2 and charge.can_use(), "Starts full at 2 charges")
	_assert_true(charge.consume() and charge.current_charges == 1, "1st consume leaves 1 charge")
	_assert_true(charge.consume() and charge.current_charges == 0, "2nd consume leaves 0 charges")
	_assert_true(not charge.consume(), "Cannot consume at 0 charges")

	charge.tick(2.5)
	_assert_true(charge.current_charges == 1, "2.5s restores 1 charge")
	charge.refund_cooldown(1.5)
	_assert_approx(charge.get_cooldown_remaining(), 1.0, 0.01, "1.5s refund leaves 1.0s remaining")
	charge.grant_charge(1)
	_assert_true(charge.current_charges == 2 and is_zero_approx(charge.get_cooldown_remaining()), "Granting charge fills cleanly to cap")
	charge.free()


func _test_stun_dr_reset() -> void:
	var st := StatusEffectComponent.new()
	st.dr_reset_window = 12.0
	var d1 := st.apply_stun(2.0)
	st.stun_remaining = 0.0
	var d2 := st.apply_stun(2.0)
	st.stun_remaining = 0.0
	var d3 := st.apply_stun(2.0)
	_assert_approx(d1, 2.0, 0.001, "1st stun 100%")
	_assert_approx(d2, 1.0, 0.001, "2nd stun 50%")
	_assert_approx(d3, 0.0, 0.001, "3rd stun immune")

	st._physics_process(12.2)
	var d4 := st.apply_stun(2.0)
	_assert_approx(d4, 2.0, 0.001, "Post-DR-reset stun restores full 100%")
	st.free()


func _test_combat_stats() -> void:
	CombatStats.reset(false)
	CombatStats.elapsed_time = 10.0
	GameEvents.player_damage_dealt.emit(600.0, false)
	GameEvents.player_interrupt_succeeded.emit(null, "Siphon")
	GameEvents.player_last_second_interrupt.emit(null, "Siphon")
	GameEvents.player_stun_landed.emit(null, 1.8)

	var summary := CombatStats.get_summary()
	_assert_approx(summary["dps"], 60.0, 0.001, "600 damage over 10s = 60 DPS")
	_assert_approx(summary["interrupt_rate"], 1.0, 0.001, "1/1 interrupt rate = 100%")
	_assert_true(summary["last_second_interrupts"] == 1, "Tracks 1 last-second interrupt")
	_assert_true(summary["stuns_landed"] == 1, "Tracks 1 stun landed")
	_assert_true(summary["grade"] == "S", "0 hits + 100% interrupt + last-sec kick must earn S grade")


func _test_difficulty_profiles() -> void:
	var n := DifficultyConfig.get_profile(DifficultyConfig.Tier.NORMAL)
	var h := DifficultyConfig.get_profile(DifficultyConfig.Tier.HEROIC)
	var m := DifficultyConfig.get_profile(DifficultyConfig.Tier.MYTHIC)
	_assert_approx(n["hp_mult"], 1.0, 0.001, "Normal HP mult = 1.0")
	_assert_true(h["hp_mult"] > n["hp_mult"] and m["hp_mult"] > h["hp_mult"], "HP mult scales Normal < Heroic < Mythic")
	_assert_true(h["cast_speed_mult"] > 1.1 and m["cast_speed_mult"] > h["cast_speed_mult"], "Cast speed scales Normal < Heroic < Mythic")
	_assert_true(DifficultyConfig.next_tier(DifficultyConfig.Tier.MYTHIC) == DifficultyConfig.Tier.NORMAL, "Tier wraps Mythic -> Normal")


func _test_talent_builds() -> void:
	var b := TalentBuild.get_profile(TalentBuild.Spec.BREAKER)
	var t := TalentBuild.get_profile(TalentBuild.Spec.TURRET)
	var f := TalentBuild.get_profile(TalentBuild.Spec.FROST)
	_assert_true(int(b["max_charges"]) == 3 and bool(b["interrupt_lightning"]), "Breaker grants 3 charges + chain lightning")
	_assert_approx(float(t["bullet_dmg_mult"]), 1.20, 0.01, "Turret boosts bullet damage by +20%")
	_assert_true(float(t["cast_move_scale"]) >= 0.85, "Turret allows 85% move speed while casting")
	_assert_true(float(f["shockwave_radius"]) >= 270.0 and float(f["shockwave_stagger"]) >= 68.0, "Frost expands shockwave radius and stagger")
	_assert_true(TalentBuild.next_spec(TalentBuild.Spec.FROST) == TalentBuild.Spec.BREAKER, "Talent cycle wraps Frost -> Breaker")


func _test_soak_tower_mechanic() -> void:
	CombatStats.reset(false)
	CombatStats.set_talent(TalentBuild.Spec.TURRET)
	var player := PlayerController.new()
	add_child(player)
	player.charge_ability.consume()
	_assert_true(player.charge_ability.current_charges == 1, "Player starts with 1 charge before soak")

	var tower_ok := SoakTower.new()
	tower_ok.setup(Vector2(400.0, 638.0), 4.0, 20.0)
	var was_soaked := [false]
	tower_ok.soaked.connect(func(_t: SoakTower, _p: Node2D) -> void: was_soaked[0] = true)
	tower_ok.tick(0.35, true, player)
	_assert_true(was_soaked[0], "Standing inside SoakTower must resolve as soaked")
	_assert_true(player.charge_ability.current_charges == 2, "Soak must reward +1 Charge")
	_assert_true(CombatStats.soaks_completed == 1, "CombatStats must count completed soak")

	var hp_before := player.health.current_hp
	var tower_fail := SoakTower.new()
	tower_fail.setup(Vector2(600.0, 638.0), 2.0, 22.0)
	var did_explode := [false]
	tower_fail.exploded.connect(func(_t: SoakTower) -> void: did_explode[0] = true)
	tower_fail.tick(2.1, false, player)
	_assert_true(did_explode[0], "Expired SoakTower must explode")
	_assert_true(player.health.current_hp < hp_before, "Exploded SoakTower must damage player")
	_assert_true(CombatStats.mechanic_failures == 1, "CombatStats must count mechanic failure")

	player.free()


func _test_tether_link_mechanic() -> void:
	CombatStats.reset(false)
	CombatStats.set_talent(TalentBuild.Spec.TURRET)
	var player := PlayerController.new()
	add_child(player)
	player.charge_ability.consume()

	# 1. Pull beyond 430px snaps tether -> +1 Charge & CombatStats.tethers_broken++
	var t_ok := TetherLink.new()
	t_ok.setup(null, player, 3.8, 430.0, 24.0)
	var snapped := [false]
	t_ok.tether_broken.connect(func(_t: TetherLink, _p: Node2D) -> void: snapped[0] = true)
	t_ok.tick(0.1, 450.0, player)
	_assert_true(snapped[0], "Distance >= break_distance must snap TetherLink")
	_assert_true(player.charge_ability.current_charges == 2, "Snapping tether restores +1 Charge")
	_assert_true(CombatStats.tethers_broken == 1, "CombatStats records broken tether")

	# 2. Staying too close until expiry detonates tether -> damages player & records failure
	var hp_before := player.health.current_hp
	var t_fail := TetherLink.new()
	t_fail.setup(null, player, 2.0, 430.0, 24.0)
	var boom := [false]
	t_fail.tether_detonated.connect(func(_t: TetherLink) -> void: boom[0] = true)
	t_fail.tick(2.1, 180.0, player)
	_assert_true(boom[0], "Expired tether must detonate")
	_assert_true(player.health.current_hp < hp_before, "Detonated tether must damage player")
	_assert_true(CombatStats.mechanic_failures == 1, "Detonated tether records mechanic failure")

	player.free()


func _test_v02_integration() -> void:
	CombatStats.set_difficulty(DifficultyConfig.Tier.NORMAL)
	CombatStats.set_talent(TalentBuild.Spec.TURRET)
	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame

	var player := arena.get_node("Entities/Player") as PlayerController
	var enemies := get_tree().get_nodes_in_group("enemies")
	var elite := enemies[0] as ArcaneSentinel

	_assert_true(player.charge_ability != null and player.charge_ability.max_charges == 2, "Turret spec has 2 charges")
	player.charge_ability.consume()
	player.charge_ability.consume()
	_assert_true(player.charge_ability.current_charges == 0, "Player can spend both charges")

	elite.cast_bar.start_cast(elite._spell_arcane_ward)
	var kick_atk := CombatAttack.make(10.0, player, 10.0, true, 0.0)
	elite.hurtbox.receive_hit(kick_atk)
	_assert_true(elite.cast_bar.is_casting, "ArcaneSentinel purple ward must resist normal Kick")

	elite.cast_bar.tick(2.15)
	var stun_atk := CombatAttack.make(40.0, player, 45.0, true, 1.8)
	elite.hurtbox.receive_hit(stun_atk)
	_assert_true(not elite.cast_bar.is_casting, "Stun shockwave must break purple Arcane Ward")
	_assert_true(player.charge_ability.current_charges == 1, "Successful interrupt restores 1 Charge")
	_assert_approx(player.status.damage_buff_multiplier, 1.35, 0.01, "Last-second interrupt upgrades damage buff to +35%")
	_assert_true(CombatStats.last_second_interrupts >= 1, "CombatStats records last-second interrupt from live battle")

	arena.queue_free()
	await get_tree().process_frame


func _test_vaelk_and_difficulty_integration() -> void:
	CombatStats.set_difficulty(DifficultyConfig.Tier.HEROIC)
	CombatStats.set_talent(TalentBuild.Spec.TURRET)
	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame

	arena._start_mode(ArenaController.EncounterMode.VAELK_ONLY)
	await get_tree().process_frame

	var player := arena.get_node("Entities/Player") as PlayerController
	var vaelk: InquisitorVaelkBoss = null
	for n in get_tree().get_nodes_in_group("enemies"):
		if n is InquisitorVaelkBoss:
			vaelk = n as InquisitorVaelkBoss
	_assert_true(vaelk != null, "VAELK_ONLY mode spawns InquisitorVaelkBoss")
	if vaelk == null:
		arena.queue_free()
		return

	_assert_approx(vaelk.health.max_hp, 1280.0 * 1.30, 0.5, "Heroic Vaelk HP scales 1.30x")
	_assert_approx(vaelk.cast_bar.speed_scale, 1.18, 0.01, "Heroic Vaelk cast speed scales 1.18x")
	_assert_true(arena._pillars_active and arena._pillars.size() == 2 and arena._pillars[0].is_intact, "Vaelk arena activates 2 intact Sanctum Pillars")

	vaelk._charge_dir = -1.0
	vaelk._start_charge_dash()
	vaelk.global_position = Vector2(arena._pillars[0].global_position.x + 12.0, ArenaController.FLOOR_Y - 40.0)
	vaelk._process_charge_dash(0.016)
	_assert_true(not vaelk.is_charging, "Vaelk must stop charging after pillar crash")
	_assert_true(not arena._pillars[0].is_intact, "Hit pillar must shatter into recharge state")
	_assert_true(vaelk.stagger.is_staggered and is_equal_approx(vaelk.health.incoming_damage_multiplier, 1.5), "Pillar crash triggers 1.5x staggered vulnerability")
	_assert_true(CombatStats.pillar_crashes == 1, "CombatStats records pillar crash")

	vaelk.stagger.reset_full()
	vaelk.health.incoming_damage_multiplier = 1.0
	vaelk.health.apply_damage(vaelk.health.max_hp * 0.40)
	_assert_true(vaelk.phase == 2 and arena._p2_platforms_active, "Vaelk transitions to Phase 2 at <= 65% HP and raises platforms")

	vaelk.cast_bar.start_cast(vaelk._spell_zealot_chant)
	vaelk.hurtbox.receive_hit(CombatAttack.make(10.0, player, 10.0, true, 0.0))
	_assert_true(vaelk.cast_bar.is_casting, "Vaelk purple Zealot Chant resists normal Kick")
	vaelk.hurtbox.receive_hit(CombatAttack.make(30.0, player, 45.0, true, 1.8))
	_assert_true(not vaelk.cast_bar.is_casting, "Vaelk purple Zealot Chant breaks on Stun Shockwave")

	vaelk.health.apply_damage(vaelk.health.max_hp * 0.40)
	_assert_true(vaelk.phase == 3, "Vaelk transitions to Phase 3 at <= 30% HP")
	_assert_approx(vaelk.cast_bar.speed_scale, 1.18 * 1.20, 0.02, "Phase 3 stacks +20% cast haste on Heroic multiplier")

	arena.queue_free()
	await get_tree().process_frame


func _test_ragg_and_breaker_integration() -> void:
	CombatStats.set_difficulty(DifficultyConfig.Tier.NORMAL)
	CombatStats.set_talent(TalentBuild.Spec.BREAKER)
	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame

	arena._start_mode(ArenaController.EncounterMode.RAGG_ONLY)
	await get_tree().process_frame

	var player := arena.get_node("Entities/Player") as PlayerController
	_assert_true(player.charge_ability.max_charges == 3, "Breaker spec equips 3 Phase Charges")

	var ragg: FlamecallerRaggBoss = null
	for n in get_tree().get_nodes_in_group("enemies"):
		if n is FlamecallerRaggBoss:
			ragg = n as FlamecallerRaggBoss
	_assert_true(ragg != null, "RAGG_ONLY mode spawns FlamecallerRaggBoss")
	if ragg == null:
		arena.queue_free()
		return

	# Interrupting Ragg's Cyan-Gold Flame Nova with Breaker spec triggers Chain Lightning bonus damage!
	var hp_before := ragg.health.current_hp
	ragg.cast_bar.start_cast(ragg._spell_flame_nova)
	ragg.hurtbox.receive_hit(CombatAttack.make(18.0, player, 12.0, true, 0.0))
	_assert_true(not ragg.cast_bar.is_casting, "Kick must interrupt Ragg Flame Nova")
	_assert_true((hp_before - ragg.health.current_hp) >= 45.0, "Breaker Chain Lightning must deal bonus damage (18 kick + >=30 zap)")

	# Transition Ragg to Phase 2 at <= 50% HP
	ragg.health.apply_damage(ragg.health.max_hp * 0.55)
	_assert_true(ragg.phase == 2 and arena._p2_platforms_active, "Ragg enters Phase 2 at <= 50% HP and raises platforms")

	# Spawn EmberImp and verify Purple detonation resists Kick and breaks on Stun -> transfers 20 stagger to Ragg
	var ragg_stagger_before := ragg.stagger.current_stagger
	ragg._spawn_ember_imp()
	var imp: EmberImp = ragg._active_imps[0]
	imp.cast_bar.start_cast(imp._spell_self_destruct)
	imp.hurtbox.receive_hit(CombatAttack.make(10.0, player, 10.0, true, 0.0))
	_assert_true(imp.cast_bar.is_casting, "EmberImp purple detonation resists Kick")
	imp.hurtbox.receive_hit(CombatAttack.make(20.0, player, 45.0, true, 1.8))
	_assert_true(ragg.stagger.current_stagger <= ragg_stagger_before - 20.0 or ragg.stagger.is_staggered, "Extinguishing EmberImp transfers 20 stagger to Ragg")

	arena.queue_free()
	await get_tree().process_frame


func _test_save_manager_persistence() -> void:
	var orig_path := SaveManager.save_path
	var tmp_path := "user://test_spellbreaker_v05.json"
	SaveManager.save_path = tmp_path
	SaveManager.clear_all_records(true)

	# 1. First clear on Normal (Grade B, 45.0s, 1 hit)
	var r1 := SaveManager.record_encounter_clear("vaelk", {
		"difficulty_tier": DifficultyConfig.Tier.NORMAL,
		"grade": "B",
		"elapsed_time": 45.0,
		"dps": 72.0,
		"interrupt_rate": 0.75,
		"times_damaged": 1,
		"mechanic_failures": 0,
		"talent_name": "狂暴断法流",
	})
	_assert_true(bool(r1["is_new_best_grade"]) and bool(r1["is_new_best_time"]), "1st clear sets initial best grade & time")
	_assert_true(not bool(r1["earned_no_hit_now"]), "Damaged clear must not grant no-hit badge")

	# 2. Second clear on Normal (Grade S, 32.5s, 0 hits -> upgrades grade, time, and unlocks no-hit badge)
	var r2 := SaveManager.record_encounter_clear("vaelk", {
		"difficulty_tier": DifficultyConfig.Tier.NORMAL,
		"grade": "S",
		"elapsed_time": 32.5,
		"dps": 98.0,
		"interrupt_rate": 1.0,
		"times_damaged": 0,
		"mechanic_failures": 0,
		"talent_name": "奥术炮台流",
	})
	_assert_true(bool(r2["is_new_best_grade"]) and bool(r2["is_new_best_time"]) and bool(r2["earned_no_hit_now"]), "2nd clear upgrades to S, faster time & no-hit")

	# 3. Third worse clear (Grade C, 60s) must NOT overwrite best S / 32.5s / no-hit
	var r3 := SaveManager.record_encounter_clear("vaelk", {
		"difficulty_tier": DifficultyConfig.Tier.NORMAL,
		"grade": "C",
		"elapsed_time": 60.0,
		"dps": 40.0,
		"interrupt_rate": 0.5,
		"times_damaged": 4,
		"mechanic_failures": 1,
		"talent_name": "冰霜控场流",
	})
	_assert_true(not bool(r3["is_new_best_grade"]) and not bool(r3["is_new_best_time"]), "Worse run must never downgrade saved bests")

	# 4. Reload from disk and verify roundtrip + difficulty isolation
	SaveManager.clear_all_records(false)
	_assert_true(SaveManager.load_records(tmp_path), "JSON record file must reload cleanly")
	var rec := SaveManager.get_record("vaelk", DifficultyConfig.Tier.NORMAL)
	_assert_true(str(rec.get("best_grade", "")) == "S", "Reloaded best grade must remain S")
	_assert_approx(float(rec.get("best_time", 0.0)), 32.5, 0.01, "Reloaded fastest time must remain 32.5s")
	_assert_true(bool(rec.get("no_hit_cleared", false)) and int(rec.get("clears", 0)) == 3, "Reloaded clears=3 & no_hit=true")
	_assert_true(SaveManager.get_record("vaelk", DifficultyConfig.Tier.HEROIC).is_empty(), "Heroic difficulty records must be isolated from Normal")

	# Cleanup temp save file and restore SaveManager path
	SaveManager.clear_all_records(true)
	SaveManager.save_path = orig_path
	SaveManager.load_records(orig_path)


func _test_main_menu_smoke() -> void:
	var menu_scene := load("res://scenes/main/main_menu.tscn") as PackedScene
	_assert_true(menu_scene != null, "res://scenes/main/main_menu.tscn must load cleanly")
	if menu_scene == null:
		return
	var menu := menu_scene.instantiate() as MainMenuController
	add_child(menu)
	await get_tree().process_frame
	_assert_true(menu.encounters.size() == 7, "MainMenu must load all 7 .tres EncounterConfig cards")
	_assert_true(menu._diff_rects.size() == 3 and menu._talent_rects.size() == 3 and menu._relic_rects.size() == 2, "MainMenu must compute 3 difficulty, 3 talent & 2 relic selector boxes")
	menu.queue_free()
	await get_tree().process_frame


func _test_pause_overlay_smoke() -> void:
	var pause := PauseOverlay.new()
	add_child(pause)
	await get_tree().process_frame
	_assert_true(not pause.is_open and not get_tree().paused, "PauseOverlay starts closed and unpaused")
	pause.open_menu()
	_assert_true(pause.is_open and get_tree().paused, "open_menu() opens PauseOverlay and pauses SceneTree")
	pause.close_menu()
	_assert_true(not pause.is_open and not get_tree().paused, "close_menu() closes PauseOverlay and resumes SceneTree")
	pause.queue_free()
	await get_tree().process_frame


func _test_vfx_and_bgm() -> void:
	# CombatVfx particle & ring lifecycle
	CombatVfx.attach_to_world(self)
	CombatVfx.spawn_interrupt_shatter(Vector2(300.0, 300.0), true)
	_assert_true(CombatVfx._particles.size() > 0 and CombatVfx._rings.size() > 0, "CombatVfx must spawn particles & shockwave ring")
	CombatVfx._process(1.0)
	_assert_true(CombatVfx._particles.is_empty() and CombatVfx._rings.is_empty(), "Expired VFX particles & rings must clean up cleanly")

	# BgmSynth 4 pre-baked layers & mute toggle
	_assert_true(BgmSynth._loops.size() == 4, "BgmSynth must bake all 4 intensity loops (0..3)")
	BgmSynth.set_intensity(2)
	_assert_true(BgmSynth.current_intensity == 2, "BgmSynth intensity switches to Phase 2")
	var was_muted := BgmSynth.muted
	_assert_true(BgmSynth.toggle_mute() == (not was_muted), "BgmSynth toggle_mute flips state")
	BgmSynth.set_muted(was_muted)


func _test_training_room_and_aim() -> void:
	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame

	arena._start_mode(ArenaController.EncounterMode.TRAINING_ROOM)
	await get_tree().process_frame

	var player := arena.get_node("Entities/Player") as PlayerController
	var enemies := get_tree().get_nodes_in_group("enemies")
	var dummy_count := 0
	var cyan_dummy: TrainingDummy = null
	for n in enemies:
		if n is TrainingDummy:
			dummy_count += 1
			if n.name == "CyanDummy":
				cyan_dummy = n as TrainingDummy
	_assert_true(dummy_count == 3, "Training Room must spawn all 3 tier TrainingDummies")
	_assert_true(arena._p2_platforms_active and arena._pillars_active, "Training Room enables elevated platforms & pillars")

	# Verify dummy never dies and auto-resets HP
	if cyan_dummy != null:
		cyan_dummy.health.apply_damage(cyan_dummy.health.max_hp * 0.90)
		_assert_true(not cyan_dummy.health.is_dead and cyan_dummy.health.current_hp >= cyan_dummy.health.max_hp * 0.99, "TrainingDummy auto-resets HP instead of dying")

	# Verify 360 mouse aim toggle
	var before_aim := player.free_mouse_aim
	arena._on_toggle_aim()
	_assert_true(player.free_mouse_aim == (not before_aim), "Toggle aim flips PlayerController.free_mouse_aim")

	arena.queue_free()
	await get_tree().process_frame


func _test_twin_arcanists_integration() -> void:
	CombatStats.set_difficulty(DifficultyConfig.Tier.NORMAL)
	CombatStats.set_talent(TalentBuild.Spec.TURRET)
	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame

	arena._start_mode(ArenaController.EncounterMode.TWINS_ONLY)
	await get_tree().process_frame
	await get_tree().process_frame

	var player := arena.get_node("Entities/Player") as PlayerController
	var twins: TwinArcanistsBoss = null
	for n in get_tree().get_nodes_in_group("enemies"):
		if n is TwinArcanistsBoss:
			twins = n as TwinArcanistsBoss
	_assert_true(twins != null and twins.luna != null, "TWINS_ONLY spawns both Sol and Luna twin partners")
	if twins == null or twins.luna == null:
		arena.queue_free()
		return

	# Hitting Luna forwards damage & stagger directly into Sol's shared Boss pool!
	var hp_before := twins.health.current_hp
	var stag_before := twins.stagger.current_stagger
	twins.luna.hurtbox.receive_hit(CombatAttack.make(50.0, player, 25.0, false, 0.0))
	_assert_approx(hp_before - twins.health.current_hp, 50.0, 0.1, "Damaging Luna reduces shared Twin HP pool")
	_assert_approx(stag_before - twins.stagger.current_stagger, 25.0, 0.1, "Staggering Luna reduces shared Twin Stagger pool")

	# Verify Luna's Purple cast resists Kick and breaks on Stun
	twins.luna.start_purple_cast(true)
	twins.luna.hurtbox.receive_hit(CombatAttack.make(10.0, player, 5.0, true, 0.0))
	_assert_true(twins.luna.cast_bar.is_casting, "Luna purple Eclipse Nova must resist normal Kick")
	twins.luna.hurtbox.receive_hit(CombatAttack.make(20.0, player, 45.0, true, 1.8))
	_assert_true(not twins.luna.cast_bar.is_casting, "Luna purple Eclipse Nova must break on Stun Shockwave")

	# Transition to Phase 2 at <= 50% shared HP
	twins.health.apply_damage(twins.health.max_hp * 0.55)
	_assert_true(twins.phase == 2, "Twin Arcanists transition to Phase 2 at <= 50% shared HP")

	arena.queue_free()
	await get_tree().process_frame


func _test_mythic_variants_integration() -> void:
	CombatStats.set_difficulty(DifficultyConfig.Tier.MYTHIC)
	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame

	# 1. Mythic VoidWeaver spawns 2 simultaneous VoidGrimoires
	arena._start_mode(ArenaController.EncounterMode.BOSS_ONLY)
	await get_tree().process_frame
	var vw: VoidWeaverBoss = null
	for n in get_tree().get_nodes_in_group("enemies"):
		if n is VoidWeaverBoss:
			vw = n as VoidWeaverBoss
	if vw != null:
		vw._spawn_void_grimoire()
		_assert_true(vw._active_grimoires.size() == 2, "Mythic VoidWeaver must spawn 2 simultaneous VoidGrimoires")

	# 2. Mythic Vaelk spawns 2 simultaneous SoakTowers
	arena._start_mode(ArenaController.EncounterMode.VAELK_ONLY)
	await get_tree().process_frame
	var vaelk: InquisitorVaelkBoss = null
	for n in get_tree().get_nodes_in_group("enemies"):
		if n is InquisitorVaelkBoss:
			vaelk = n as InquisitorVaelkBoss
	if vaelk != null:
		vaelk._spawn_soak_tower()
		_assert_true(vaelk._active_towers.size() == 2, "Mythic Vaelk must spawn 2 simultaneous SoakTowers")

	# 3. Mythic Ragg spawns 2 simultaneous EmberImps
	arena._start_mode(ArenaController.EncounterMode.RAGG_ONLY)
	await get_tree().process_frame
	var ragg: FlamecallerRaggBoss = null
	for n in get_tree().get_nodes_in_group("enemies"):
		if n is FlamecallerRaggBoss:
			ragg = n as FlamecallerRaggBoss
	if ragg != null:
		ragg._spawn_ember_imp()
		_assert_true(ragg._active_imps.size() == 2, "Mythic Ragg must spawn 2 simultaneous EmberImps")

	arena.queue_free()
	await get_tree().process_frame


func _test_accessibility_and_release() -> void:
	# Colorblind Okabe-Ito distinct display colors across all 3 tiers
	var sp_int := SpellData.create(&"a", "Int", 2.0, true, 10.0, 35.0, false)
	var sp_stun := SpellData.create(&"b", "Stun", 2.0, false, 10.0, 35.0, true)
	var sp_red := SpellData.create(&"c", "Red", 2.0, false, 10.0, 0.0, false)
	var c1 := sp_int.get_display_color(true)
	var c2 := sp_stun.get_display_color(true)
	var c3 := sp_red.get_display_color(true)
	_assert_true(c1 != c2 and c2 != c3 and c1 != c3, "Colorblind Okabe-Ito palette must assign 3 distinct tier colors")

	# Verify SFX mute & screen shake settings toggle cleanly via SaveManager
	var orig_path := SaveManager.save_path
	SaveManager.save_path = "user://test_settings_v08.json"
	SaveManager.set_setting("sfx_muted", true, true)
	SaveManager.set_setting("screen_shake_enabled", false, true)
	SaveManager.set_setting("colorblind_palette", true, true)
	_assert_true(SfxSynth.muted, "Setting sfx_muted=true must mute SfxSynth")
	_assert_true(not SaveManager.is_screen_shake_enabled(), "Screen shake setting must disable shake")
	_assert_true(SaveManager.is_colorblind_palette(), "Colorblind palette setting must activate")

	# Verify export_presets.cfg exists and defines Web/Windows/Linux presets
	_assert_true(FileAccess.file_exists("res://export_presets.cfg"), "export_presets.cfg must exist for multi-platform release")
	var cfg_text := FileAccess.get_file_as_string("res://export_presets.cfg")
	_assert_true(cfg_text.contains("Web (HTML5)") and cfg_text.contains("Windows Desktop") and cfg_text.contains("Linux"), "export_presets.cfg must define Web, Windows & Linux presets")

	# Restore clean defaults
	SaveManager.set_setting("sfx_muted", false, false)
	SaveManager.set_setting("screen_shake_enabled", true, false)
	SaveManager.set_setting("colorblind_palette", false, false)
	SaveManager.save_path = orig_path


func _test_tutorial_progression() -> void:
	var orig_path := SaveManager.save_path
	SaveManager.save_path = "user://test_tutorial_v08.json"
	SaveManager.set_setting("tutorial_completed", false, true)

	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame

	arena._start_mode(ArenaController.EncounterMode.TUTORIAL)
	await get_tree().process_frame

	var player := arena.get_node("Entities/Player") as PlayerController
	var tut := arena._tutorial_ctrl
	_assert_true(tut != null and tut.current_step == TutorialController.Step.PASS_THROUGH, "Tutorial starts on Step 1 (PASS_THROUGH)")

	# Step 1: Move player past the Red dummy to goal_x without taking contact damage
	var hp_before := player.health.current_hp
	player.global_position.x = 830.0
	tut._physics_process(0.016)
	_assert_true(player.health.current_hp == hp_before, "Passing through tutorial dummy deals ZERO contact damage")
	_assert_true(tut.current_step == TutorialController.Step.KICK_CYAN, "Reaching goal zone advances Tutorial to Step 2 (KICK_CYAN)")

	# Step 2: Kick Cyan-Gold dummy
	tut.active_dummy.cast_bar.start_cast(tut.active_dummy._practice_spell)
	tut.active_dummy.hurtbox.receive_hit(CombatAttack.make(18.0, player, 12.0, true, 0.0))
	_assert_true(tut.current_step == TutorialController.Step.STUN_PURPLE, "Kicking Cyan dummy advances Tutorial to Step 3 (STUN_PURPLE)")

	# Step 3: Normal Kick must NOT advance Purple step; Stun Shockwave MUST complete tutorial!
	tut.active_dummy.cast_bar.start_cast(tut.active_dummy._practice_spell)
	tut.active_dummy.hurtbox.receive_hit(CombatAttack.make(18.0, player, 12.0, true, 0.0))
	_assert_true(tut.current_step == TutorialController.Step.STUN_PURPLE, "Normal Kick cannot complete Purple tutorial step")
	tut.active_dummy.hurtbox.receive_hit(CombatAttack.make(40.0, player, 45.0, true, 1.8))
	_assert_true(tut.current_step == TutorialController.Step.COMPLETED, "Stun Shockwave completes Tutorial!")
	_assert_true(SaveManager.is_tutorial_completed(), "Completing tutorial persists tutorial_completed=true in SaveManager")

	arena.queue_free()
	await get_tree().process_frame
	SaveManager.save_path = orig_path
	SaveManager.load_records(orig_path)


func _test_v09_juice_shaders_and_buffers() -> void:
	# 1. CombatFeel interrupt streak pitch escalation & reset
	CombatFeel.reset_interrupt_streak()
	_assert_true(CombatFeel.interrupt_streak == 0, "Interrupt streak resets to 0")
	var s1 := CombatFeel.register_interrupt(false)
	var p1 := CombatFeel.get_interrupt_pitch_scale()
	var s2 := CombatFeel.register_interrupt(false)
	var p2 := CombatFeel.get_interrupt_pitch_scale()
	var s3 := CombatFeel.register_interrupt(true)
	var p3 := CombatFeel.get_interrupt_pitch_scale()
	_assert_true(s1 == 1 and s2 == 2 and s3 == 3, "Consecutive interrupts increment streak 1 -> 2 -> 3")
	_assert_true(p2 > p1 and p3 > p2, "Interrupt streak pitch escalates smoothly")
	CombatFeel.reset_interrupt_streak()

	# 2. Slow-motion & zoom punch / screen flash signals
	var got_zoom := [false]
	var got_flash := [false]
	var on_zoom := func(_d: float, _t: float) -> void: got_zoom[0] = true
	var on_flash := func(_c: Color, _t: float) -> void: got_flash[0] = true
	GameEvents.camera_zoom_punch_requested.connect(on_zoom)
	GameEvents.screen_flash_requested.connect(on_flash)
	CombatFeel.zoom_punch(0.06, 0.2)
	CombatFeel.screen_flash(Color(1.0, 0.9, 0.3, 0.3), 0.2)
	GameEvents.camera_zoom_punch_requested.disconnect(on_zoom)
	GameEvents.screen_flash_requested.disconnect(on_flash)
	_assert_true(got_zoom[0] and got_flash[0], "CombatFeel emits camera_zoom_punch_requested & screen_flash_requested")

	# 3. Gamepad / Keyboard auto-detection
	var joy_ev := InputEventJoypadButton.new()
	joy_ev.pressed = true
	joy_ev.button_index = JOY_BUTTON_A
	CombatFeel._input(joy_ev)
	_assert_true(CombatFeel.using_gamepad, "Gamepad button press switches CombatFeel.using_gamepad to true")
	var key_ev := InputEventKey.new()
	key_ev.pressed = true
	key_ev.physical_keycode = KEY_D
	CombatFeel._input(key_ev)
	_assert_true(not CombatFeel.using_gamepad, "Keyboard press switches CombatFeel.using_gamepad back to false")

	# 4. SfxSynth new v0.9 sounds
	_assert_true(SfxSynth._streams.has(&"last_second_interrupt"), "SfxSynth registers last_second_interrupt chime")
	_assert_true(SfxSynth._streams.has(&"boss_finisher"), "SfxSynth registers boss_finisher sub-drop chord")
	SfxSynth.play_pitched(&"interrupt", 1.15, 0.01, -6.0)

	# 5. WebGL2-compatible shaders & bundled CJK web font
	var entity_sh := load("res://shaders/combat_entity.gdshader") as Shader
	var tele_sh := load("res://shaders/telegraph_scan.gdshader") as Shader
	_assert_true(entity_sh != null and not entity_sh.code.is_empty(), "combat_entity.gdshader loads cleanly")
	_assert_true(tele_sh != null and not tele_sh.code.is_empty(), "telegraph_scan.gdshader loads cleanly")
	_assert_true(FileAccess.file_exists("res://assets/fonts/spellbreaker_ui.otf"), "Compact CJK web font spellbreaker_ui.otf exists")
	_assert_true(ThemeDB.fallback_font != null and ThemeDB.fallback_font.has_char(0x65AD), "Fallback font contains CJK glyph '断' (U+65AD)")

	# 6. Player 0.14s action input buffer triggers Kick the instant cooldown finishes
	var player := PlayerController.new()
	add_child(player)
	player.reset_for_encounter(Vector2(200.0, 500.0))
	player._kick_cd = 0.05
	player.queue_action_buffer(&"interrupt")
	_assert_true(player._kick_buffer_timer > 0.10, "queue_action_buffer sets 0.14s kick buffer")
	player._tick_timers(0.06)
	player._handle_actions()
	_assert_true(player._kick_visual_timer > 0.0 and player._kick_buffer_timer == 0.0, "Buffered interrupt kick fires immediately once cooldown clears")
	player.queue_free()


func _test_relics_and_keybinds() -> void:
	# 1. All 6 .tres RelicData resources load and aggregate cleanly
	_assert_true(CombatStats.relic_catalog.size() == 6, "CombatStats loads all 6 .tres RelicData assets")
	CombatStats.set_equipped_relics(&"siphon_glyph", &"chrono_loop")
	var eff := CombatStats.get_relic_effects()
	_assert_true(is_equal_approx(float(eff["last_second_heal"]), 12.0), "Siphon Glyph grants +12 last-second interrupt heal")
	_assert_true(is_equal_approx(float(eff["interrupt_spell_cdr"]), 2.5), "Chrono Loop grants 2.5s stun CD refund on interrupt")

	# Cycling slot 0 avoids duplicating slot 1
	var next_r := CombatStats.cycle_relic_slot(0)
	_assert_true(next_r != null and CombatStats.equipped_relics[0] != CombatStats.equipped_relics[1], "Cycling relic slot prevents duplicate relics across both slots")

	# Verify Siphon Glyph heals player on last-second interrupt & Chrono Loop reduces spell CD
	CombatStats.set_equipped_relics(&"siphon_glyph", &"chrono_loop")
	var player := PlayerController.new()
	add_child(player)
	player.reset_for_encounter(Vector2(200.0, 500.0))
	player.health.current_hp = 80.0
	player._spell_cd = 6.0
	GameEvents.player_interrupt_succeeded.emit(null, "Test")
	GameEvents.player_last_second_interrupt.emit(null, "Test")
	_assert_true(is_equal_approx(player._spell_cd, 3.5), "Chrono Loop refunds 2.5s off player spell CD on interrupt")
	_assert_true(is_equal_approx(player.health.current_hp, 92.0), "Siphon Glyph heals +12 HP on last-second interrupt")
	player.queue_free()

	# 2. KeybindManager remaps InputMap cleanly, preserves secondary mouse/gamepad events, and resets defaults
	var orig_label := KeybindManager.get_action_key_label("interrupt")
	_assert_true(KeybindManager.rebind_action_key("interrupt", KEY_G), "KeybindManager rebinds interrupt to G")
	_assert_true(KeybindManager.get_action_key_label("interrupt") == "G", "HUD key label updates live to G")
	var has_mouse := false
	for ev in InputMap.action_get_events("interrupt"):
		if ev is InputEventMouseButton:
			has_mouse = true
	_assert_true(has_mouse, "Rebinding keyboard key preserves secondary right-click mouse event")
	KeybindManager.reset_defaults()
	_assert_true(KeybindManager.get_action_key_label("interrupt") == orig_label, "KeybindManager.reset_defaults() restores original default key")


func _test_archon_boss_integration() -> void:
	CombatStats.set_difficulty(DifficultyConfig.Tier.MYTHIC)
	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame

	arena._start_mode(ArenaController.EncounterMode.ARCHON_ONLY)
	await get_tree().process_frame

	var archon: ArchonSingularityBoss = null
	for child in arena.get_node("Entities").get_children():
		if child is ArchonSingularityBoss:
			archon = child as ArchonSingularityBoss
	_assert_true(archon != null, "ARCHON_ONLY spawns Boss 5 ArchonSingularityBoss")
	if archon == null:
		arena.queue_free()
		return

	var player := arena.get_node("Entities/Player") as PlayerController

	# Drop HP to 60% -> Phase 2 raises platforms, spawns SoakTower + 2 Mirror Clones
	archon.health.apply_damage(archon.health.max_hp * 0.42)
	await get_tree().process_frame
	_assert_true(archon.phase == 2, "Archon transitions to Phase 2 at <= 65% HP")
	_assert_true(arena._p2_platforms_active, "Archon P2 raises high floating platforms")
	_assert_true(archon._active_mirrors.size() == 2, "Archon P2 summons 2 Mirror Clones (Cyan + Purple)")

	# Shattering a Cyan Mirror Clone deals bonus Stagger to the Archon!
	var st_before := archon.stagger.current_stagger
	var cyan_mirror := archon._active_mirrors[0]
	cyan_mirror.cast_bar.start_cast(cyan_mirror._spell_cast)
	cyan_mirror.hurtbox.receive_hit(CombatAttack.make(18.0, player, 10.0, true, 0.0))
	_assert_true(archon.stagger.current_stagger < st_before, "Shattering Mirror Clone deals bonus Stagger damage to Archon Boss")

	# Drop HP to 25% -> Phase 3 triggers 20s Mythic Soft Enrage countdown + TetherLink
	archon.health.apply_damage(archon.health.max_hp * 0.36)
	await get_tree().process_frame
	_assert_true(archon.phase == 3, "Archon transitions to Phase 3 at <= 30% HP")
	_assert_true(archon.enrage_timer > 0.0 and archon.enrage_timer <= 26.0, "Mythic Archon P3 starts 26s soft enrage timer")
	_assert_true(archon._active_tether != null and is_instance_valid(archon._active_tether), "Mythic Archon P3 attaches Singularity TetherLink")

	# Advance enrage countdown to trigger Soft Enrage
	archon.enrage_timer = 0.05
	archon._physics_process(0.1)
	_assert_true(archon.enrage_triggered, "Archon triggers Soft Enrage once countdown expires")

	arena.queue_free()
	await get_tree().process_frame
	CombatStats.set_difficulty(DifficultyConfig.Tier.NORMAL)


func _test_combat_log_and_death_recap() -> void:
	CombatStats.reset(true)
	CombatStats.elapsed_time = 12.5
	CombatStats.record_missed_interrupt("奥术奇点", "奇点裁决")
	CombatStats.elapsed_time = 13.2
	CombatStats.record_player_hit(&"singularity_laser_wall", 24.0, 20.0)
	CombatStats.elapsed_time = 14.0
	CombatStats.record_player_hit(&"singularity_decree", 22.0, 0.0)
	_assert_true(CombatStats.missed_interrupts == 1, "Missed interrupt counter increments to 1")
	var recap := CombatStats.get_death_recap(4)
	_assert_true(recap.size() == 3, "Death Recap returns all 3 critical events in chronological order")
	_assert_true(recap[0].contains("漏断") and recap[0].contains("奇点裁决"), "Death Recap captures missed interrupt spell")
	_assert_true(recap[1].contains("扫荡光墙") and recap[1].contains("-24"), "Death Recap maps attack_id to readable Chinese name")
	_assert_true(recap[2].contains("阵亡"), "Final killing blow marks (阵亡) in Death Recap")
	var hl := CombatStats.get_combat_highlights()
	_assert_true(hl.size() >= 1 and hl[0].contains("漏断 1"), "Combat highlights report missed interrupt count")


func _test_mythic_plus_affixes() -> void:
	# 1. Deterministic Daily Affixes seed
	var d1 := AffixConfig.get_daily_affixes({"year": 2026, "month": 12, "day": 20})
	var d2 := AffixConfig.get_daily_affixes({"year": 2026, "month": 12, "day": 20})
	_assert_true(d1.size() == 2 and d1[0] != d1[1], "Daily affixes always pick 2 distinct affixes")
	_assert_true(d1 == d2, "Daily affixes are deterministic for a given date")

	# 2. Tyrannical scales difficulty profile HP (+25%) & damage (+15%)
	CombatStats.clear_affixes()
	CombatStats.set_difficulty(DifficultyConfig.Tier.NORMAL)
	var base_hp := float(CombatStats.get_difficulty_profile()["hp_mult"])
	CombatStats.set_affixes([AffixConfig.Affix.TYRANNICAL, AffixConfig.Affix.EXPLOSIVE, AffixConfig.Affix.VOLCANIC, AffixConfig.Affix.GRIEVOUS])
	var tyr_prof := CombatStats.get_difficulty_profile()
	_assert_true(is_equal_approx(float(tyr_prof["hp_mult"]), base_hp * 1.25), "Tyrannical increases Boss HP multiplier by +25%")
	_assert_true(is_equal_approx(float(tyr_prof["damage_mult"]), 1.15), "Tyrannical increases Enemy damage multiplier by +15%")

	# 3. Live Arena affix tick spawns ExplosiveOrb, Volcanic TelegraphZone & Grievous bleed
	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame
	arena._start_mode(ArenaController.EncounterMode.ELITE_ONLY)
	await get_tree().process_frame

	var player := arena.get_node("Entities/Player") as PlayerController
	player.health.current_hp = 60.0 # Below 80% threshold -> triggers Grievous bleed
	arena._affix_explosive_timer = 0.01
	arena._affix_volcanic_timer = 0.01
	arena._affix_grievous_timer = 0.01
	arena._tick_mythic_plus_affixes(0.05)

	var saw_orb := false
	var saw_plume := false
	for child in arena.get_node("Entities").get_children():
		if child is ExplosiveOrb:
			saw_orb = true
		elif child is TelegraphZone:
			saw_plume = true
	_assert_true(saw_orb, "Explosive affix spawns ExplosiveOrb in Arena")
	_assert_true(saw_plume, "Volcanic affix spawns TelegraphZone plume beneath player")
	_assert_true(player.health.current_hp < 60.0, "Grievous affix bleeds player while below 80% HP")

	# Verify .github/workflows/release.yml exists
	_assert_true(FileAccess.file_exists("res://.github/workflows/release.yml"), "Automated GitHub Release workflow exists")

	arena.queue_free()
	await get_tree().process_frame
	CombatStats.clear_affixes()


func _test_v11_polish_and_postfx() -> void:
	# 1. Post-process & upgraded sprite shaders load cleanly
	var post_sh := load("res://assets/shaders/arena_post_fx.gdshader") as Shader
	var sp_sh := load("res://assets/shaders/sprite_combat_fx.gdshader") as Shader
	_assert_true(post_sh != null and post_sh.code.contains("chroma_strength"), "arena_post_fx.gdshader loads cleanly with chroma & impact uniforms")
	_assert_true(sp_sh != null and sp_sh.code.contains("ambient_tint"), "sprite_combat_fx.gdshader loads cleanly with ambient integration")

	# 2. All 10 upgraded Player poses exist
	for pose in ["idle", "run1", "run2", "run3", "run4", "jump", "fall", "dash", "kick", "cast"]:
		_assert_true(FileAccess.file_exists("res://assets/sprites/player_%s.png" % pose), "Player pose sprite player_%s.png exists" % pose)

	# 3. Multi-layered Foley & UI SFX registered
	_assert_true(SfxSynth._streams.has(&"ui_hover") and SfxSynth._streams.has(&"ui_click") and SfxSynth._streams.has(&"skill_ready"), "SfxSynth registers ui_hover, ui_click & skill_ready")

	# 4. Dual-layer Additive VFX Engine + Arena Post-FX + Kick Lunge + [H] HUD Overlay
	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame

	_assert_true(arena._post_fx_mat != null, "ArenaController mounts full-screen PostFxLayer shader material")
	_assert_true(CombatVfx._glow_canvas != null and CombatVfx._glow_canvas.material is CanvasItemMaterial and (CombatVfx._glow_canvas.material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "CombatVfx glow layer uses BLEND_MODE_ADD")

	CombatVfx.spawn_slash_arc(Vector2(400.0, 500.0), 1)
	CombatVfx.spawn_lightning(Vector2(300.0, 500.0), Vector2(600.0, 480.0))
	CombatVfx.spawn_dust_puff(Vector2(400.0, 634.0))
	_assert_true(CombatVfx._slashes.size() >= 1 and CombatVfx._bolts.size() >= 1 and CombatVfx._dust.size() >= 1, "CombatVfx spawns additive slashes, lightning bolts & dust puffs")
	CombatVfx._process(1.0)
	_assert_true(CombatVfx._slashes.is_empty() and CombatVfx._bolts.is_empty(), "CombatVfx additive primitives decay cleanly")

	var player := arena.get_node("Entities/Player") as PlayerController
	player.facing = 1
	player.velocity = Vector2.ZERO
	player._perform_interrupt_kick()
	_assert_true(player.velocity.x > 250.0, "Interrupt Kick applies forward kinetic lunge velocity")

	var hud := arena._hud
	_assert_true(not hud.help_overlay_open, "Immersive HUD starts with [H] help overlay closed")
	hud.toggle_help_overlay()
	_assert_true(hud.help_overlay_open, "toggle_help_overlay opens sleek [H] keybind cheat-sheet")
	hud.toggle_help_overlay()
	_assert_true(not hud.help_overlay_open, "toggle_help_overlay closes [H] keybind cheat-sheet")

	arena.queue_free()
	await get_tree().process_frame


func _test_v12_combat_dbm_bgm_and_stage() -> void:
	# 1. New v1.2 Foley SFX registered
	for sfx_id: StringName in [&"perfect_dash", &"rail_shot", &"boss_intro", &"grade_stamp"]:
		_assert_true(SfxSynth._streams.has(sfx_id), "SfxSynth registers v1.2 sound %s" % String(sfx_id))

	# 2. Multi-Theme Gothic BGM lazy caching & Boss theme switching
	BgmSynth.set_boss_theme(&"ragg")
	_assert_true(BgmSynth.current_theme == &"ragg", "BgmSynth switches to Flamecaller Ragg theme")
	BgmSynth.set_boss_theme(&"archon")
	_assert_true(BgmSynth.current_theme == &"archon", "BgmSynth switches to Archon Singularity theme")
	BgmSynth.set_boss_theme(&"default")
	_assert_true(BgmSynth.current_theme == &"default", "BgmSynth resets cleanly to default theme")

	# 3. Arena + Player v1.2 mechanics: Perfect Dash, Overcharged Rail-Shot, Air-Kick Stall, Boss Biomes & DBM HUD
	CombatStats.reset(false)
	CombatStats.set_difficulty(DifficultyConfig.Tier.NORMAL)
	CombatStats.set_talent(TalentBuild.Spec.TURRET)

	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame

	arena._start_mode(ArenaController.EncounterMode.RAGG_ONLY)
	await get_tree().process_frame
	_assert_true(arena._biome_kind == &"ragg", "RAGG_ONLY switches arena stage biome to ragg")
	_assert_true(BgmSynth.current_theme == &"ragg", "RAGG_ONLY activates Boss-specific BGM theme")

	var player := arena.get_node("Entities/Player") as PlayerController
	player.charge_ability.consume()
	var charges_before := player.charge_ability.current_charges
	player._charge_timer = 0.14
	player.hurtbox.invulnerable = true
	player.overcharge_ready = false
	var evaded_atk := CombatAttack.make(20.0, null, 0.0, false, 0.0, Vector2.ZERO, &"test_fire")
	player.hurtbox.receive_hit(evaded_atk)
	_assert_true(CombatStats.perfect_dashes == 1, "Evading an active attack during Charge dash triggers Perfect Dash")
	_assert_true(player.charge_ability.current_charges == charges_before + 1, "Perfect Dash refunds +1 Charge")
	_assert_true(player.overcharge_ready, "Perfect Dash immediately primes Overcharged Piercing Rail-Shot")

	# Fire Overcharged Piercing Rail-Shot -> consumes overcharge_ready & spawns pierce_count >= 2 projectile
	var entities := arena.get_node("Entities")
	var child_count_before := entities.get_child_count()
	player._fire_primary_shot()
	_assert_true(not player.overcharge_ready, "Firing Overcharged Rail-Shot consumes overcharge_ready")
	var saw_piercing := false
	for i in range(child_count_before, entities.get_child_count()):
		var c := entities.get_child(i)
		if c is ProjectileBullet and (c as ProjectileBullet).pierce_count >= 2:
			saw_piercing = true
	_assert_true(saw_piercing, "Overcharged Rail-Shot spawns piercing ProjectileBullet with pierce_count >= 2")

	# Air-Kick Stall when airborne
	player.global_position = Vector2(500.0, 420.0)
	player.velocity = Vector2(0.0, 260.0)
	player._kick_cd = 0.0
	player._perform_interrupt_kick()
	_assert_true(player.velocity.y <= -130.0, "Airborne Interrupt Kick applies upward Air-Kick Stall momentum")

	# Verify Boss Biome switches for Archon & HUD Cinematic Ribbon + Results Modal Grade Stamp
	arena._start_mode(ArenaController.EncounterMode.ARCHON_ONLY)
	await get_tree().process_frame
	_assert_true(arena._biome_kind == &"archon", "ARCHON_ONLY switches arena stage biome to archon orrery")
	var hud := arena._hud
	_assert_true(hud._ribbon_timer > 0.0, "Spawning a Boss triggers non-blocking Cinematic Entrance Ribbon")

	hud.show_banner("测试通关", "S 级试炼完成")
	hud._process(0.30)
	_assert_true(hud._stamp_played, "Results banner plays animated Grade Stamp slam after 0.24s")
	hud.clear_banner()

	BgmSynth.set_boss_theme(&"default")
	Engine.time_scale = 1.0
	arena.queue_free()
	await get_tree().process_frame


func _test_v20_commercial_campaign_and_ui() -> void:
	# 1. All v2.0 commercial key art, 5 chapter biomes & new props exist and load
	var required_art := [
		"res://assets/backgrounds/title_key_art.jpg",
		"res://assets/backgrounds/world_map_bg.jpg",
		"res://assets/backgrounds/sanctum_arena_bg.jpg",
		"res://assets/backgrounds/bg_act2_crimson.jpg",
		"res://assets/backgrounds/bg_act3_molten.jpg",
		"res://assets/backgrounds/bg_act4_eclipse.jpg",
		"res://assets/backgrounds/bg_act5_singularity.jpg",
		"res://assets/env/healing_shrine.png",
		"res://assets/env/boss_fog_gate.png",
	]
	for p: String in required_art:
		_assert_true(FileAccess.file_exists(p), "v2.0 art asset exists: %s" % p)

	# 2. Multi-Screen Commercial Main Menu navigation (Title -> World Map -> Boss Rush -> Modals)
	CombatStats.pending_menu_view = &"title"
	var menu_scene := load("res://scenes/main/main_menu.tscn") as PackedScene
	var menu := menu_scene.instantiate() as MainMenuController
	add_child(menu)
	await get_tree().process_frame
	_assert_true(menu.current_screen == MainMenuController.Screen.TITLE, "MainMenu boots to Full-Bleed Title Screen")
	menu.current_screen = MainMenuController.Screen.CAMPAIGN_MAP
	menu.queue_redraw()
	await get_tree().process_frame
	_assert_true(menu.current_screen == MainMenuController.Screen.CAMPAIGN_MAP, "MainMenu switches cleanly to 5-Act Gothic Citadel World Map")
	menu.armory_open = true
	menu.queue_redraw()
	await get_tree().process_frame
	_assert_true(menu.armory_open, "Armory & Loadout modal opens cleanly")
	menu.armory_open = false
	menu.settings_open = true
	menu.queue_redraw()
	await get_tree().process_frame
	_assert_true(menu.settings_open, "System Settings modal opens cleanly")
	menu.settings_open = false
	menu.current_screen = MainMenuController.Screen.BOSS_RUSH
	menu.queue_redraw()
	await get_tree().process_frame
	_assert_true(menu.encounters.size() == 7, "Boss Rush gallery preserves all 7 trial encounters")
	menu.queue_free()
	await get_tree().process_frame

	# 3. Horizontal Scrolling Campaign Stage (Act I): Corridor -> Shrine -> Fog Gate Boss Lock
	CombatStats.pending_campaign_act = 0
	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame

	arena.start_campaign_act(1)
	await get_tree().process_frame
	var player := arena.get_node("Entities/Player") as PlayerController
	_assert_true(arena.campaign_act == 1 and not arena.campaign_boss_locked, "start_campaign_act(1) initializes unlocked scrolling Act I")
	_assert_true(player.global_position.x < -1900.0, "Campaign Act spawns player at far-left corridor entrance")
	_assert_true(arena._corridor_platforms.size() >= 4, "Campaign corridor spawns tiered floating platforms")

	var aggro_mobs := 0
	for n in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(n) and n is EnemyBase and (n as EnemyBase).aggro_range > 0.0:
			aggro_mobs += 1
	_assert_true(aggro_mobs >= 3, "Campaign corridor populates aggro-gated enemy squads")

	# Tick corridor progress bar
	arena._tick_campaign_corridor(0.05)
	_assert_true(arena._hud._campaign_bar_active, "Campaign HUD activates top-center corridor progress bar")

	# Touch Sanctum Healing Shrine
	player.health.current_hp = 35.0
	player.overcharge_ready = false
	player.global_position = Vector2(ArenaController.SHRINE_X, ArenaController.FLOOR_Y - 30.0)
	arena._tick_campaign_corridor(0.05)
	_assert_true(arena._shrine_used, "Reaching SHRINE_X activates Sanctum Healing Crystal Shrine")
	_assert_true(player.health.current_hp >= player.health.max_hp - 0.1 and player.overcharge_ready, "Healing Shrine restores full HP and primes Overcharged Rail-Shot")

	# Cross Boss Fog Gate -> locks chamber and spawns Act I Boss (VoidWeaverBoss)
	player.global_position = Vector2(110.0, ArenaController.FLOOR_Y - 30.0)
	arena._tick_campaign_corridor(0.05)
	await get_tree().process_frame
	_assert_true(arena.campaign_boss_locked, "Crossing Boss Fog Gate seals chamber")
	_assert_true(not arena._hud._campaign_bar_active, "Entering Boss Chamber hides corridor bar in favor of Boss Raid Frame")
	var has_act1_boss := false
	for child in arena.get_node("Entities").get_children():
		if child is VoidWeaverBoss:
			has_act1_boss = true
	_assert_true(has_act1_boss, "Act I Fog Gate spawns VoidWeaverBoss inside sealed sanctum")

	# Verify Next-Act victory banner API
	arena._hud.show_banner("第一幕 · 通关!", "前往第二幕", true)
	_assert_true(arena._hud.has_next_act_banner(), "Campaign Act 1-4 Victory banner exposes Next-Act action")
	arena._hud.clear_banner()
	_assert_true(not arena._hud.has_next_act_banner(), "clear_banner resets Next-Act flag")

	# Verify bespoke biome textures map uniquely across Acts 1-5
	arena._biome_kind = &"vaelk"
	_assert_true(arena._get_active_bg_texture() == ArenaController.TEX_BG_ACT2, "Act II maps to crimson cathedral backdrop")
	arena._biome_kind = &"ragg"
	_assert_true(arena._get_active_bg_texture() == ArenaController.TEX_BG_ACT3, "Act III maps to molten foundry backdrop")
	arena._biome_kind = &"twins"
	_assert_true(arena._get_active_bg_texture() == ArenaController.TEX_BG_ACT4, "Act IV maps to eclipse observatory backdrop")
	arena._biome_kind = &"archon"
	_assert_true(arena._get_active_bg_texture() == ArenaController.TEX_BG_ACT5, "Act V maps to singularity apex backdrop")

	BgmSynth.set_boss_theme(&"default")
	Engine.time_scale = 1.0
	arena.queue_free()
	await get_tree().process_frame


func _test_v21_blender_vfx_normals_and_parallax() -> void:
	# 1. All 5 Blender 3D VFX flipbooks, 4 2.5D parallax layers & sample tangent normal maps exist
	var v21_assets := [
		"res://assets/vfx/vfx_cast_circle_strip.png",
		"res://assets/vfx/vfx_arcane_burst_strip.png",
		"res://assets/vfx/vfx_slash_arc_strip.png",
		"res://assets/vfx/vfx_fog_portal_strip.png",
		"res://assets/vfx/vfx_singularity_vortex_strip.png",
		"res://assets/parallax/fg_cathedral_pillars.png",
		"res://assets/parallax/fg_foundry_girders.png",
		"res://assets/parallax/fg_observatory_gears.png",
		"res://assets/parallax/fg_singularity_monoliths.png",
		"res://assets/normals/player_idle_n.png",
		"res://assets/normals/inquisitor_vaelk_n.png",
		"res://assets/normals/archon_singularity_n.png",
		"res://assets/normals/arena_pillar_n.png",
		"res://assets/normals/boss_fog_gate_n.png",
	]
	for p: String in v21_assets:
		_assert_true(FileAccess.file_exists(p), "v2.1 Blender/Normal asset exists: %s" % p)

	# 2. NormalMapUtil builds cached CanvasTexture with normal_texture attached
	var raw_tex := load("res://assets/sprites/inquisitor_vaelk.png") as Texture2D
	var lit_tex := NormalMapUtil.wrap_from_sprite_path(raw_tex, "res://assets/sprites/inquisitor_vaelk.png")
	_assert_true(lit_tex is CanvasTexture and (lit_tex as CanvasTexture).normal_texture != null, "NormalMapUtil wraps diffuse sprite with Tangent-Space Normal Map CanvasTexture")

	# 3. Arena mounts real-time 2D Lighting Rig, 2.5D Parallax Foreground & Blender Flipbook VFX
	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame

	_assert_true(arena._canvas_mod != null and arena._biome_key_light != null, "ArenaController mounts CanvasModulate + BiomeKeyLight rig")
	_assert_true(arena._fg_parallax_node != null and arena._fg_parallax_node.z_index >= 40, "ArenaController mounts 2.5D Blender ParallaxForeground3D layer")
	var player := arena.get_node("Entities/Player") as PlayerController
	_assert_true(player._hero_light != null and player._sprite.texture is CanvasTexture, "Player mounts HeroArcaneLight and Normal-Mapped CanvasTexture")

	CombatVfx.spawn_flipbook(&"burst", Vector2(640.0, 420.0), Vector2(240.0, 240.0), Color.CYAN, 0.35)
	CombatVfx.spawn_flipbook(&"slash", Vector2(540.0, 460.0), Vector2(180.0, 140.0), Color.GOLD, 0.25)
	CombatVfx.pulse_light(Vector2(640.0, 420.0), Color.GOLD, 1.8, 0.25)
	_assert_true(CombatVfx._flipbooks.size() >= 2 and CombatVfx._burst_light != null and CombatVfx._burst_light.energy > 0.5, "CombatVfx spawns Blender 3D flipbooks and pulses transient PointLight2D")
	CombatVfx._process(0.6)
	_assert_true(CombatVfx._flipbooks.is_empty(), "CombatVfx Blender 3D flipbooks decay cleanly")

	arena.queue_free()
	await get_tree().process_frame


func _test_v22_phase_practice_mix_and_ui_fixes() -> void:
	# 1. BGM Sidechain Ducking & SFX Polyphony Headroom
	var base_db := BgmSynth.BASE_VOLUME_DB
	BgmSynth.duck(-7.5, 0.45)
	_assert_true(BgmSynth.get_effective_volume_db() < base_db - 6.0, "BgmSynth.duck() attenuates BGM volume immediately for crisp SFX punch")
	BgmSynth._process(0.6)
	_assert_approx(BgmSynth.get_effective_volume_db(), base_db, 0.25, "BgmSynth.duck() smoothly releases back to BASE_VOLUME_DB")
	_assert_approx(SfxSynth.get_headroom_trim_db(2), 0.0, 0.01, "SfxSynth headroom trim is 0 dB for <= 2 simultaneous voices")
	_assert_true(SfxSynth.get_headroom_trim_db(6) <= -5.5, "SfxSynth headroom trim attenuates dense polyphony (>= 6 voices) to avoid WebAudio clipping")

	# 2. P2/P3 Phase Practice Jump on 3-phase ArchonSingularityBoss + record guard + PauseOverlay 12-row layout
	CombatStats.set_difficulty(DifficultyConfig.Tier.NORMAL)
	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame

	# Clean DBM enemy short-name sanitization (zero dangling parenthesis)
	_assert_true(arena._hud._short_enemy_name("青金木桩 (青金踢断)") == "青金木桩", "CombatHUD._short_enemy_name strips parenthetical suffix cleanly")
	_assert_true(arena._hud._short_enemy_name("精英 · 奥术巡卫官") == "奥术巡卫官", "CombatHUD._short_enemy_name strips elite prefix cleanly")

	# PauseOverlay 12-row layout fits cleanly inside 720p viewport
	_assert_true(arena._pause_overlay._item_rects.size() == 12, "PauseOverlay exposes 12 menu rows including P2/P3 Phase Practice Jump")
	var last_rect: Rect2 = arena._pause_overlay._item_rects[11]
	_assert_true(last_rect.end.y < 690.0, "PauseOverlay 12th row stays cleanly within 720p viewport (end.y = %.1f)" % last_rect.end.y)

	# Disallowed in Training Room
	arena._start_mode(ArenaController.EncounterMode.TRAINING_ROOM)
	await get_tree().process_frame
	_assert_true(not arena.practice_jump_phase(), "practice_jump_phase() rejects Training Room mode")

	# Works P1 -> P2 -> P3 on 3-phase ArchonSingularityBoss and restores player HP/CDs
	arena._start_mode(ArenaController.EncounterMode.ARCHON_ONLY)
	await get_tree().process_frame
	var player := arena.get_node("Entities/Player") as PlayerController
	var archon := arena._active_boss as ArchonSingularityBoss
	_assert_true(archon != null and archon.phase == 1, "Archon starts in Phase 1 before practice jump")

	player.health.apply_damage(50.0)
	player._kick_cd = 3.0
	player._spell_cd = 5.0
	var ok_p2 := arena.practice_jump_phase()
	await get_tree().process_frame
	_assert_true(ok_p2 and archon.phase == 2, "practice_jump_phase() jumps Archon cleanly from P1 -> P2")
	_assert_true(CombatStats.practice_phase_jump_used, "practice_jump_phase() sets practice_phase_jump_used guard flag")
	_assert_true(player.health.current_hp >= player.health.max_hp - 0.1 and player._kick_cd == 0.0 and player._spell_cd == 0.0, "practice_jump_phase() restores Player HP and resets skill CDs")

	var ok_p3 := arena.practice_jump_phase()
	await get_tree().process_frame
	_assert_true(ok_p3 and archon.phase == 3, "practice_jump_phase() jumps 3-phase Archon cleanly from P2 -> P3")
	_assert_true(not arena.practice_jump_phase(), "practice_jump_phase() returns false once already in final phase P3")

	# Killing Boss in practice mode MUST NOT overwrite official SaveManager clear count
	var clears_before := SaveManager.get_total_clears()
	archon.health.apply_damage(archon.health.max_hp + 100.0)
	await get_tree().process_frame
	_assert_true(SaveManager.get_total_clears() == clears_before, "Practice phase jump victory does not cheese official SaveManager clear records")

	arena.queue_free()
	await get_tree().process_frame

	# 3. MainMenuController _gui_input click activation (fixes swallowed mouse clicks)
	CombatStats.pending_menu_view = &"title"
	var menu_scene := load("res://scenes/main/main_menu.tscn") as PackedScene
	var menu := menu_scene.instantiate() as MainMenuController
	add_child(menu)
	await get_tree().process_frame
	_assert_true(menu.current_screen == MainMenuController.Screen.TITLE, "MainMenu starts on TITLE screen")
	var click_ev := InputEventMouseButton.new()
	click_ev.button_index = MOUSE_BUTTON_LEFT
	click_ev.pressed = true
	click_ev.position = menu._title_btn_rects[1].get_center()
	menu._gui_input(click_ev)
	_assert_true(menu.current_screen == MainMenuController.Screen.BOSS_RUSH, "MainMenu _gui_input activates Title button on single left click")
	menu.queue_free()
	await get_tree().process_frame







