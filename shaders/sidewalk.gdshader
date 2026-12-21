shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, diffuse_burley;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform float uv_scale = 0.72;
uniform float contrast = 1.85;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// World metres keep the concrete grain the same size along the walk.
	vec3 grain = texture(albedo_tex, world_pos.xz * uv_scale).rgb;
	grain = clamp((grain - vec3(0.5)) * contrast + vec3(0.5), vec3(0.0), vec3(1.0));
	// Keep the walk cooler than the old flat tan so the grain reads at night.
	ALBEDO = grain * vec3(0.70, 0.68, 0.64);
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
}
