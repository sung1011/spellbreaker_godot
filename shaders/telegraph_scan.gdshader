shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float active_state : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 base = COLOR;
	if (base.a < 0.01) {
		discard;
	}

	// Diagonal hazard scanlines that accelerate as telegraph nears detonation
	float speed = mix(2.2, 6.5, progress);
	float stripe = 0.5 + 0.5 * sin((SCREEN_UV.x * 110.0 + SCREEN_UV.y * 75.0) - TIME * speed * 6.0);
	float scan_boost = mix(0.88, 1.18, smoothstep(0.35, 0.85, stripe));

	// Rapid urgency pulse in final 30% of windup or during active burst
	float urgency = smoothstep(0.68, 1.0, progress);
	float pulse = 1.0 + urgency * 0.22 * (0.5 + 0.5 * sin(TIME * 26.0));
	vec3 col = base.rgb * scan_boost * pulse;

	if (active_state > 0.5) {
		col = mix(col, vec3(1.0, 0.98, 0.94), 0.28);
	}

	COLOR = vec4(col, base.a);
}
