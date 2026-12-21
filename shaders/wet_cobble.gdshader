shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, diffuse_burley;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform vec4 albedo : source_color = vec4(0.72, 0.68, 0.66, 1.0);
uniform float uv_scale = 0.42;
uniform float wetness = 0.72;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 stone = texture(albedo_tex, world_pos.xz * uv_scale).rgb * albedo.rgb;
	// Compatibility has no screen reflections. A wet sheen and lamp-colored lift stand in for them.
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	float streak = smoothstep(0.55, 0.95, stone.r + stone.b);
	ALBEDO = stone * mix(1.0, 0.9, wetness);
	ROUGHNESS = mix(0.4, 0.06, wetness);
	METALLIC = 0.1;
	SPECULAR = 1.0;
	EMISSION = stone * 0.04 + vec3(0.16, 0.11, 0.07) * fresnel * wetness * 0.35 + vec3(0.2, 0.14, 0.08) * streak * wetness * 0.08;
}
