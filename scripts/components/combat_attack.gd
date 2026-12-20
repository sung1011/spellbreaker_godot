class_name CombatAttack
extends RefCounted

var damage: float = 10.0
var stagger_damage: float = 0.0
var can_interrupt: bool = false
var stun_duration: float = 0.0
var knockback: Vector2 = Vector2.ZERO
var source: Node2D = null
var tag: StringName = &""


static func make(
	p_damage: float,
	p_source: Node2D = null,
	p_stagger_damage: float = 0.0,
	p_can_interrupt: bool = false,
	p_stun_duration: float = 0.0,
	p_knockback: Vector2 = Vector2.ZERO,
	p_tag: StringName = &""
) -> CombatAttack:
	var atk := CombatAttack.new()
	atk.damage = p_damage
	atk.source = p_source
	atk.stagger_damage = p_stagger_damage
	atk.can_interrupt = p_can_interrupt
	atk.stun_duration = p_stun_duration
	atk.knockback = p_knockback
	atk.tag = p_tag
	return atk
