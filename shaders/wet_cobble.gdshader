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
	float r2 = radius * radius;
	return exp(-d2 / r2);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 stone = texture(albedo_tex, world_pos.xz * uv_scale).rgb * albedo.rgb;
	// Compatibility has no screen reflections. A wet sheen and lamp-colored lift stand in for them.
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	float streak = smoothstep(0.55, 0.95, stone.r + stone.b);
	ALBEDO = stone * mix(0.96, 0.86, wetness);
	ROUGHNESS = mix(0.52, 0.28, wetness);
	METALLIC = 0.04;
	SPECULAR = 0.08;
	// Lamp pools stay under the lamps so the cobbles keep a dark lane between them.
	float pool = 0.0;
	pool += _pool(world_pos.xz, vec2(6.6, 18.0), 4.2);
	pool += _pool(world_pos.xz, vec2(-6.6, 18.0), 4.2);
	pool += _pool(world_pos.xz, vec2(6.6, 12.5), 4.2);
	pool += _pool(world_pos.xz, vec2(-6.6, 12.5), 4.2);
	pool += _pool(world_pos.xz, vec2(6.6, 6.2), 4.2);
	pool += _pool(world_pos.xz, vec2(-6.6, 6.2), 4.2);
	pool += _pool(world_pos.xz, vec2(6.6, -6.2), 4.2);
	pool += _pool(world_pos.xz, vec2(-6.6, -6.2), 4.2);
	pool += _pool(world_pos.xz, vec2(8.0, 8.0), 3.4);
	pool += _pool(world_pos.xz, vec2(-8.0, -8.0), 3.4);
	pool += _pool(world_pos.xz, vec2(8.0, -8.0), 3.4);
	pool += _pool(world_pos.xz, vec2(-8.0, 8.0), 3.4);
	pool += _pool(world_pos.xz, vec2(16.0, 0.0), 3.4);
	pool += _pool(world_pos.xz, vec2(-16.0, -6.0), 3.4);
	pool += _pool(world_pos.xz, vec2(0.0, -16.0), 3.4);
	pool += _pool(world_pos.xz, vec2(20.0, 10.0), 3.4);
	pool += _pool(world_pos.xz, vec2(-18.0, 12.0), 3.4);
	pool += _pool(world_pos.xz, vec2(10.0, -22.0), 3.4);
	pool += _pool(world_pos.xz, vec2(-10.0, 22.0), 3.4);
	pool += _pool(world_pos.xz, vec2(-26.4, 14.4), 3.3);
	pool += _pool(world_pos.xz, vec2(0.0, -26.4), 3.6);
	pool += _pool(world_pos.xz, vec2(2.4, 4.2), 3.6);
	pool += _pool(world_pos.xz, vec2(-24.0, -5.5), 3.0);
	pool += _pool(world_pos.xz, vec2(-24.0, 0.0), 3.0);
	pool += _pool(world_pos.xz, vec2(-24.0, 5.5), 3.0);
	pool = clamp(pool, 0.0, 1.0);
	vec3 warm = vec3(1.0, 0.68, 0.32);
	EMISSION = stone * 0.03 + vec3(0.12, 0.08, 0.05) * fresnel * wetness * 0.22 + vec3(0.14, 0.09, 0.05) * streak * wetness * 0.05;
	EMISSION += warm * pool * (0.26 + fresnel * wetness * 0.22);
	ALBEDO += stone * warm * pool * 0.50;
}
