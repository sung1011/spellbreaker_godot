class_name SpellData
extends Resource

@export var id: StringName = &""
@export var display_name: String = "Spell"
@export var cast_time: float = 1.6
@export var interruptible: bool = true
@export var requires_stun_to_interrupt: bool = false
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
	p_requires_stun: bool = false
) -> SpellData:
	var spell := SpellData.new()
	spell.id = p_id
	spell.display_name = p_name
	spell.cast_time = p_cast_time
	spell.interruptible = p_interruptible
	spell.requires_stun_to_interrupt = p_requires_stun
	spell.damage = p_damage
	spell.stagger_on_interrupt = p_stagger_on_interrupt
	if p_requires_stun:
		spell.bar_color = Color(0.76, 0.36, 1.0)
	elif p_interruptible:
		spell.bar_color = Color(0.22, 0.86, 1.0)
	else:
		spell.bar_color = Color(1.0, 0.24, 0.36)
	return spell
