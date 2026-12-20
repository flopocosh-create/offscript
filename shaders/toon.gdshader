shader_type spatial;
render_mode cull_back, diffuse_toon, specular_disabled;

uniform vec4 albedo : source_color = vec4(0.78, 0.76, 0.7, 1.0);
uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform float use_texture = 0.0;
uniform float uv_scale = 1.0;
uniform float shade_floor = 0.22;
uniform float rim_strength = 0.22;
uniform float contrast = 1.15;

void fragment() {
	vec3 base = albedo.rgb;
	if (use_texture > 0.5) {
		vec3 tex = texture(albedo_tex, UV * uv_scale).rgb;
		float luma = dot(tex, vec3(0.299, 0.587, 0.114));
		luma = clamp((luma - 0.5) * contrast + 0.5, 0.0, 1.0);
		base *= mix(0.42, 1.18, luma);
	}
	ALBEDO = base;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.8);
	EMISSION = vec3(rim * rim_strength * 0.08);
}

void light() {
	float ndotl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float band = shade_floor;
	if (ndotl > 0.82) {
		band = 1.0;
	} else if (ndotl > 0.55) {
		band = 0.72;
	} else if (ndotl > 0.28) {
		band = 0.46;
	} else if (ndotl > 0.08) {
		band = 0.3;
	}
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR * ALBEDO;
}
