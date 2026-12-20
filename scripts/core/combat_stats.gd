extends Node
## MMO-style live combat telemetry, difficulty state, and post-encounter scorecard.

var difficulty_tier: int = DifficultyConfig.Tier.NORMAL
var talent_spec: int = TalentBuild.Spec.BREAKER
var pending_encounter_mode: int = -1

var encounter_active: bool = false
var elapsed_time: float = 0.0
var total_player_damage: float = 0.0
var interrupts_succeeded: int = 0
var interrupts_whiffed: int = 0
var last_second_interrupts: int = 0
var stuns_landed: int = 0
var times_damaged: int = 0
var soaks_completed: int = 0
var pillar_crashes: int = 0
var tethers_broken: int = 0
var mechanic_failures: int = 0


func _ready() -> void:
	GameEvents.player_damage_dealt.connect(_on_player_damage_dealt)
	GameEvents.player_interrupt_succeeded.connect(_on_interrupt_succeeded)
	GameEvents.player_interrupt_whiffed.connect(_on_interrupt_whiffed)
	GameEvents.player_last_second_interrupt.connect(_on_last_second_interrupt)
	GameEvents.player_stun_landed.connect(_on_stun_landed)
	GameEvents.encounter_cleared.connect(func(_name: String) -> void: encounter_active = false)
	GameEvents.player_died.connect(func() -> void: encounter_active = false)


func _process(delta: float) -> void:
	if encounter_active:
		elapsed_time += delta


func set_difficulty(tier: int) -> void:
	difficulty_tier = clampi(tier, DifficultyConfig.Tier.NORMAL, DifficultyConfig.Tier.MYTHIC)


func cycle_difficulty() -> int:
	difficulty_tier = DifficultyConfig.next_tier(difficulty_tier)
	return difficulty_tier


func get_difficulty_profile() -> Dictionary:
	return DifficultyConfig.get_profile(difficulty_tier)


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
	stuns_landed = 0
	times_damaged = 0
	soaks_completed = 0
	pillar_crashes = 0
	tethers_broken = 0
	mechanic_failures = 0


func record_player_hit() -> void:
	times_damaged += 1


func record_soak_completed() -> void:
	soaks_completed += 1


func record_pillar_crash() -> void:
	pillar_crashes += 1


func record_tether_broken() -> void:
	tethers_broken += 1


func record_mechanic_failure() -> void:
	mechanic_failures += 1


func _on_player_damage_dealt(amount: float, _is_bonus: bool) -> void:
	if amount > 0.0:
		total_player_damage += amount


func _on_interrupt_succeeded(_target: Node2D, _spell_name: String) -> void:
	interrupts_succeeded += 1


func _on_interrupt_whiffed() -> void:
	interrupts_whiffed += 1


func _on_last_second_interrupt(_target: Node2D, _spell_name: String) -> void:
	last_second_interrupts += 1


func _on_stun_landed(_target: Node2D, _duration: float) -> void:
	stuns_landed += 1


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
	if last_second_interrupts >= 1 or pillar_crashes >= 1 or soaks_completed >= 1 or tethers_broken >= 1:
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
		"elapsed_time": elapsed_time,
		"total_damage": total_player_damage,
		"dps": get_dps(),
		"interrupts_succeeded": interrupts_succeeded,
		"interrupts_whiffed": interrupts_whiffed,
		"interrupt_rate": get_interrupt_rate(),
		"last_second_interrupts": last_second_interrupts,
		"stuns_landed": stuns_landed,
		"times_damaged": times_damaged,
		"soaks_completed": soaks_completed,
		"pillar_crashes": pillar_crashes,
		"tethers_broken": tethers_broken,
		"mechanic_failures": mechanic_failures,
		"grade": get_grade(),
	}
