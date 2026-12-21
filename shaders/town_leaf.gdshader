shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_toon, specular_disabled;

uniform sampler2D leaf_tex : source_color, hint_default_white;
uniform vec4 tint : source_color = vec4(0.72, 0.82, 0.55, 1.0);
uniform float shade_floor = 0.38;

void fragment() {
	vec4 tex = texture(leaf_tex, UV);
	if (tex.a < 0.45) {
		discard;
	}
	ALBEDO = tex.rgb * tint.rgb;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	float ndotl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float band = mix(shade_floor, 1.0, smoothstep(0.05, 0.85, ndotl));
	vec3 shade = mix(vec3(0.4, 0.36, 0.42), vec3(1.0), band);
	DIFFUSE_LIGHT += shade * ATTENUATION * LIGHT_COLOR * ALBEDO;
}
