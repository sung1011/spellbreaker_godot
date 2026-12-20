extends Node

var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("[PASS] ", msg)
	else:
		_failed += 1
		push_error("[FAIL] " + msg)


func _ready() -> void:
	call_deferred("_run_tests")


func _run_tests() -> void:
	print("=== Project Spellbreaker v0.1 Headless Smoke Test ===")
	var tree := get_tree()

	# 1. Load main Arena scene
	var arena_scene := load("res://scenes/main/arena.tscn") as PackedScene
	_assert(arena_scene != null, "Main scene res://scenes/main/arena.tscn loads cleanly")
	var arena := arena_scene.instantiate() as ArenaController
	add_child(arena)
	await tree.process_frame

	# 2. Verify No Contact Damage collision matrix
	var player := arena.get_node("Entities/Player") as PlayerController
	_assert(player != null, "Player instantiated in Arena")
	_assert(player.collision_layer == 2 and player.collision_mask == 1, "PlayerBody collides ONLY with World (zero contact damage)")
	_assert(player.hurtbox.collision_layer == 8 and player.hurtbox.collision_mask == 0, "PlayerHurtbox isolated to layer 4")

	# 3. Verify Elite mini-boss spawn + Interruptible vs Uninterruptible cast + Stun DR
	var enemies := tree.get_nodes_in_group("enemies")
	_assert(enemies.size() == 1 and enemies[0] is ArcaneSentinel, "Gauntlet stage 1 spawns ArcaneSentinel elite")
	var elite := enemies[0] as ArcaneSentinel
	_assert(elite.collision_layer == 4 and elite.collision_mask == 1, "EnemyBody collides ONLY with World (zero contact damage)")

	var interrupt_spell := SpellData.create(&"test_int", "Test Interruptible", 2.0, true, 15.0, 35.0)
	var uninterrupt_spell := SpellData.create(&"test_lock", "Test Locked", 2.0, false, 20.0, 0.0)

	# Uninterruptible cast must NOT be broken by normal Kick
	elite.cast_bar.start_cast(uninterrupt_spell)
	var kick_atk := CombatAttack.make(18.0, player, 10.0, true, 0.0)
	elite.hurtbox.receive_hit(kick_atk)
	_assert(elite.cast_bar.is_casting, "Uninterruptible cast resists Interrupt Kick")
	elite.cast_bar.force_cancel()

	# Interruptible cast MUST be broken by Kick -> resets Charge CD + grants +25% DMG buff
	player._charge_cd = 2.0
	elite.cast_bar.start_cast(interrupt_spell)
	elite.hurtbox.receive_hit(kick_atk)
	_assert(not elite.cast_bar.is_casting, "Interruptible cast is broken by Interrupt Kick")
	_assert(is_zero_approx(player._charge_cd), "Successful interrupt resets Player Charge CD to 0")
	_assert(player.status.damage_buff_multiplier >= 1.24, "Successful interrupt grants +25% damage buff")

	# Verify Stun Diminishing Returns (100% -> 50% -> 0% immune)
	var status_comp := StatusEffectComponent.new()
	add_child(status_comp)
	var d1 := status_comp.apply_stun(2.0)
	status_comp.stun_remaining = 0.0
	var d2 := status_comp.apply_stun(2.0)
	status_comp.stun_remaining = 0.0
	var d3 := status_comp.apply_stun(2.0)
	_assert(is_equal_approx(d1, 2.0) and is_equal_approx(d2, 1.0) and is_equal_approx(d3, 0.0), "Stun DR scales 100% -> 50% -> Immune")
	status_comp.queue_free()

	# 4. Verify 2-Phase Major Boss Stagger Break (1.5x damage) & Phase 2 transition
	arena._start_mode(ArenaController.EncounterMode.BOSS_ONLY)
	await tree.process_frame
	var boss_list := tree.get_nodes_in_group("enemies")
	var boss: VoidWeaverBoss = null
	for n in boss_list:
		if n is VoidWeaverBoss:
			boss = n as VoidWeaverBoss
	_assert(boss != null, "Boss mode spawns VoidWeaverBoss")
	_assert(boss.immune_to_hard_stun, "Major Boss is immune to hard stun (uses Stagger bar)")

	boss.stagger.apply_stagger_damage(100.0)
	_assert(boss.stagger.is_staggered and is_equal_approx(boss.health.incoming_damage_multiplier, 1.5), "Breaking Boss Stagger bar opens 1.5x vulnerability window")

	# Trigger Phase 2 at <= 50% HP
	boss.health.apply_damage(boss.max_hp * 0.55)
	_assert(boss.phase == 2, "VoidWeaverBoss transitions to Phase 2 at 50% HP")
	_assert(arena._p2_platforms_active, "Phase 2 raises high floating platforms in Arena")

	# Restore time_scale cleanly before exiting
	Engine.time_scale = 1.0
	print("=== Smoke Test Complete: failures = %d ===" % _failed)
	tree.quit(1 if _failed > 0 else 0)
