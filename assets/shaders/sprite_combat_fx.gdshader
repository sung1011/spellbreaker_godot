shader_type canvas_item;

uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float stagger_tint : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(0.28, 0.9, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.0;
uniform float warp_alpha : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * 2.0;

	// Outer rim detection for crisp arcane aura when casting / buffed / staggered
	float a_up = texture(TEXTURE, UV + vec2(0.0, -px.y)).a;
	float a_dn = texture(TEXTURE, UV + vec2(0.0, px.y)).a;
	float a_lt = texture(TEXTURE, UV + vec2(-px.x, 0.0)).a;
	float a_rt = texture(TEXTURE, UV + vec2(px.x, 0.0)).a;
	float neighbor_max = max(max(a_up, a_dn), max(a_lt, a_rt));
	float outline_mask = clamp(neighbor_max - tex.a, 0.0, 1.0);

	vec3 col = tex.rgb;
	if (stagger_tint > 0.01) {
		float pulse = 0.65 + 0.35 * sin(TIME * 12.0 + UV.y * 14.0);
		vec3 gold_tone = vec3(1.0, 0.84, 0.32);
		col = mix(col, gold_tone * (0.45 + dot(col, vec3(0.3, 0.59, 0.11)) * 0.85), stagger_tint * 0.55 * pulse);
	}

	if (hit_flash > 0.01) {
		col = mix(col, vec3(1.0, 1.0, 1.0), hit_flash);
	}

	vec4 base_out = vec4(col, tex.a * warp_alpha);
	vec4 rim_out = vec4(rim_color.rgb, outline_mask * rim_strength * warp_alpha);
	COLOR = vec4(mix(rim_out.rgb, base_out.rgb, clamp(base_out.a * 1.4, 0.0, 1.0)), max(base_out.a, rim_out.a));
}
