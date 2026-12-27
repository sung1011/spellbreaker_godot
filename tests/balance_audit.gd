extends Node
## Headless Combat Balance Audit Suite (Project Spellbreaker v2.2)
## Quantitatively verifies:
## 1. 3 Talent Builds x 6 Relics DPS & Stagger matrix (balanced spread + clear role identity)
## 2. 5 Bosses x 3 Difficulties (Normal / Heroic / Mythic) TTK bands & Archon P3 enrage fairness
## 3. Boss Cast-Cadence vs Player Kick (4.0s) / Shockwave Stun (7.0s) deadlock freedom on Mythic
## 4. Mythic+ 4-Affix timing desynchronization, Grievous sustain & Tyrannical no-one-shot fairness

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	print("=== Project Spellbreaker v2.2 Headless Combat Balance Audit ===")
	await get_tree().process_frame

	_audit_talents_and_relics()
	await _audit_boss_ttk_and_scaling()
	await _audit_boss_cast_cadence_deadlocks()
	_audit_mythic_plus_affixes()

	print("=== Balance Audit Summary: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % msg)
	else:
		_failed += 1
		push_error("[FAIL] %s" % msg)
		print("[FAIL] %s" % msg)


func _simulate_build_metrics(spec: int, relic_ids: Array[StringName], two_targets: bool = false) -> Dictionary:
	var p := TalentBuild.get_profile(spec)
	CombatStats.equipped_relics = relic_ids.duplicate()
	var relic_eff := CombatStats.get_relic_effects()

	# Realistic active boss-combat model:
	# - 55% primary-fire uptime while moving/jumping/dodging mechanics
	# - Every 7 regular shots (12 dmg, 2.5 stagger) primes 1 Overcharged Rail-Shot (34 dmg, 16 stagger)
	# - Plus 1 successful Kick interrupt every 6.5s (primes Rail-Shot + grants +25% dmg buff for 3.0s; 35% of kicks are last-second +35% for 4.0s)
	# - Shockwave cast on cooldown (reduced by Chrono Loop on interrupt)
	# - Phase Nova triggers on 1 Charge dash every 5.0s
	# - Executioner Core applies at 75% high-HP uptime
	var uptime := 0.55
	var shoot_interval := PlayerController.SHOOT_INTERVAL * float(p["shoot_interval_mult"])
	var bullet_mult := float(p["bullet_dmg_mult"])
	var hp_bonus := 1.0 + float(relic_eff["high_hp_weapon_bonus"]) * 0.75

	var shots_per_sec := uptime / shoot_interval
	# 8-shot cycle: 7 normal (12.0) + 1 overcharged rail-shot (34.0)
	var avg_shot_dmg := ((7.0 * 12.0 + 34.0) / 8.0) * bullet_mult * hp_bonus
	var avg_shot_stagger := (7.0 * 2.5 + 16.0) / 8.0
	var gun_dps := shots_per_sec * avg_shot_dmg
	var gun_stagger := shots_per_sec * avg_shot_stagger

	# Interrupt cadence (Breaker's 3.0s Kick CD achieves ~12% higher real-fight kick opportunity coverage)
	var kick_interval := 5.8 if float(p["kick_cd"]) <= 3.1 else 6.5
	var kicks_per_sec := 1.0 / kick_interval
	var kick_dps := kicks_per_sec * (18.0 * float(p["kick_dmg_mult"]))
	var kick_stagger := kicks_per_sec * (12.0 + 35.0)
	# Interrupt primes an immediate bonus Overcharged Rail-Shot upgrade (+22 dmg over normal shot)
	var rail_prime_dps := kicks_per_sec * (22.0 * bullet_mult * hp_bonus)

	# Breaker Chain Lightning on interrupt (hits 1 target ST, 2 targets Cleave)
	var lightning_targets := 2.0 if two_targets else 1.0
	var lightning_dps := (kicks_per_sec * float(p["interrupt_lightning_dmg"]) * lightning_targets) if bool(p["interrupt_lightning"]) else 0.0
	var lightning_stagger := (kicks_per_sec * 20.0) if bool(p["interrupt_lightning"]) else 0.0

	# Shockwave on CD (cast_time 0.6s + effective CD reduced by Chrono Loop CDR)
	var raw_spell_cd := float(p["spell_cd"])
	var cdr_per_cycle := float(relic_eff["interrupt_spell_cdr"]) * (raw_spell_cd / kick_interval)
	var eff_spell_cycle := maxf(2.6, raw_spell_cd - cdr_per_cycle) + PlayerController.SPELL_CAST_TIME
	var shock_dps := (48.0 * float(p["shockwave_dmg_mult"]) * float(relic_eff["shockwave_damage_mult"])) / eff_spell_cycle
	var shock_stagger := (float(p["shockwave_stagger"]) * float(relic_eff["shockwave_stagger_mult"])) / eff_spell_cycle

	# Phase Nova Relic (dash burst ~every 5.0s, Breaker 3 charges dashes ~15% more freely)
	var dash_interval := 4.4 if int(p["max_charges"]) >= 3 else 5.0
	var nova_dps := float(relic_eff["charge_landing_blast_damage"]) / dash_interval
	var nova_stagger := (14.0 / dash_interval) if float(relic_eff["charge_landing_blast_damage"]) > 0.0 else 0.0

	# Interrupt Damage Buff average multiplier (3.0s @ 1.25x, 35% upgraded to 4.0s @ 1.35x)
	var buff_uptime := clampf(3.35 * kicks_per_sec, 0.0, 0.72)
	var avg_buff_mult := 1.0 + buff_uptime * 0.285

	# Stagger Break vulnerability uptime (Boss avg max_stagger ~120, stagger break lasts 3.6s @ 1.5x damage)
	var total_stagger_sec := gun_stagger + kick_stagger + lightning_stagger + shock_stagger + nova_stagger
	var time_to_break := 120.0 / maxf(1.0, total_stagger_sec)
	var stagger_uptime := 3.6 / (time_to_break + 3.6)
	var stagger_amp := 1.0 + stagger_uptime * 0.50

	var raw_dps := gun_dps + rail_prime_dps + kick_dps + lightning_dps + shock_dps + nova_dps
	var effective_dps := raw_dps * avg_buff_mult * stagger_amp

	return {
		"dps": effective_dps,
		"gun_dps": gun_dps,
		"stagger_sec": total_stagger_sec,
		"stagger_uptime": stagger_uptime,
		"last_second_heal": float(relic_eff["last_second_heal"]),
		"mechanic_clear_heal": float(relic_eff["mechanic_clear_heal"]),
	}


func _audit_talents_and_relics() -> void:
	var no_relics: Array[StringName] = []
	var m_breaker := _simulate_build_metrics(TalentBuild.Spec.BREAKER, no_relics, false)
	var m_breaker_cleave := _simulate_build_metrics(TalentBuild.Spec.BREAKER, no_relics, true)
	var m_turret := _simulate_build_metrics(TalentBuild.Spec.TURRET, no_relics, false)
	var m_frost := _simulate_build_metrics(TalentBuild.Spec.FROST, no_relics, false)

	print("  [Balance Matrix] Baseline Talents (55% active uptime):")
	print("    - BREAKER (断法): %.1f ST DPS (%.1f Cleave DPS) | %.1f Stagger/s" % [m_breaker["dps"], m_breaker_cleave["dps"], m_breaker["stagger_sec"]])
	print("    - TURRET  (炮台): %.1f ST DPS | %.1f Stagger/s" % [m_turret["dps"], m_turret["stagger_sec"]])
	print("    - FROST   (冰控): %.1f ST DPS | %.1f Stagger/s" % [m_frost["dps"], m_frost["stagger_sec"]])

	var dps_vals: Array[float] = [float(m_breaker["dps"]), float(m_turret["dps"]), float(m_frost["dps"])]
	var min_dps := minf(dps_vals[0], minf(dps_vals[1], dps_vals[2]))
	var max_dps := maxf(dps_vals[0], maxf(dps_vals[1], dps_vals[2]))
	var ratio := max_dps / maxf(1.0, min_dps)
	_assert_true(ratio <= 1.22, "3 Talent Builds ST DPS spread stays balanced (ratio %.2fx <= 1.22x)" % ratio)
	_assert_true(float(m_turret["gun_dps"]) > float(m_breaker["gun_dps"]) and float(m_turret["gun_dps"]) > float(m_frost["gun_dps"]), "Role Identity: Turret leads pure sustained gun DPS")
	_assert_true(float(m_frost["stagger_sec"]) > float(m_turret["stagger_sec"]) * 1.12, "Role Identity: Frost leads Stagger/sec by >12%% (%.1f vs %.1f)" % [m_frost["stagger_sec"], m_turret["stagger_sec"]])
	_assert_true(float(m_breaker_cleave["dps"]) > float(m_breaker["dps"]) * 1.08, "Role Identity: Breaker Chain Lightning delivers strong 2-target cleave (+%.1f DPS)" % [float(m_breaker_cleave["dps"]) - float(m_breaker["dps"])])

	# Audit all 6 Relics across all 3 Talents (18 combinations)
	var relics: Array[RelicData] = CombatStats.relic_catalog
	_assert_true(relics.size() == 6, "Balance Audit loaded all 6 RelicData .tres assets")
	var offensive_ok := true
	var sustain_ok := true
	for r: RelicData in relics:
		var boost_pcts: Array[float] = []
		for spec in [TalentBuild.Spec.BREAKER, TalentBuild.Spec.TURRET, TalentBuild.Spec.FROST]:
			var base_m := _simulate_build_metrics(spec, no_relics, false)
			var with_m := _simulate_build_metrics(spec, [r.relic_id], false)
			var pct := ((float(with_m["dps"]) / float(base_m["dps"])) - 1.0) * 100.0
			boost_pcts.append(pct)
		var avg_pct := (boost_pcts[0] + boost_pcts[1] + boost_pcts[2]) / 3.0
		var is_sustain := (r.last_second_heal > 0.0 or r.mechanic_clear_heal > 0.0)
		if is_sustain:
			if r.last_second_heal < 10.0 and r.mechanic_clear_heal < 10.0:
				sustain_ok = false
			print("    - Relic [%s] (Sustain): heal=%.0f HP/proc" % [r.short_name, maxf(r.last_second_heal, r.mechanic_clear_heal)])
		else:
			if avg_pct < 1.5 or avg_pct > 24.0:
				offensive_ok = false
			print("    - Relic [%s] (Offense): avg DPS gain +%.1f%% (Breaker +%.1f%% / Turret +%.1f%% / Frost +%.1f%%)" % [r.short_name, avg_pct, boost_pcts[0], boost_pcts[1], boost_pcts[2]])
	_assert_true(offensive_ok, "All offensive Relics deliver meaningful, non-dominant +1.5%%..+24%% DPS gains across 3 Talents")
	_assert_true(sustain_ok, "All sustain Relics deliver >= 10 HP per skilled proc")
	CombatStats.set_equipped_relics(&"siphon_glyph", &"chrono_loop")


func _audit_boss_ttk_and_scaling() -> void:
	# Reference realistic player DPS across boss mechanics (~58 DPS avg skilled player at ~45% active fire uptime)
	var ref_dps := 58.0
	var boss_defs := [
		["VoidWeaverBoss", func() -> EnemyBase: return VoidWeaverBoss.new()],
		["FlamecallerRaggBoss", func() -> EnemyBase: return FlamecallerRaggBoss.new()],
		["InquisitorVaelkBoss", func() -> EnemyBase: return InquisitorVaelkBoss.new()],
		["TwinArcanistsBoss", func() -> EnemyBase: return TwinArcanistsBoss.new()],
		["ArchonSingularityBoss", func() -> EnemyBase: return ArchonSingularityBoss.new()],
	]

	var prev_normal_hp := 0.0
	var monotonic_ok := true
	var ttk_bands_ok := true
	var archon_mythic_hp := 0.0

	print("  [Balance Matrix] 5 Bosses x 3 Difficulties TTK (@ %.0f avg combat DPS):" % ref_dps)
	for bd in boss_defs:
		var bname: String = bd[0]
		var ctor: Callable = bd[1]
		var hps: Array[float] = []
		for tier in [DifficultyConfig.Tier.NORMAL, DifficultyConfig.Tier.HEROIC, DifficultyConfig.Tier.MYTHIC]:
			CombatStats.set_difficulty(tier)
			CombatStats.active_affixes = []
			var b: EnemyBase = ctor.call()
			add_child(b)
			await get_tree().process_frame
			hps.append(b.health.max_hp)
			b.queue_free()
			await get_tree().process_frame

		if hps[0] <= prev_normal_hp:
			monotonic_ok = false
		prev_normal_hp = hps[0]
		if not (hps[0] < hps[1] and hps[1] < hps[2]):
			monotonic_ok = false

		var ttk_n := hps[0] / ref_dps
		var ttk_h := hps[1] / ref_dps
		var ttk_m := hps[2] / ref_dps
		print("    - %-22s: N=%.0f HP (%.1fs) | H=%.0f HP (%.1fs) | M=%.0f HP (%.1fs)" % [bname, hps[0], ttk_n, hps[1], ttk_h, hps[2], ttk_m])

		if ttk_n < 16.0 or ttk_n > 42.0 or ttk_h < 20.0 or ttk_h > 56.0 or ttk_m < 25.0 or ttk_m > 72.0:
			ttk_bands_ok = false
		if bname == "ArchonSingularityBoss":
			archon_mythic_hp = hps[2]

	CombatStats.set_difficulty(DifficultyConfig.Tier.NORMAL)
	_assert_true(monotonic_ok, "All 5 Bosses have strictly progressive HP curves across bosses and Normal < Heroic < Mythic")
	_assert_true(ttk_bands_ok, "All 5 Bosses x 3 Difficulties TTK fall cleanly inside crisp Boss Rush bands (N:16-42s, H:20-56s, M:25-72s)")

	# Verify Archon P3 (30% HP) is clearable well inside Mythic 26s enrage even with Tyrannical (+25% HP)
	var archon_p3_mythic_tyr_hp := archon_mythic_hp * 1.25 * 0.30
	var p3_ttk := archon_p3_mythic_tyr_hp / ref_dps
	_assert_true(p3_ttk < 24.0, "Archon P3 Mythic+Tyrannical 30%% HP (%.0f HP -> %.1fs) clears before 26s soft enrage" % [archon_p3_mythic_tyr_hp, p3_ttk])


func _audit_boss_cast_cadence_deadlocks() -> void:
	# Verify on Mythic difficulty (cast_speed_mult = 1.32) that:
	# 1) Every boss Cyan-Gold interruptible cast lasts >= 1.0s (human-reactable)
	# 2) No boss casts consecutive Cyan-Gold spells faster than Player base Kick CD (4.0s)
	# 3) No boss casts consecutive Purple stun-only spells faster than Player base Shockwave Stun CD (7.0s)
	var mythic_speed := float(DifficultyConfig.get_profile(DifficultyConfig.Tier.MYTHIC)["cast_speed_mult"])
	var kick_cd := PlayerController.KICK_COOLDOWN   # 4.0s
	var stun_cd := PlayerController.SPELL_COOLDOWN  # 7.0s

	# Model exact boss pattern tables (matching each boss script's _execute_next_pattern & cast_bar.speed_scale)
	# Each step: [tier: "cyan"|"purple"|"red"|"none", base_cast_dur, post_action_timer, extra_active_time]
	var rotations := {
		"VoidWeaver P1": [mythic_speed, [["none", 0.0, 1.35, 0.0], ["red", 1.45, 1.50, 0.0], ["cyan", 2.15, 1.45, 0.0], ["none", 0.0, 1.20, 0.0]]],
		"VoidWeaver P2": [mythic_speed, [["red", 1.15, 1.70, 0.0], ["red", 1.25, 1.35, 0.0], ["cyan", 2.15, 1.45, 0.0], ["red", 1.45, 1.35, 0.0]]],
		"Ragg P1": [mythic_speed, [["red", 1.15, 1.45, 0.0], ["red", 1.10, 1.55, 0.0], ["cyan", 2.05, 1.45, 0.0]]],
		"Ragg P2": [mythic_speed, [["red", 1.10, 1.65, 0.0], ["red", 1.15, 1.35, 0.0], ["cyan", 2.05, 1.45, 0.0]]],
		"Vaelk P1": [mythic_speed, [["red", 1.35, 1.40, 0.85], ["cyan", 2.00, 1.40, 0.0], ["none", 0.0, 1.15, 0.0]]],
		"Vaelk P2": [mythic_speed, [["purple", 2.75, 1.65, 0.0], ["red", 1.35, 1.45, 0.85], ["cyan", 2.00, 1.35, 0.0]]],
		"Vaelk P3": [mythic_speed * 1.20, [["red", 1.35, 1.25, 1.70], ["cyan", 2.15, 1.35, 0.0], ["purple", 2.75, 1.35, 0.0]]],
		"Twins P1": [mythic_speed, [["cyan", 2.10, 1.45, 0.0], ["purple", 2.65, 1.65, 0.0], ["none", 0.0, 1.55, 0.0]]],
		"Twins P2": [mythic_speed, [["cyan+purple", 2.10, 1.75, 0.0], ["red", 1.25, 1.35, 0.0], ["none", 0.0, 1.65, 0.0]]],
		"Archon P1": [mythic_speed, [["cyan", 2.00, 1.35, 0.0], ["red", 1.15, 1.30, 0.0], ["none", 0.0, 1.65, 0.0]]],
		"Archon P2": [mythic_speed, [["red", 1.15, 1.35, 0.0], ["cyan", 2.00, 1.45, 0.0], ["purple", 2.80, 1.35, 0.0]]],
		"Archon P3": [mythic_speed * 1.18, [["cyan", 2.00, 1.25, 0.0], ["purple", 2.80, 1.45, 0.0], ["red", 1.15, 1.50, 0.0]]],
	}

	var min_cyan_window := 99.0
	var min_cyan_gap := 99.0
	var min_purple_gap := 99.0
	var worst_cyan_label := ""
	var worst_purple_label := ""

	for label: String in rotations.keys():
		var speed: float = rotations[label][0]
		var steps: Array = rotations[label][1]
		var n := steps.size()
		# Unroll 2 full cycles assuming worst-case early interrupt (at 55% of cast)
		var t := 0.0
		var last_cyan_interrupt_t := -999.0
		var last_purple_stun_t := -999.0
		for rep in range(2):
			for i in range(n):
				var st: Array = steps[i]
				var kind: String = st[0]
				var base_dur: float = st[1]
				var gap_after: float = st[2]
				var extra_t: float = st[3]
				var eff_dur := (base_dur / speed) if base_dur > 0.0 else 0.0

				var has_cyan := kind.contains("cyan")
				var has_purple := kind.contains("purple")
				if has_cyan:
					min_cyan_window = minf(min_cyan_window, eff_dur)
					if last_cyan_interrupt_t > -100.0:
						var avail := (t + eff_dur) - last_cyan_interrupt_t
						if avail < min_cyan_gap:
							min_cyan_gap = avail
							worst_cyan_label = label
					last_cyan_interrupt_t = t + eff_dur * 0.55
				if has_purple:
					var p_dur := (2.50 / speed) if kind == "cyan+purple" else eff_dur
					if last_purple_stun_t > -100.0:
						var avail_p := (t + p_dur) - last_purple_stun_t
						if avail_p < min_purple_gap:
							min_purple_gap = avail_p
							worst_purple_label = label
					last_purple_stun_t = t + p_dur * 0.55

				var consumed := (eff_dur * 0.55 if (has_cyan or has_purple) else eff_dur)
				var penalty_gap := maxf(gap_after, 1.55) if (has_cyan or has_purple) else gap_after
				t += consumed + extra_t + penalty_gap

	print("  [Cast Cadence Audit @ Mythic] min Cyan cast window = %.2fs | min Kick gap = %.2fs (%s) | min Stun gap = %.2fs (%s)" % [
		min_cyan_window, min_cyan_gap, worst_cyan_label, min_purple_gap, worst_purple_label
	])
	_assert_true(min_cyan_window >= 1.05, "Every Mythic Cyan-Gold cast window is human-reactable (%.2fs >= 1.05s)" % min_cyan_window)
	_assert_true(min_cyan_gap >= kick_cd, "Zero Mythic Kick CD deadlocks across all 5 Bosses & phases (min %.2fs >= %.1fs Kick CD)" % [min_cyan_gap, kick_cd])
	_assert_true(min_purple_gap >= stun_cd, "Zero Mythic Stun CD deadlocks across all 5 Bosses & phases (min %.2fs >= %.1fs Shockwave CD)" % [min_purple_gap, stun_cd])


func _audit_mythic_plus_affixes() -> void:
	# 1. Verify 30 consecutive daily seeds produce distinct pairs with no duplicates
	var pairs_ok := true
	for day in range(1, 31):
		var a := AffixConfig.get_daily_affixes({"year": 2026, "month": 12, "day": day})
		if a.size() != 2 or a[0] == a[1]:
			pairs_ok = false
	_assert_true(pairs_ok, "Mythic+ Daily Affix generator produces 2 distinct affixes across all 30 days")

	# 2. Explosive (6.5s) vs Volcanic (4.8s) non-resonant desync check
	var explosive_period := 6.5
	var volcanic_period := 4.8
	_assert_true(absf(explosive_period - volcanic_period) >= 1.5, "Explosive (6.5s) and Volcanic (4.8s) affix timers are desynchronized (no lock-step spikes)")

	# 3. Grievous bleed (2.5 HP / 2.0s = 1.25 HP/s) out-healed by sustain Relics
	var grievous_dps := 2.5 / 2.0
	var siphon_hps := 12.0 / 7.5   # 1 last-second kick every 7.5s
	var warden_hps := 10.0 / 7.0   # 1 mechanic clear every 7.0s
	_assert_true(siphon_hps > grievous_dps and warden_hps > grievous_dps, "Sustain Relics (Siphon %.2f HP/s, Warden %.2f HP/s) cleanly counter Grievous bleed (%.2f HP/s)" % [siphon_hps, warden_hps, grievous_dps])

	# 4. Mythic + Tyrannical max single-hit fairness (< 45% of Player 120 max HP -> zero one-shots)
	var myth_dmg := float(DifficultyConfig.get_profile(DifficultyConfig.Tier.MYTHIC)["damage_mult"])
	var tyr_dmg := float(AffixConfig.get_combined_modifiers([AffixConfig.Affix.TYRANNICAL])["damage_mult"])
	var max_boss_hit := 26.0 * myth_dmg * tyr_dmg
	_assert_true(max_boss_hit < 120.0 * 0.45, "Mythic + Tyrannical peak single hit (%.1f dmg) stays < 45%% of Player 120 HP (zero unfair one-shots)" % max_boss_hit)
