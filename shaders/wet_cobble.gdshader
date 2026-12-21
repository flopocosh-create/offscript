shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, diffuse_burley;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform vec4 albedo : source_color = vec4(0.72, 0.68, 0.66, 1.0);
uniform float uv_scale = 0.42;
uniform float wetness = 0.72;

varying vec3 world_pos;

float _pool(vec2 at, vec2 lamp, float radius) {
	vec2 delta = at - lamp;
	float d2 = dot(delta, delta);
	return exp(-d2 / (radius * radius));
}

float _streak(vec2 at, vec2 lamp) {
	vec2 delta = at - lamp;
	// Narrow reflection on the cobble, stretched down the street toward the camera.
	float across = exp(-(delta.x * delta.x) / 0.16);
	float along = exp(-(delta.y * delta.y) / 36.0);
	return across * along;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 stone = texture(albedo_tex, world_pos.xz * uv_scale).rgb * albedo.rgb;
	// Compatibility has no screen reflections. Dark wet stone, then faked lamp streaks on the cobble.
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float grit = texture(albedo_tex, world_pos.xz * uv_scale).r;
	float stone_top = smoothstep(0.28, 0.62, grit);
	float mortar = 1.0 - stone_top;
	float glint = smoothstep(0.48, 0.8, grit);
	ALBEDO = stone * mix(0.78, 0.46, wetness) * vec3(0.5, 0.56, 0.7);
	ALBEDO *= mix(1.0, 0.42, mortar * wetness);
	ROUGHNESS = mix(0.4, 0.03, wetness);
	METALLIC = 0.12;
	SPECULAR = mix(0.16, 0.9, wetness);
	// Street lamps stand at x ±6.6, outside the 10.4 m cobble. Reflect them onto the lane.
	float pool = 0.0;
	pool += _pool(world_pos.xz, vec2(4.15, 18.0), 2.1);
	pool += _pool(world_pos.xz, vec2(-4.15, 18.0), 2.1);
	pool += _pool(world_pos.xz, vec2(4.15, 12.5), 2.1);
	pool += _pool(world_pos.xz, vec2(-4.15, 12.5), 2.1);
	pool += _pool(world_pos.xz, vec2(4.15, 6.2), 2.1);
	pool += _pool(world_pos.xz, vec2(-4.15, 6.2), 2.1);
	pool += _pool(world_pos.xz, vec2(4.15, -6.2), 2.1);
	pool += _pool(world_pos.xz, vec2(-4.15, -6.2), 2.1);
	pool += _pool(world_pos.xz, vec2(4.15, -18.0), 2.1);
	pool += _pool(world_pos.xz, vec2(-4.15, -18.0), 2.1);
	pool += _pool(world_pos.xz, vec2(4.15, -12.5), 2.1);
	pool += _pool(world_pos.xz, vec2(-4.15, -12.5), 2.1);
	pool += _pool(world_pos.xz, vec2(8.0, 8.0), 3.0);
	pool += _pool(world_pos.xz, vec2(-8.0, -8.0), 3.0);
	pool += _pool(world_pos.xz, vec2(8.0, -8.0), 3.0);
	pool += _pool(world_pos.xz, vec2(-8.0, 8.0), 3.0);
	pool += _pool(world_pos.xz, vec2(16.0, 0.0), 3.0);
	pool += _pool(world_pos.xz, vec2(-16.0, -6.0), 3.0);
	pool += _pool(world_pos.xz, vec2(0.0, -16.0), 3.2);
	pool += _pool(world_pos.xz, vec2(0.0, 16.0), 3.2);
	pool += _pool(world_pos.xz, vec2(20.0, 10.0), 3.0);
	pool += _pool(world_pos.xz, vec2(-18.0, 12.0), 3.0);
	pool += _pool(world_pos.xz, vec2(10.0, -22.0), 3.0);
	pool += _pool(world_pos.xz, vec2(-10.0, 22.0), 3.0);
	pool += _pool(world_pos.xz, vec2(-26.4, 14.4), 3.0);
	pool += _pool(world_pos.xz, vec2(0.0, -26.4), 3.2);
	pool += _pool(world_pos.xz, vec2(2.4, 4.2), 3.2);
	pool += _pool(world_pos.xz, vec2(-24.0, -5.5), 2.8);
	pool += _pool(world_pos.xz, vec2(-24.0, 0.0), 2.8);
	pool += _pool(world_pos.xz, vec2(-24.0, 5.5), 2.8);
	pool = clamp(pool, 0.0, 1.0);
	float streak = 0.0;
	streak += _streak(world_pos.xz, vec2(3.55, 18.0));
	streak += _streak(world_pos.xz, vec2(-3.55, 18.0));
	streak += _streak(world_pos.xz, vec2(3.55, 12.5));
	streak += _streak(world_pos.xz, vec2(-3.55, 12.5));
	streak += _streak(world_pos.xz, vec2(3.55, 6.2));
	streak += _streak(world_pos.xz, vec2(-3.55, 6.2));
	streak += _streak(world_pos.xz, vec2(3.55, -6.2));
	streak += _streak(world_pos.xz, vec2(-3.55, -6.2));
	streak += _streak(world_pos.xz, vec2(3.55, -18.0));
	streak += _streak(world_pos.xz, vec2(-3.55, -18.0));
	streak += _streak(world_pos.xz, vec2(3.55, -12.5));
	streak += _streak(world_pos.xz, vec2(-3.55, -12.5));
	streak = clamp(streak, 0.0, 1.0);
	vec3 warm = vec3(1.0, 0.72, 0.38);
	vec3 cool = vec3(0.34, 0.42, 0.58);
	EMISSION = stone * 0.02;
	EMISSION += cool * fresnel * wetness * 0.16;
	EMISSION += warm * pool * (0.05 + fresnel * wetness * 0.16);
	float broken = streak * mix(0.08, 1.0, stone_top);
	EMISSION += warm * broken * wetness * (0.28 + glint * 0.4 + fresnel * 0.22);
	EMISSION += vec3(0.9, 0.93, 1.0) * broken * glint * wetness * (0.12 + fresnel * 0.28);
	ALBEDO += stone * warm * pool * 0.05;
	ALBEDO = mix(ALBEDO, ALBEDO * vec3(0.62, 0.7, 0.88), wetness * 0.34);
}
