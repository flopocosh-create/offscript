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
	// Night concrete. Lamp light still warms the walk, but the unlit grain stays darker than the old tan wash.
	ALBEDO = grain * vec3(0.38, 0.36, 0.34);
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
}
