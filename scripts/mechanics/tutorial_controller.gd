class_name TutorialController
extends Node2D
## 3-Step Interactive Hands-On Tutorial (Zero wall-of-text onboarding):
## Step 1: Zero Contact Damage — Walk or Charge directly THROUGH the Red Dummy to the target zone.
## Step 2: Interrupt Kick — Break the Cyan-Gold Cast Bar with L / Right-Click.
## Step 3: Stun Shockwave — Break the Purple Stun-Only Cast Bar with Q / U.

signal step_advanced(new_step: int)
signal tutorial_completed()

enum Step {
	PASS_THROUGH,
	KICK_CYAN,
	STUN_PURPLE,
	COMPLETED,
}

var current_step: Step = Step.PASS_THROUGH
var active_dummy: TrainingDummy = null
var _player: PlayerController = null
var _entities_root: Node2D = null
var _goal_x: float = 820.0
var _floor_y: float = 638.0
var _pulse: float = 0.0


func start(player: PlayerController, entities_root: Node2D, floor_y: float = 638.0) -> void:
	_player = player
	_entities_root = entities_root
	_floor_y = floor_y
	if not GameEvents.player_interrupt_succeeded.is_connected(_on_player_interrupt_succeeded):
		GameEvents.player_interrupt_succeeded.connect(_on_player_interrupt_succeeded)
	_begin_step(Step.PASS_THROUGH)


func _exit_tree() -> void:
	if GameEvents.player_interrupt_succeeded.is_connected(_on_player_interrupt_succeeded):
		GameEvents.player_interrupt_succeeded.disconnect(_on_player_interrupt_succeeded)


func _clear_dummy() -> void:
	if active_dummy != null and is_instance_valid(active_dummy):
		active_dummy.queue_free()
	active_dummy = null


func _begin_step(step: Step) -> void:
	current_step = step
	_clear_dummy()
	step_advanced.emit(step)

	match step:
		Step.PASS_THROUGH:
			active_dummy = TrainingDummy.new()
			active_dummy.name = "TutorialDummy"
			active_dummy.configure_dummy("教学木桩·无接触伤害", SpellData.CastTier.UNINTERRUPTIBLE, "无接触碰撞!", 4.0, false)
			active_dummy.global_position = Vector2(600.0, _floor_y - 34.0)
			_entities_root.add_child(active_dummy)
			_goal_x = 800.0
			CombatFeel.spawn_text(Vector2(640.0, 210.0), "教学 1/3：直接穿身或 Shift 冲锋穿过木桩到右侧光区（零接触掉血!）", Color(0.38, 0.92, 1.0), 1.3)
		Step.KICK_CYAN:
			active_dummy = TrainingDummy.new()
			active_dummy.name = "TutorialDummy"
			active_dummy.configure_dummy("教学木桩·青金条", SpellData.CastTier.INTERRUPTIBLE, "按 L / 右键踢断!", 3.2, false)
			active_dummy.global_position = Vector2(760.0, _floor_y - 34.0)
			_entities_root.add_child(active_dummy)
			active_dummy._recast_timer = 0.25
			CombatFeel.spawn_text(Vector2(640.0, 210.0), "教学 2/3：贴近木桩，在青金读条时按 L 或 鼠标右键 踢断!", Color(1.0, 0.86, 0.28), 1.3)
		Step.STUN_PURPLE:
			active_dummy = TrainingDummy.new()
			active_dummy.name = "TutorialDummy"
			active_dummy.configure_dummy("教学木桩·紫条", SpellData.CastTier.STUNNABLE_ONLY, "按 Q / U 击晕波打断!", 3.4, false)
			active_dummy.global_position = Vector2(640.0, _floor_y - 34.0)
			_entities_root.add_child(active_dummy)
			active_dummy._recast_timer = 0.25
			CombatFeel.spawn_text(Vector2(640.0, 210.0), "教学 3/3：紫条免疫普通踢断! 按 Q 或 U 读条《奥术震荡波》强行击晕!", Color(0.84, 0.45, 1.0), 1.3)
		Step.COMPLETED:
			SaveManager.mark_tutorial_completed()
			SfxSynth.play(&"boss_defeat", 0.02, 1.5)
			CombatVfx.spawn_stagger_break(_player.global_position if _player != null else Vector2(640.0, 500.0))
			tutorial_completed.emit()
	queue_redraw()


func _physics_process(delta: float) -> void:
	_pulse += delta * 5.0
	if current_step == Step.PASS_THROUGH and _player != null and is_instance_valid(_player):
		if _player.global_position.x >= _goal_x:
			SfxSynth.play(&"interrupt", 0.04, 1.0)
			CombatVfx.spawn_burst(Vector2(_goal_x, _floor_y - 44.0), Color(0.35, 1.0, 0.72), 16, 120.0, 320.0)
			_begin_step(Step.KICK_CYAN)
	queue_redraw()


func _on_player_interrupt_succeeded(target: Node2D, _spell_name: String) -> void:
	if target != active_dummy:
		return
	if current_step == Step.KICK_CYAN:
		_begin_step(Step.STUN_PURPLE)
	elif current_step == Step.STUN_PURPLE:
		_begin_step(Step.COMPLETED)


func get_step_prompt() -> String:
	match current_step:
		Step.PASS_THROUGH:
			return "步骤 1/3 [零接触伤害]：向右跑动或按 Shift 冲锋，直接穿过木桩到达绿色目标区!"
		Step.KICK_CYAN:
			return "步骤 2/3 [踢断青金条]：靠近木桩，待头顶出现青金读条后按 L 或 鼠标右键 踢断!"
		Step.STUN_PURPLE:
			return "步骤 3/3 [击晕破紫条]：紫条免疫踢断! 靠近木桩按 Q 或 U 释放《奥术震荡波》击晕打断!"
		_:
			return "新手教学已完成! 按 1-7 进入实战试炼，或按 Esc 返回试炼大厅"


func _draw() -> void:
	var font := ThemeDB.fallback_font
	# Top objective banner
	var box := Rect2(290.0, 124.0, 700.0, 44.0)
	var accent := Color(0.24, 0.98, 0.48) if current_step == Step.COMPLETED else Color(1.0, 0.86, 0.32)
	draw_rect(box, Color(0.05, 0.08, 0.14, 0.92))
	draw_rect(box, accent, false, 2.0)
	if font != null:
		draw_string(font, box.position + Vector2(0.0, 28.0), get_step_prompt(), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, accent)

	# Step 1 Pass-Through Goal Zone on right side of dummy (vivid emerald green matching copy)
	if current_step == Step.PASS_THROUGH:
		var a := 0.24 + 0.14 * sin(_pulse)
		var goal_rect := Rect2(_goal_x - 36.0, _floor_y - 110.0, 72.0, 110.0)
		draw_rect(goal_rect, Color(0.16, 0.96, 0.40, a))
		draw_rect(goal_rect, Color(0.24, 1.0, 0.48), false, 2.8)
		if font != null:
			draw_string(font, Vector2(_goal_x - 50.0, _floor_y - 118.0), "穿身到达此区", HORIZONTAL_ALIGNMENT_CENTER, 100.0, 12, Color(0.32, 1.0, 0.54))
