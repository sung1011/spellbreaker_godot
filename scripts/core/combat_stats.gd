extends Node
## MMO-style live combat telemetry, difficulty state, and post-encounter scorecard.

const RELIC_PATHS: Array[String] = [
	"res://data/relics/01_siphon_glyph.tres",
	"res://data/relics/02_phase_nova.tres",
	"res://data/relics/03_breaker_seal.tres",
	"res://data/relics/04_chrono_loop.tres",
	"res://data/relics/05_executioner_core.tres",
	"res://data/relics/06_raid_warden.tres",
]

var difficulty_tier: int = DifficultyConfig.Tier.NORMAL
var talent_spec: int = TalentBuild.Spec.BREAKER
var pending_encounter_mode: int = -1
var pending_campaign_act: int = 0 # 0 = direct arena/boss rush, 1..5 = full scrolling campaign act
var pending_menu_view: StringName = &"title" # &"title", &"map", &"boss_rush"

var relic_catalog: Array[RelicData] = []
var equipped_relics: Array[StringName] = [&"siphon_glyph", &"chrono_loop"]
var active_affixes: Array[int] = []
var affix_preset_idx: int = 0

var encounter_active: bool = false
var elapsed_time: float = 0.0
var total_player_damage: float = 0.0
var interrupts_succeeded: int = 0
var interrupts_whiffed: int = 0
var last_second_interrupts: int = 0
var missed_interrupts: int = 0
var stuns_landed: int = 0
var times_damaged: int = 0
var soaks_completed: int = 0
var pillar_crashes: int = 0
var tethers_broken: int = 0
var perfect_dashes: int = 0
var mechanic_failures: int = 0
var practice_phase_jump_used: bool = false
var combat_log: Array[Dictionary] = []

const ATTACK_LABELS := {
	&"void_bolt": "虚空箭",
	&"void_beam": "虚空激光",
	&"void_meteor": "虚空陨石",
	&"vaelk_charge": "审判冲锋",
	&"vaelk_cone": "圣焰顺劈",
	&"soak_explode": "符文塔失守爆炸",
	&"priest_smite": "祭司暗影惩击",
	&"ragg_fire_ring": "熔岩火圈",
	&"ragg_nova": "炼狱新星",
	&"imp_detonate": "火灵自爆",
	&"tether_detonate": "能量连线引爆",
	&"solar_volley": "日冕齐射",
	&"solar_pillar": "日蚀光柱",
	&"lunar_nova": "月蚀新星",
	&"singularity_decree": "奇点裁决",
	&"singularity_laser_wall": "扫荡光墙",
	&"singularity_collapse": "时空奇点震荡",
	&"mirror_bolt": "镜像齐射",
	&"explosive_orb": "易爆火球引爆",
	&"volcanic_plume": "火山喷发",
	&"grievous_bleed": "重伤流血",
}


func _ready() -> void:
	_load_relic_catalog()
	GameEvents.player_damage_dealt.connect(_on_player_damage_dealt)
	GameEvents.player_interrupt_succeeded.connect(_on_interrupt_succeeded)
	GameEvents.player_interrupt_whiffed.connect(_on_interrupt_whiffed)
	GameEvents.player_last_second_interrupt.connect(_on_last_second_interrupt)
	GameEvents.player_stun_landed.connect(_on_stun_landed)
	GameEvents.player_perfect_dash.connect(_on_perfect_dash)
	GameEvents.encounter_cleared.connect(func(_name: String) -> void: encounter_active = false)
	GameEvents.player_died.connect(func() -> void: encounter_active = false)


func _load_relic_catalog() -> void:
	relic_catalog.clear()
	for path: String in RELIC_PATHS:
		var r := load(path) as RelicData
		if r != null:
			relic_catalog.append(r)


func get_relic_by_id(relic_id: StringName) -> RelicData:
	for r: RelicData in relic_catalog:
		if r.relic_id == relic_id:
			return r
	return null


