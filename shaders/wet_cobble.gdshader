shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, diffuse_burley;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform vec4 albedo : source_color = vec4(0.72, 0.68, 0.66, 1.0);
uniform float uv_scale = 0.42;
uniform float wetness = 0.72;

varying vec3 world_pos;

float _pool(vec2 at, vec2 lamp, float radius) {
	vec2 delta = at - lamp;
	return exp(-dot(delta, delta) / (radius * radius));
}

float _streak(vec2 at, vec2 lamp, float width, float length) {
	vec2 delta = at - lamp;
	float wobble = sin(at.y * 1.15 + lamp.x) * 0.12;
	float across = exp(-((delta.x + wobble) * (delta.x + wobble)) / width);
	float along = exp(-(delta.y * delta.y) / length);
	float broken = smoothstep(-0.35, 0.45, sin(at.y * 1.8 + at.x * 2.4));
	return across * along * mix(0.35, 1.0, broken);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 stone = texture(albedo_tex, world_pos.xz * uv_scale).rgb * albedo.rgb;
	// Compatibility has no screen reflections. Wet stone plus broken lamp and window streaks across the lane.
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8);
	float grit = texture(albedo_tex, world_pos.xz * uv_scale).r;
	float stone_top = smoothstep(0.26, 0.6, grit);
	float mortar = 1.0 - stone_top;
	float glint = smoothstep(0.46, 0.78, grit);
	ALBEDO = stone * mix(0.92, 0.64, wetness) * vec3(0.7, 0.66, 0.62);
	ALBEDO *= mix(1.0, 0.42, mortar * wetness);
	ROUGHNESS = mix(0.38, 0.025, wetness);
	METALLIC = 0.14;
	SPECULAR = mix(0.18, 0.92, wetness);

	float pool = 0.0;
	pool += _pool(world_pos.xz, vec2(4.15, 18.0), 2.4);
	pool += _pool(world_pos.xz, vec2(-4.15, 18.0), 2.4);
	pool += _pool(world_pos.xz, vec2(4.15, 12.5), 2.4);
	pool += _pool(world_pos.xz, vec2(-4.15, 12.5), 2.4);
	pool += _pool(world_pos.xz, vec2(4.15, 6.2), 2.4);
	pool += _pool(world_pos.xz, vec2(-4.15, 6.2), 2.4);
	pool += _pool(world_pos.xz, vec2(4.15, 0.0), 2.4);
	pool += _pool(world_pos.xz, vec2(-4.15, 0.0), 2.4);
	pool += _pool(world_pos.xz, vec2(4.15, -6.2), 2.4);
	pool += _pool(world_pos.xz, vec2(-4.15, -6.2), 2.4);
	pool += _pool(world_pos.xz, vec2(4.15, -18.0), 2.4);
	pool += _pool(world_pos.xz, vec2(-4.15, -18.0), 2.4);
	pool += _pool(world_pos.xz, vec2(4.15, -12.5), 2.4);
	pool += _pool(world_pos.xz, vec2(-4.15, -12.5), 2.4);
	pool += _pool(world_pos.xz, vec2(0.0, -16.0), 3.0);
	pool += _pool(world_pos.xz, vec2(0.0, 16.0), 3.0);
	pool += _pool(world_pos.xz, vec2(-26.4, 14.4), 3.0);
	pool += _pool(world_pos.xz, vec2(0.0, -26.4), 3.0);
	pool += _pool(world_pos.xz, vec2(-24.0, 0.0), 2.6);
	pool = clamp(pool, 0.0, 1.0);

	// Lamp heads sit off the cobble. Pull their reflections onto the lane and the center.
	float lamp = 0.0;
	lamp += _streak(world_pos.xz, vec2(3.4, 18.0), 0.07, 16.0);
	lamp += _streak(world_pos.xz, vec2(-3.4, 18.0), 0.07, 16.0);
	lamp += _streak(world_pos.xz, vec2(3.4, 12.5), 0.07, 16.0);
	lamp += _streak(world_pos.xz, vec2(-3.4, 12.5), 0.07, 16.0);
	lamp += _streak(world_pos.xz, vec2(3.4, 6.2), 0.07, 16.0);
	lamp += _streak(world_pos.xz, vec2(-3.4, 6.2), 0.07, 16.0);
	lamp += _streak(world_pos.xz, vec2(3.4, 0.0), 0.07, 16.0);
	lamp += _streak(world_pos.xz, vec2(-3.4, 0.0), 0.07, 16.0);
	lamp += _streak(world_pos.xz, vec2(3.4, -6.2), 0.07, 16.0);
	lamp += _streak(world_pos.xz, vec2(-3.4, -6.2), 0.07, 16.0);
	lamp += _streak(world_pos.xz, vec2(3.4, -12.5), 0.07, 16.0);
	lamp += _streak(world_pos.xz, vec2(-3.4, -12.5), 0.07, 16.0);
	lamp += _streak(world_pos.xz, vec2(3.4, -18.0), 0.07, 16.0);
	lamp += _streak(world_pos.xz, vec2(-3.4, -18.0), 0.07, 16.0);
	lamp += _streak(world_pos.xz, vec2(1.7, 16.0), 0.055, 18.0);
	lamp += _streak(world_pos.xz, vec2(-1.7, 16.0), 0.055, 18.0);
	lamp += _streak(world_pos.xz, vec2(1.7, -16.0), 0.055, 18.0);
	lamp += _streak(world_pos.xz, vec2(-1.7, -16.0), 0.055, 18.0);
	lamp += _streak(world_pos.xz, vec2(0.55, 10.0), 0.045, 20.0);
	lamp += _streak(world_pos.xz, vec2(-0.55, 10.0), 0.045, 20.0);
	lamp = clamp(lamp, 0.0, 1.0);

	// Shop windows sit outside the cobble. Their light falls as shorter amber streaks near the curb.
	float window = 0.0;
	window += _streak(world_pos.xz, vec2(4.35, 16.4), 0.12, 7.0);
	window += _streak(world_pos.xz, vec2(-4.35, 16.4), 0.12, 7.0);
	window += _streak(world_pos.xz, vec2(4.35, 10.0), 0.12, 7.0);
	window += _streak(world_pos.xz, vec2(-4.35, 9.6), 0.12, 7.0);
	window += _streak(world_pos.xz, vec2(4.35, 3.4), 0.12, 7.0);
	window += _streak(world_pos.xz, vec2(-4.35, 3.4), 0.12, 7.0);
	window += _streak(world_pos.xz, vec2(4.35, -11.5), 0.12, 7.0);
	window += _streak(world_pos.xz, vec2(-4.2, 14.0), 0.14, 6.0);
	window += _streak(world_pos.xz, vec2(2.5, 14.0), 0.09, 6.0);
	window += _streak(world_pos.xz, vec2(-2.5, 12.0), 0.09, 6.0);
	window = clamp(window, 0.0, 1.0);

	vec3 warm = vec3(1.0, 0.7, 0.36);
	vec3 amber = vec3(1.0, 0.62, 0.28);
	vec3 cool = vec3(0.32, 0.4, 0.56);
	float broken_lamp = lamp * mix(0.28, 1.0, stone_top);
	float broken_window = window * mix(0.32, 1.0, stone_top);
	EMISSION = stone * 0.04;
	EMISSION += cool * fresnel * wetness * 0.22;
	EMISSION += warm * pool * (0.08 + fresnel * wetness * 0.22);
	EMISSION += warm * broken_lamp * wetness * (1.15 + glint * 0.7 + fresnel * 0.45);
	EMISSION += amber * broken_window * wetness * (0.85 + glint * 0.5 + fresnel * 0.3);
	EMISSION += vec3(0.95, 0.97, 1.0) * broken_lamp * wetness * (0.35 + glint * 0.45 + fresnel * 0.4);
	ALBEDO += stone * warm * pool * 0.06;
	ALBEDO = mix(ALBEDO, ALBEDO * vec3(0.6, 0.68, 0.86), wetness * 0.3);
}
