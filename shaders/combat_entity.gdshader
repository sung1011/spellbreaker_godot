shader_type canvas_item;

uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float stagger_arc : hint_range(0.0, 1.0) = 0.0;
uniform float cast_glow : hint_range(0.0, 1.0) = 0.0;
uniform vec4 cast_color : source_color = vec4(0.22, 0.90, 1.0, 1.0);

void fragment() {
	vec4 base = COLOR;
	if (base.a < 0.01) {
		discard;
	}

	vec3 col = base.rgb;

	// Subtle cast charge rim/energy pulse
	if (cast_glow > 0.001) {
		float pulse = 0.55 + 0.45 * sin(TIME * 14.0 + SCREEN_UV.y * 28.0);
		col = mix(col, cast_color.rgb * 1.25, cast_glow * 0.28 * pulse);
	}

	// Stagger-broken golden electric crackle overlay
	if (stagger_arc > 0.001) {
		float arc = step(0.72, fract(sin(dot(floor(SCREEN_UV * 160.0) + floor(TIME * 18.0), vec2(12.9898, 78.233))) * 43758.5453));
		float wave = 0.5 + 0.5 * sin(TIME * 22.0);
		vec3 gold = vec3(1.0, 0.92, 0.38);
		col = mix(col, gold, stagger_arc * (0.20 * wave + 0.45 * arc));
	}

	// Crisp white hit flash on impact
	if (hit_flash > 0.001) {
		col = mix(col, vec3(1.0, 0.99, 0.96), hit_flash * 0.85);
	}

	COLOR = vec4(col, base.a);
}
