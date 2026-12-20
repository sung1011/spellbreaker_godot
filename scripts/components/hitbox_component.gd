class_name HitboxComponent
extends Area2D

signal target_hit(hurtbox: HurtboxComponent)

@export var one_shot_per_target: bool = true

var attack: CombatAttack = null
var _hit_ids: Dictionary = {}


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func arm(new_attack: CombatAttack) -> void:
	attack = new_attack
	_hit_ids.clear()
	monitoring = true
	# Also check already overlapping hurtboxes immediately when armed.
	for area in get_overlapping_areas():
		_try_hit_area(area)


func disarm() -> void:
	monitoring = false
	_hit_ids.clear()


func _on_area_entered(area: Area2D) -> void:
	_try_hit_area(area)


func _try_hit_area(area: Area2D) -> void:
	if not monitoring or attack == null:
		return
	if not (area is HurtboxComponent):
		return
	var hurtbox := area as HurtboxComponent
	if one_shot_per_target:
		var key := hurtbox.get_instance_id()
		if _hit_ids.has(key):
			return
		_hit_ids[key] = true
	if hurtbox.receive_hit(attack):
		target_hit.emit(hurtbox)