func set_equipped_relics(slot0: StringName, slot1: StringName) -> void:
	if relic_catalog.is_empty():
		_load_relic_catalog()
	var valid0 := slot0 if get_relic_by_id(slot0) != null else (relic_catalog[0].relic_id if relic_catalog.size() > 0 else &"")
	var valid1 := slot1 if get_relic_by_id(slot1) != null else (relic_catalog[1].relic_id if relic_catalog.size() > 1 else &"")
	if valid1 == valid0 and relic_catalog.size() > 1:
		for r: RelicData in relic_catalog:
			if r.relic_id != valid0:
				valid1 = r.relic_id
				break
	equipped_relics = [valid0, valid1]


func cycle_relic_slot(slot_idx: int) -> RelicData:
	if relic_catalog.is_empty():
		_load_relic_catalog()
	if relic_catalog.is_empty():
		return null
	slot_idx = clampi(slot_idx, 0, 1)
	var other_id: StringName = equipped_relics[1 - slot_idx]
	var cur_id: StringName = equipped_relics[slot_idx]
	var cur_i := 0
	for i in range(relic_catalog.size()):
		if relic_catalog[i].relic_id == cur_id:
			cur_i = i
			break
	for step in range(1, relic_catalog.size() + 1):
		var cand: RelicData = relic_catalog[(cur_i + step) % relic_catalog.size()]
		if cand.relic_id != other_id:
			equipped_relics[slot_idx] = cand.relic_id
			return cand
	return relic_catalog[cur_i]


func get_equipped_relic_data() -> Array[RelicData]:
	var out: Array[RelicData] = []
	for rid: StringName in equipped_relics:
		var r := get_relic_by_id(rid)
		if r != null:
			out.append(r)
	return out


func get_relic_effects() -> Dictionary:
	var eff := {
		"last_second_heal": 0.0,
		"charge_landing_blast_damage": 0.0,
		"shockwave_stagger_mult": 1.0,
		"shockwave_damage_mult": 1.0,
		"interrupt_spell_cdr": 0.0,
		"high_hp_weapon_bonus": 0.0,
		"mechanic_clear_heal": 0.0,
	}
	for r: RelicData in get_equipped_relic_data():
		eff["last_second_heal"] += r.last_second_heal
		eff["charge_landing_blast_damage"] += r.charge_landing_blast_damage
		eff["shockwave_stagger_mult"] *= r.shockwave_stagger_mult
		eff["shockwave_damage_mult"] *= r.shockwave_damage_mult
		eff["interrupt_spell_cdr"] += r.interrupt_spell_cdr
		eff["high_hp_weapon_bonus"] += r.high_hp_weapon_bonus
		eff["mechanic_clear_heal"] += r.mechanic_clear_heal
	return eff


func set_affixes(affix_list: Array[int]) -> void:
	active_affixes.clear()
	for aid: int in affix_list:
		if not active_affixes.has(aid):
			active_affixes.append(aid)
	active_affixes.sort()


func clear_affixes() -> void:
	active_affixes.clear()
	affix_preset_idx = 0


func apply_daily_affixes(date_dict: Dictionary = {}) -> Array[int]:
	var daily := AffixConfig.get_daily_affixes(date_dict)
	set_affixes(daily)
	affix_preset_idx = 1
	return active_affixes


func cycle_affix_preset() -> String:
	affix_preset_idx = (affix_preset_idx + 1) % 5
	match affix_preset_idx:
		0:
			active_affixes.clear()
		1:
			set_affixes(AffixConfig.get_daily_affixes())
		2:
			set_affixes([AffixConfig.Affix.TYRANNICAL, AffixConfig.Affix.EXPLOSIVE])
		3:
			set_affixes([AffixConfig.Affix.VOLCANIC, AffixConfig.Affix.GRIEVOUS])
		4:
			set_affixes([AffixConfig.Affix.TYRANNICAL, AffixConfig.Affix.EXPLOSIVE, AffixConfig.Affix.VOLCANIC, AffixConfig.Affix.GRIEVOUS])
	return get_affix_preset_label()


func get_affix_preset_label() -> String:
	if active_affixes.is_empty():
		return "大秘境词缀：关闭"
	if affix_preset_idx == 1:
		return "今日词缀 (%s)：%s" % [AffixConfig.get_daily_date_label(), AffixConfig.format_affix_names(active_affixes)]
	return "大秘境词缀：%s" % AffixConfig.format_affix_names(active_affixes)


func get_affix_modifiers() -> Dictionary:
	return AffixConfig.get_combined_modifiers(active_affixes)


