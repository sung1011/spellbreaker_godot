class_name SpellData
extends Resource

enum CastTier {
	INTERRUPTIBLE,    ## Cyan-Gold: countered by Kick or Stun
	STUNNABLE_ONLY,   ## Violet Purple: immune to Kick, requires Stun
	UNINTERRUPTIBLE,  ## Crimson Red: dodge/reposition
}

@export var id: StringName = &""
@export var display_name: String = "Spell"
@export var cast_time: float = 1.6
@export var interruptible: bool = true
@export var requires_stun_to_interrupt: bool = false
@export var is_channel: bool = false
@export var channel_tick_interval: float = 0.5
@export var last_second_window: float = 0.35
@export var damage: float = 20.0
@export var stagger_on_interrupt: float = 35.0
@export var bar_color: Color = Color(0.22, 0.85, 1.0)


static func create(
	p_id: StringName,
	p_name: String,
	p_cast_time: float,
	p_interruptible: bool,
	p_damage: float = 20.0,
	p_stagger_on_interrupt: float = 35.0,
	p_requires_stun: bool = false,
	p_is_channel: bool = false
) -> SpellData:
	var spell := SpellData.new()
	spell.id = p_id
	spell.display_name = p_name
	spell.cast_time = p_cast_time
	spell.interruptible = p_interruptible
	spell.requires_stun_to_interrupt = p_requires_stun
	spell.is_channel = p_is_channel
	spell.damage = p_damage
	spell.stagger_on_interrupt = p_stagger_on_interrupt
	if p_requires_stun:
		spell.bar_color = Color(0.76, 0.36, 1.0)
	elif p_interruptible:
		spell.bar_color = Color(0.22, 0.86, 1.0)
	else:
		spell.bar_color = Color(1.0, 0.24, 0.36)
	return spell


func get_cast_tier() -> CastTier:
	if requires_stun_to_interrupt:
		return CastTier.STUNNABLE_ONLY
	if interruptible:
		return CastTier.INTERRUPTIBLE
	return CastTier.UNINTERRUPTIBLE


func get_display_color(colorblind: bool = false) -> Color:
	if not colorblind:
		return bar_color
	# Okabe-Ito high-contrast colorblind-safe palette paired with ! / S / X badges
	match get_cast_tier():
		CastTier.INTERRUPTIBLE:
			return Color("009e73") if is_channel else Color("0072b2")  # Vivid Blue
		CastTier.STUNNABLE_ONLY:
			return Color("e69f00")  # High-contrast Amber Orange
		_:
			return Color("cc79a7")  # Distinct Magenta-Rose
