class_name RelicData
extends Resource
## Data-driven Relic / Glyph resource (.tres) providing build-defining raid perks.

@export var relic_id: StringName = &""
@export var display_name: String = "未命名圣物"
@export var short_name: String = "圣物"
@export var description: String = ""
@export var accent_color: Color = Color(0.35, 0.90, 1.0)

@export var last_second_heal: float = 0.0
@export var charge_landing_blast_damage: float = 0.0
@export var shockwave_stagger_mult: float = 1.0
@export var shockwave_damage_mult: float = 1.0
@export var interrupt_spell_cdr: float = 0.0
@export var high_hp_weapon_bonus: float = 0.0
@export var mechanic_clear_heal: float = 0.0
