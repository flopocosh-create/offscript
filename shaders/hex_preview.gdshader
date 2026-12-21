shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float use_texture = 1.0;

void fragment() {
	vec3 base = albedo_color.rgb;
	float alpha = albedo_color.a;
	if (use_texture > 0.5) {
		vec4 tex = texture(albedo_tex, UV);
		base *= tex.rgb;
		alpha *= tex.a;
	}
	// GL Compatibility keeps these samples in the painted range. Coat and hat
	// sit near 0.18. The pale face starts near 0.45, so the lift stops before it.
	float peak = max(base.r, max(base.g, base.b));
	float dark = 1.0 - smoothstep(0.14, 0.34, peak);
	vec3 lifted = base * mix(1.0, 2.45, dark) + vec3(0.05, 0.036, 0.028) * dark;
	ALBEDO = mix(base, lifted, dark);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
	ALPHA = alpha;
}
