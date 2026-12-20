shader_type canvas_item;
// WebGL2 / GL Compatibility safe single-pass cinematic post-processing for Project Spellbreaker v1.1
// Combines Boss biome atmosphere grading, radial vignette, impact chromatic aberration,
// dramatic Last-Second/Finisher impact flash + speedlines, and low-HP heartbeat pulse.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform vec3 biome_tint : source_color = vec3(0.95, 0.98, 1.06);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.34;
uniform float chroma_strength : hint_range(0.0, 0.03) = 0.0;
uniform float impact_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 impact_color : source_color = vec3(1.0, 0.92, 0.45);
uniform float low_hp_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float bloom_boost : hint_range(0.0, 0.6) = 0.14;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered);

	// 1. Radial Chromatic Aberration during heavy interrupts / stagger breaks / hits
	vec3 col;
	if (chroma_strength > 0.0005) {
		vec2 dir = centered * chroma_strength * (0.45 + dist * 1.4);
		float r = texture(screen_texture, clamp(uv + dir, vec2(0.001), vec2(0.999))).r;
		float g = texture(screen_texture, uv).g;
		float b = texture(screen_texture, clamp(uv - dir, vec2(0.001), vec2(0.999))).b;
		col = vec3(r, g, b);
	} else {
		col = texture(screen_texture, uv).rgb;
	}

	// 2. Subtle highlight bloom lift (gives additive VFX & cast bars lush glow in WebGL2)
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	float hi = smoothstep(0.62, 1.0, lum);
	col += col * hi * bloom_boost;

	// 3. Boss Biome Atmospheric Color Grading (subtle cinematic tint without hurting readability)
	col *= mix(vec3(1.0), biome_tint, 0.32 + dist * 0.35);

	// 4. Cinematic Gothic Vignette
	float vig = smoothstep(0.42, 0.92, dist);
	col *= mix(1.0, 1.0 - vignette_strength, vig);

	// 5. Low-HP Heartbeat Crimson Edge Pulse (<= 30% HP)
	if (low_hp_pulse > 0.01) {
		float beat = 0.55 + 0.45 * sin(TIME * 7.5);
		float edge = smoothstep(0.38, 0.82, dist) * low_hp_pulse * beat;
		col = mix(col, vec3(0.88, 0.10, 0.22), edge * 0.46);
	}

	// 6. Impact Frame Flash & Radial Anime/Action Speedlines (Last-Second Interrupt / Boss Finisher)
	if (impact_flash > 0.01) {
		float angle = atan(centered.y, centered.x);
		float rays = pow(0.5 + 0.5 * sin(angle * 26.0 + TIME * 4.0), 4.0);
		float ray_mask = smoothstep(0.20, 0.68, dist) * rays;
		// Crisp high-contrast luminance punch + golden/cyan speedline flare
		vec3 high_c = mix(col, vec3(pow(lum, 0.72)) * impact_color * 1.25, impact_flash * 0.48);
		col = high_c + impact_color * ray_mask * impact_flash * 0.42;
	}

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