func _process(delta: float) -> void:
	if encounter_active:
		elapsed_time += delta


func set_difficulty(tier: int) -> void:
	difficulty_tier = clampi(tier, DifficultyConfig.Tier.NORMAL, DifficultyConfig.Tier.MYTHIC)


func cycle_difficulty() -> int:
	difficulty_tier = DifficultyConfig.next_tier(difficulty_tier)
	return difficulty_tier


func get_difficulty_profile() -> Dictionary:
	var base := DifficultyConfig.get_profile(difficulty_tier).duplicate()
	if not active_affixes.is_empty():
		var mods := get_affix_modifiers()
		base["hp_mult"] = float(base["hp_mult"]) * float(mods["hp_mult"])
		base["damage_mult"] = float(base["damage_mult"]) * float(mods["damage_mult"])
	return base


func set_talent(spec: int) -> void:
	talent_spec = clampi(spec, TalentBuild.Spec.BREAKER, TalentBuild.Spec.FROST)


func cycle_talent() -> int:
	talent_spec = TalentBuild.next_spec(talent_spec)
	return talent_spec


func get_talent_profile() -> Dictionary:
	return TalentBuild.get_profile(talent_spec)


func reset(start_immediately: bool = true) -> void:
	encounter_active = start_immediately
	elapsed_time = 0.0
	total_player_damage = 0.0
	interrupts_succeeded = 0
	interrupts_whiffed = 0
	last_second_interrupts = 0
	missed_interrupts = 0
	stuns_landed = 0
	times_damaged = 0
	soaks_completed = 0
	pillar_crashes = 0
	tethers_broken = 0
	perfect_dashes = 0
	mechanic_failures = 0
	practice_phase_jump_used = false
	combat_log.clear()


func _append_log(entry: Dictionary) -> void:
	entry["t"] = elapsed_time
	combat_log.append(entry)
	if combat_log.size() > 48:
		combat_log.remove_at(0)


func format_attack_name(attack_id: StringName) -> String:
	if ATTACK_LABELS.has(attack_id):
		return str(ATTACK_LABELS[attack_id])
	if attack_id == &"":
		return "敌方攻击"
	return String(attack_id)


func record_player_hit(source_id: StringName = &"", damage_amount: float = 0.0, hp_after: float = -1.0) -> void:
	times_damaged += 1
	_append_log({
		"kind": "hit",
		"source": format_attack_name(source_id),
		"amount": damage_amount,
		"hp_after": hp_after,
	})


func record_missed_interrupt(caster_name: String, spell_name: String) -> void:
	missed_interrupts += 1
	_append_log({
		"kind": "missed_cast",
		"caster": caster_name,
		"spell": spell_name,
	})


func record_soak_completed() -> void:
	soaks_completed += 1
	GameEvents.raid_mechanic_completed.emit(&"soak")


func record_pillar_crash() -> void:
	pillar_crashes += 1
	GameEvents.raid_mechanic_completed.emit(&"pillar")


func record_tether_broken() -> void:
	tethers_broken += 1
	GameEvents.raid_mechanic_completed.emit(&"tether")


func record_mechanic_failure(detail: String = "") -> void:
	mechanic_failures += 1
	_append_log({
		"kind": "fail",
		"detail": detail if not detail.is_empty() else "团本机制处理失误",
	})


func _on_player_damage_dealt(amount: float, _is_bonus: bool) -> void:
	if amount > 0.0:
		total_player_damage += amount


func _on_interrupt_succeeded(_target: Node2D, spell_name: String) -> void:
	interrupts_succeeded += 1
	_append_log({"kind": "interrupt", "spell": spell_name, "last_second": false})


func _on_interrupt_whiffed() -> void:
	interrupts_whiffed += 1


func _on_last_second_interrupt(_target: Node2D, spell_name: String) -> void:
	last_second_interrupts += 1
	_append_log({"kind": "interrupt", "spell": spell_name, "last_second": true})


func _on_stun_landed(_target: Node2D, _duration: float) -> void:
	stuns_landed += 1


func _on_perfect_dash(_world_pos: Vector2) -> void:
	perfect_dashes += 1
	_append_log({"kind": "perfect_dash"})


