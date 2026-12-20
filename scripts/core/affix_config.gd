class_name AffixConfig
extends Object
## Mythic+ Weekly/Daily Challenge Affix definitions & deterministic daily rotation.

enum Affix {
	TYRANNICAL, ## Boss HP +25%, Enemy Damage +15%
	EXPLOSIVE,  ## Periodically spawns interruptible/killable Explosive Orbs
	VOLCANIC,   ## Periodically erupts Volcanic plumes beneath player's feet
	GRIEVOUS,   ## Bleeds player while below 80% HP until healed above threshold
}

const PROFILES := {
	Affix.TYRANNICAL: {
		"id": Affix.TYRANNICAL,
		"code": "tyrannical",
		"name": "残暴",
		"desc": "Boss血量+25% 伤害+15%",
		"color": Color(1.0, 0.36, 0.36),
	},
	Affix.EXPLOSIVE: {
		"id": Affix.EXPLOSIVE,
		"code": "explosive",
		"name": "易爆",
		"desc": "定时刷可踢断易爆球",
		"color": Color(1.0, 0.78, 0.24),
	},
	Affix.VOLCANIC: {
		"id": Affix.VOLCANIC,
		"code": "volcanic",
		"name": "火山",
		"desc": "脚下定时喷发熔岩柱",
		"color": Color(1.0, 0.48, 0.18),
	},
	Affix.GRIEVOUS: {
		"id": Affix.GRIEVOUS,
		"code": "grievous",
		"name": "重伤",
		"desc": "低于80%血量持续流血",
		"color": Color(0.88, 0.32, 0.96),
	},
}


static func get_profile(affix_id: int) -> Dictionary:
	return PROFILES.get(affix_id, PROFILES[Affix.TYRANNICAL])


static func get_daily_affixes(date_dict: Dictionary = {}) -> Array[int]:
	var d := date_dict if not date_dict.is_empty() else Time.get_date_dict_from_system()
	var y := int(d.get("year", 2026))
	var m := int(d.get("month", 1))
	var day := int(d.get("day", 1))
	var seed_val := y * 10000 + m * 100 + day
	var first := posmod(seed_val, 4)
	var second := posmod(first + 1 + posmod(seed_val / 7, 3), 4)
	var out: Array[int] = [first, second]
	out.sort()
	return out


static func get_daily_date_label(date_dict: Dictionary = {}) -> String:
	var d := date_dict if not date_dict.is_empty() else Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d.get("year", 2026)), int(d.get("month", 1)), int(d.get("day", 1))]


static func get_combined_modifiers(active_affixes: Array[int]) -> Dictionary:
	var has_tyr := active_affixes.has(Affix.TYRANNICAL)
	return {
		"hp_mult": 1.25 if has_tyr else 1.0,
		"damage_mult": 1.15 if has_tyr else 1.0,
		"has_tyrannical": has_tyr,
		"has_explosive": active_affixes.has(Affix.EXPLOSIVE),
		"has_volcanic": active_affixes.has(Affix.VOLCANIC),
		"has_grievous": active_affixes.has(Affix.GRIEVOUS),
	}


static func format_affix_names(active_affixes: Array[int]) -> String:
	if active_affixes.is_empty():
		return "无词缀"
	var parts := PackedStringArray()
	for aid: int in active_affixes:
		parts.append(str(get_profile(aid)["name"]))
	return " + ".join(parts)
