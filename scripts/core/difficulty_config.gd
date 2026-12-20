class_name DifficultyConfig
extends Object
## MMO-style Raid Difficulty Tiers (Normal / Heroic / Mythic).

enum Tier {
	NORMAL,
	HEROIC,
	MYTHIC,
}


static func get_profile(tier: int) -> Dictionary:
	match tier:
		Tier.HEROIC:
			return {
				"tier": Tier.HEROIC,
				"name": "英雄",
				"code": "HEROIC",
				"hp_mult": 1.30,
				"cast_speed_mult": 1.18,
				"damage_mult": 1.25,
				"soak_time_mult": 0.85,
				"color": Color(0.32, 0.76, 1.0),
			}
		Tier.MYTHIC:
			return {
				"tier": Tier.MYTHIC,
				"name": "史诗",
				"code": "MYTHIC",
				"hp_mult": 1.60,
				"cast_speed_mult": 1.32,
				"damage_mult": 1.50,
				"soak_time_mult": 0.72,
				"color": Color(0.86, 0.38, 1.0),
			}
		_:
			return {
				"tier": Tier.NORMAL,
				"name": "普通",
				"code": "NORMAL",
				"hp_mult": 1.0,
				"cast_speed_mult": 1.0,
				"damage_mult": 1.0,
				"soak_time_mult": 1.0,
				"color": Color(0.36, 0.90, 0.62),
			}


static func next_tier(current_tier: int) -> int:
	return (current_tier + 1) % 3
