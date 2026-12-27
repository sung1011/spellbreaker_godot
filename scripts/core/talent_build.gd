class_name TalentBuild
extends Object
## Three distinct Spellbreaker talent archetypes (switchable via B key).

enum Spec {
	BREAKER,  ## 狂暴断法流: 3 Charge stacks, shorter Kick CD (3.0s), Interrupt triggers chain lightning
	TURRET,   ## 奥术炮台流: +25% fire rate, +20% primary damage, 85% move speed while casting
	FROST,    ## 冰霜控场流: 5.0s Shockwave CD, wider 270px radius, +50% stagger & 2.4s stun duration
}


static func get_profile(spec: int) -> Dictionary:
	match spec:
		Spec.TURRET:
			return {
				"spec": Spec.TURRET,
				"name": "奥术炮台流",
				"short": "炮台",
				"summary": "射速+11% 弹伤+20% 移动读条85%",
				"color": Color(0.32, 0.92, 1.0),
				"max_charges": 2,
				"kick_cd": 4.0,
				"kick_dmg_mult": 1.0,
				"shoot_interval_mult": 0.90,
				"bullet_dmg_mult": 1.20,
				"cast_move_scale": 0.85,
				"spell_cd": 7.0,
				"shockwave_radius": 210.0,
				"shockwave_dmg_mult": 1.0,
				"shockwave_stagger": 45.0,
				"stun_duration": 1.8,
				"interrupt_lightning": false,
				"interrupt_lightning_dmg": 0.0,
			}
		Spec.FROST:
			return {
				"spec": Spec.FROST,
				"name": "冰霜控场流",
				"short": "冰控",
				"summary": "震荡波5s/伤+45%/削韧+50%/晕2.4s",
				"color": Color(0.68, 0.56, 1.0),
				"max_charges": 2,
				"kick_cd": 4.0,
				"kick_dmg_mult": 1.0,
				"shoot_interval_mult": 1.0,
				"bullet_dmg_mult": 1.0,
				"cast_move_scale": 0.50,
				"spell_cd": 5.0,
				"shockwave_radius": 270.0,
				"shockwave_dmg_mult": 1.45,
				"shockwave_stagger": 68.0,
				"stun_duration": 2.4,
				"interrupt_lightning": false,
				"interrupt_lightning_dmg": 0.0,
			}
		_:
			return {
				"spec": Spec.BREAKER,
				"name": "狂暴断法流",
				"short": "断法",
				"summary": "3层冲锋 踢断3s/伤+35% 断法连锁闪电",
				"color": Color(1.0, 0.82, 0.28),
				"max_charges": 3,
				"kick_cd": 3.0,
				"kick_dmg_mult": 1.35,
				"shoot_interval_mult": 1.0,
				"bullet_dmg_mult": 1.0,
				"cast_move_scale": 0.45,
				"spell_cd": 7.0,
				"shockwave_radius": 210.0,
				"shockwave_dmg_mult": 1.0,
				"shockwave_stagger": 45.0,
				"stun_duration": 1.8,
				"interrupt_lightning": true,
				"interrupt_lightning_dmg": 48.0,
			}


static func next_spec(current_spec: int) -> int:
	return (current_spec + 1) % 3
