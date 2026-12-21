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
	// Compatibility lighting stays in charge so the cobbles stay visible at night.
	ALBEDO = stone * mix(1.0, 0.84, wetness);
	ROUGHNESS = mix(0.48, 0.08, wetness);
	METALLIC = 0.08;
	SPECULAR = 0.9;
	EMISSION = stone * 0.03;
}
