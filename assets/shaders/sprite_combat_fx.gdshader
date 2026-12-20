shader_type canvas_item;
// Enhanced WebGL2-safe character & boss combat shader:
// - 8-direction smooth rim aura (casting / buff / stagger)
// - Cathedral ambient biome color integration (eliminates flat sticker look)
// - Crisp hit flash, staggered golden shimmer & inner energy glow

uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float stagger_tint : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(0.28, 0.9, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.0;
uniform float warp_alpha : hint_range(0.0, 1.0) = 1.0;
uniform vec3 ambient_tint : source_color = vec3(0.86, 0.92, 1.05);
uniform float inner_glow : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * 2.2;

	// 8-direction smooth outer rim aura sampling
	float a_n  = texture(TEXTURE, UV + vec2(0.0, -px.y)).a;
	float a_s  = texture(TEXTURE, UV + vec2(0.0,  px.y)).a;
	float a_w  = texture(TEXTURE, UV + vec2(-px.x, 0.0)).a;
	float a_e  = texture(TEXTURE, UV + vec2( px.x, 0.0)).a;
	float a_nw = texture(TEXTURE, UV + vec2(-px.x, -px.y) * 0.72).a;
	float a_ne = texture(TEXTURE, UV + vec2( px.x, -px.y) * 0.72).a;
	float a_sw = texture(TEXTURE, UV + vec2(-px.x,  px.y) * 0.72).a;
	float a_se = texture(TEXTURE, UV + vec2( px.x,  px.y) * 0.72).a;
	float neighbor_max = max(max(max(a_n, a_s), max(a_w, a_e)), max(max(a_nw, a_ne), max(a_sw, a_se)));
	float outline_mask = clamp(neighbor_max - tex.a, 0.0, 1.0);

	// Soft inner edge highlight (gives volumetric lighting depth on armor edges)
	float inner_edge = clamp(tex.a - min(min(a_n, a_s), min(a_w, a_e)), 0.0, 1.0);

	vec3 col = tex.rgb;
	// Subtle top-down cathedral ambient integration (brighter cool key top, deeper shadow bottom)
	float v_light = mix(1.06, 0.86, UV.y);
	col *= mix(vec3(1.0), ambient_tint * v_light, 0.34);

	// Inner Fresnel-like rim light during casting / buff
	if (rim_strength > 0.01) {
		col += rim_color.rgb * inner_edge * rim_strength * 0.45;
	}
	if (inner_glow > 0.01) {
		float pulse = 0.7 + 0.3 * sin(TIME * 10.0);
		col += rim_color.rgb * inner_glow * 0.22 * pulse;
	}

	if (stagger_tint > 0.01) {
		float pulse = 0.65 + 0.35 * sin(TIME * 12.0 + UV.y * 14.0);
		vec3 gold_tone = vec3(1.0, 0.86, 0.34);
		col = mix(col, gold_tone * (0.48 + dot(col, vec3(0.3, 0.59, 0.11)) * 0.85), stagger_tint * 0.55 * pulse);
	}

	if (hit_flash > 0.01) {
		col = mix(col, vec3(1.0, 0.98, 0.94), hit_flash);
	}

	vec4 base_out = vec4(col, tex.a * warp_alpha);
	vec4 rim_out = vec4(rim_color.rgb * 1.15, outline_mask * rim_strength * warp_alpha);
	COLOR = vec4(mix(rim_out.rgb, base_out.rgb, clamp(base_out.a * 1.45, 0.0, 1.0)), max(base_out.a, rim_out.a));
}
