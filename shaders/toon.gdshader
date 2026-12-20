shader_type spatial;
render_mode cull_back, diffuse_toon, specular_disabled, shadows_disabled;

uniform vec4 albedo : source_color = vec4(0.78, 0.77, 0.74, 1.0);
uniform float shade_floor = 0.38;
uniform sampler2D ink_noise : hint_default_white;
uniform float grain_amount = 0.08;

void fragment() {
	vec3 base = albedo.rgb;
	float n = texture(ink_noise, UV * 3.0).r;
	base *= 1.0 - grain_amount + n * grain_amount;
	ALBEDO = base;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	float ndotl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float band = ndotl > 0.72 ? 1.0 : (ndotl > 0.38 ? 0.72 : shade_floor);
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR * ALBEDO;
}
