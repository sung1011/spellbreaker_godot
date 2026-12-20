extends Node
## Comprehensive Headless Unit Test Suite for Project Spellbreaker v0.2.
## Run: godot --headless --path . res://tests/unit_tests.tscn

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== Project Spellbreaker v0.2 Headless Unit Tests ===")
	_run_test("CastBar: 3-tier interrupt rules (Cyan-Gold / Purple requires stun / Red uninterruptible)", _test_three_tier_casts)
	_run_test("CastBar: Last-second interrupt window (<= 0.35s)", _test_last_second_window)
	_run_test("CastBar: Channel mode drains 1->0 and stops ticking when interrupted", _test_channel_mode)
	_run_test("ChargeAbility: 2-charge consumption, recharge, refund & cap", _test_charge_ability)
	_run_test("StatusEffect: Stun Diminishing Returns (100% -> 50% -> Immune -> Reset)", _test_stun_dr_reset)
	_run_test("CombatStats: Live DPS, interrupt accuracy, last-second tracking & S-grade", _test_combat_stats)
	await _run_async_test("Integration: ArcaneSentinel purple cast + Player 2-charge & last-second +35% buff", _test_v02_integration)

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

	# 1. Cyan-Gold Interruptible
	var cyan := SpellData.create(&"cyan", "Volley", 2.0, true, 15.0, 35.0, false)
	_assert_true(cyan.get_cast_tier() == SpellData.CastTier.INTERRUPTIBLE, "Cyan spell tier must be INTERRUPTIBLE")
	bar.start_cast(cyan)
	_assert_true(bar.try_interrupt(false), "Kick must break Cyan-Gold cast")

	# 2. Purple Stunnable-Only
	var purple := SpellData.create(&"purple", "Arcane Ward", 2.4, false, 0.0, 40.0, true)
	_assert_true(purple.get_cast_tier() == SpellData.CastTier.STUNNABLE_ONLY, "Purple spell tier must be STUNNABLE_ONLY")
	bar.start_cast(purple)
	_assert_true(not bar.try_interrupt(false), "Normal Kick must NOT break Purple cast")
	_assert_true(rejected_reasons.size() == 1 and rejected_reasons[0] == "requires_stun", "Rejected Kick on Purple must emit requires_stun")
	_assert_true(bar.is_casting, "Purple cast must remain active after rejected Kick")
	_assert_true(bar.try_interrupt(true), "Stun MUST break Purple cast")

	# 3. Red Uninterruptible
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
	bar.tick(0.75)  # 0.25s remaining <= 0.35s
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

	# Advance past 12s reset window via _physics_process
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


func _test_v02_integration() -> void:
	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await get_tree().process_frame

	var player := arena.get_node("Entities/Player") as PlayerController
	var enemies := get_tree().get_nodes_in_group("enemies")
	var elite := enemies[0] as ArcaneSentinel

	# Verify Player 2-charge Phase Charge
	_assert_true(player.charge_ability != null and player.charge_ability.max_charges == 2, "Player has 2-charge ChargeAbilityComponent")
	player.charge_ability.consume()
	player.charge_ability.consume()
	_assert_true(player.charge_ability.current_charges == 0, "Player can spend both charges")

	# Verify ArcaneSentinel purple cast resists Kick, breaks on Stun, and triggers Last-Second +35% buff
	elite.cast_bar.start_cast(elite._spell_arcane_ward)
	var kick_atk := CombatAttack.make(10.0, player, 10.0, true, 0.0)
	elite.hurtbox.receive_hit(kick_atk)
	_assert_true(elite.cast_bar.is_casting, "ArcaneSentinel purple ward must resist normal Kick")

	# Advance into last-second window (2.35 - 2.15 = 0.20s left) and hit with Stun Shockwave
	elite.cast_bar.tick(2.15)
	var stun_atk := CombatAttack.make(40.0, player, 45.0, true, 1.8)
	elite.hurtbox.receive_hit(stun_atk)
	_assert_true(not elite.cast_bar.is_casting, "Stun shockwave must break purple Arcane Ward")
	_assert_true(player.charge_ability.current_charges == 1, "Successful interrupt restores 1 Charge")
	_assert_approx(player.status.damage_buff_multiplier, 1.35, 0.01, "Last-second interrupt upgrades damage buff to +35%")
	_assert_true(CombatStats.last_second_interrupts >= 1, "CombatStats records last-second interrupt from live battle")

	arena.queue_free()
	await get_tree().process_frame
