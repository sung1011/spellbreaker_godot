extends Node

signal floating_text_requested(world_pos: Vector2, text: String, color: Color, scale_mult: float)
signal camera_shake_requested(intensity: float, duration: float)
signal boss_registered(boss: Node2D)
signal boss_unregistered(boss: Node2D)
signal player_interrupt_succeeded(target: Node2D, spell_name: String)
signal player_damaged(current_hp: float, max_hp: float)
signal player_died()
signal encounter_cleared(encounter_name: String)
signal arena_phase_changed(phase: int)