func get_death_recap(limit: int = 4) -> Array[String]:
	var lines: Array[String] = []
	for i in range(combat_log.size() - 1, -1, -1):
		var e: Dictionary = combat_log[i]
		var k := str(e.get("kind", ""))
		var ts := float(e.get("t", 0.0))
		if k == "hit":
			var amt := int(roundf(float(e.get("amount", 0.0))))
			var hp_a := float(e.get("hp_after", -1.0))
			var hp_txt := (" (阵亡)" if hp_a <= 0.0 else " (剩余 %d HP)" % int(ceilf(hp_a))) if hp_a >= 0.0 else ""
			lines.push_front("[%.1fs] 承伤「%s」 -%d HP%s" % [ts, str(e.get("source", "敌方攻击")), amt, hp_txt])
		elif k == "missed_cast":
			lines.push_front("[%.1fs] 漏断「%s」(%s)" % [ts, str(e.get("spell", "")), str(e.get("caster", ""))])
		elif k == "fail":
			lines.push_front("[%.1fs] 机制失误：%s" % [ts, str(e.get("detail", ""))])
		if lines.size() >= limit:
			break
	if lines.is_empty():
		lines.append("暂无详细承伤记录 — 注意观察三色读条与地面红圈预警")
	return lines


func get_combat_highlights() -> Array[String]:
	var lines: Array[String] = []
	lines.append("断法日志：成功 %d | 压哨 %d | 漏断 %d | 闪避 %d | 命中率 %.0f%%" % [
		interrupts_succeeded, last_second_interrupts, missed_interrupts, perfect_dashes, get_interrupt_rate() * 100.0
	])
	if not active_affixes.is_empty():
		lines.append("大秘境词缀挑战达成：%s" % AffixConfig.format_affix_names(active_affixes))
	elif times_damaged == 0 and mechanic_failures == 0:
		lines.append("完美零受击通关！无任何机制失误")
	else:
		var last_hits := get_death_recap(2)
		if not last_hits.is_empty():
			lines.append("复盘提示：" + last_hits[last_hits.size() - 1])
	return lines


func get_dps() -> float:
	if elapsed_time <= 0.001:
		return 0.0
	return total_player_damage / elapsed_time


func get_interrupt_rate() -> float:
	var attempts := interrupts_succeeded + interrupts_whiffed
	if attempts == 0:
		return 1.0
	return float(interrupts_succeeded) / float(attempts)


func get_grade() -> String:
	var score := 0
	if get_interrupt_rate() >= 0.85 and interrupts_succeeded >= 1:
		score += 2
	elif get_interrupt_rate() >= 0.6:
		score += 1
	if times_damaged == 0 and mechanic_failures == 0:
		score += 2
	elif times_damaged <= 2 and mechanic_failures == 0:
		score += 1
	if last_second_interrupts >= 1 or perfect_dashes >= 1 or pillar_crashes >= 1 or soaks_completed >= 1 or tethers_broken >= 1:
		score += 1

	if score >= 4:
		return "S"
	elif score >= 3:
		return "A"
	elif score >= 2:
		return "B"
	return "C"


func get_summary() -> Dictionary:
	var diff := get_difficulty_profile()
	var talent := get_talent_profile()
	return {
		"difficulty_tier": difficulty_tier,
		"difficulty_name": diff["name"],
		"talent_spec": talent_spec,
		"talent_name": talent["name"],
		"affixes": active_affixes.duplicate(),
		"affix_label": AffixConfig.format_affix_names(active_affixes),
		"elapsed_time": elapsed_time,
		"total_damage": total_player_damage,
		"dps": get_dps(),
		"interrupts_succeeded": interrupts_succeeded,
		"interrupts_whiffed": interrupts_whiffed,
		"missed_interrupts": missed_interrupts,
		"interrupt_rate": get_interrupt_rate(),
		"last_second_interrupts": last_second_interrupts,
		"stuns_landed": stuns_landed,
		"times_damaged": times_damaged,
		"soaks_completed": soaks_completed,
		"pillar_crashes": pillar_crashes,
		"tethers_broken": tethers_broken,
		"perfect_dashes": perfect_dashes,
		"mechanic_failures": mechanic_failures,
		"grade": get_grade(),
	}
