class_name ArcaneMirrorEcho
extends EnemyBase
## Summoned mirror clone for Boss 5 (Archon of Singularity).
## Alternates Cyan-Gold Interruptible or Purple Stun-Only casts; interrupting shatters the clone and deals bonus Stagger to the Archon!

var owner_boss: EnemyBase = null
var is_purple_clone: bool = false
var _spell_cast: SpellData
var _cast_delay: float = 0.55
var _pulse: float = 0.0


func _init() -> void:
	display_name = "奇点镜像"
	max_hp = 110.0
	max_stagger = 45.0
	uses_stagger_bar = false
	immune_to_hard_stun = false
	is_main_boss = false
	body_size = Vector2(36.0, 56.0)


func configure_mirror(boss_ref: EnemyBase, purple_mode: bool) -> void:
	owner_boss = boss_ref
	is_purple_clone = purple_mode
	display_name = "紫影镜像 (击晕破!)" if purple_mode else "青金镜像 (踢断!)"


func _on_enemy_ready() -> void:
	if is_purple_clone:
		_spell_cast = SpellData.create(&"mirror_resonance", "镜像·奇点共鸣 (击晕!)", 3.0, false, 14.0, 0.0, true, true)
	else:
		_spell_cast = SpellData.create(&"mirror_volley", "镜像·奥术齐射 (踢断!)", 2.3, true, 16.0, 0.0, false)


func _physics_process(delta: float) -> void:
	_tick_base_visuals(delta)
	_pulse += delta * 5.0
	if is_incapacitated():
		queue_redraw()
		return
	if not cast_bar.is_casting:
		_cast_delay -= delta
		if _cast_delay <= 0.0:
			cast_bar.start_cast(_spell_cast)
			_cast_delay = 1.6
	queue_redraw()


func _on_cast_completed(spell: SpellData) -> void:
	var player := _get_player()
	if player == null:
		return
	var dir := (player.global_position - global_position).normalized()
	if dir.length_squared() < 0.01:
		dir = Vector2.LEFT
	var diff := CombatStats.get_difficulty_profile()
	var dmg := spell.damage * float(diff["damage_mult"])
	var atk := CombatAttack.make(dmg, self, 0.0, false, 0.0, dir * 130.0, &"mirror_bolt")
	for spread: float in [-0.16, 0.0, 0.16]:
		var b := ProjectileBullet.new()
		b.configure(global_position, dir.rotated(spread), 420.0, atk, false, Color(0.82, 0.44, 1.0) if is_purple_clone else Color(0.32, 0.92, 1.0), 7.0, 2.2)
		get_parent().add_child(b)
	SfxSynth.play(&"shoot", 0.06, -1.0)


func _on_interrupted_penalty(_spell: SpellData) -> void:
	# Shattering a Mirror Echo via Kick or Stun deals bonus Stagger to the Archon Boss!
	if owner_boss != null and is_instance_valid(owner_boss) and not owner_boss.health.is_dead:
		owner_boss.stagger.apply_stagger_damage(24.0)
		CombatFeel.spawn_text(owner_boss.global_position + Vector2(0.0, -74.0), "镜像碎裂! 削韧 +24", Color(0.45, 0.95, 1.0), 1.15)
	CombatVfx.spawn_hit_sparks(global_position, Color(0.75, 0.45, 1.0) if is_purple_clone else Color(0.28, 0.92, 1.0))
	queue_free()


func _draw() -> void:
	var col := Color(0.76, 0.36, 1.0, 0.85) if is_purple_clone else Color(0.24, 0.88, 1.0, 0.85)
	var half := body_size * 0.5
	var pts := PackedVector2Array([
		Vector2(0.0, -half.y - 6.0),
		Vector2(half.x, 0.0),
		Vector2(0.0, half.y),
		Vector2(-half.x, 0.0),
	])
	draw_colored_polygon(pts, col)
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color.WHITE, 2.0)
	draw_circle(Vector2(0.0, -6.0), 6.5 + 1.5 * sin(_pulse), Color(1.0, 0.94, 0.45))
	_draw_status_overlays()
