shader_type spatial;
render_mode cull_back, diffuse_toon, specular_disabled;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform float shade_floor = 0.28;
uniform float rim_strength = 0.12;

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	EMISSION = vec3(rim * rim_strength * 0.04);
}

void light() {
	float ndotl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float band = shade_floor;
	if (ndotl > 0.82) {
		band = 1.0;
	} else if (ndotl > 0.55) {
		band = 0.74;
	} else if (ndotl > 0.28) {
		band = 0.5;
	} else if (ndotl > 0.08) {
		band = 0.34;
	}
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR * ALBEDO;
}
