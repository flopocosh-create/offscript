shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform vec4 flat_color : source_color = vec4(1.0);
uniform float use_texture = 0.0;
uniform float saturation = 1.28;
uniform float contrast = 1.08;
uniform float black_crush = 0.16;

void fragment() {
	vec3 color = use_texture > 0.5 ? texture(albedo_tex, UV).rgb : flat_color.rgb;
	float luma = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(vec3(luma), color, saturation);
	color = clamp((color - 0.5) * contrast + 0.5, 0.0, 1.0);
	float keep = mix(0.42, 1.0, smoothstep(0.03, black_crush, luma));
	ALBEDO = color * keep;
	ROUGHNESS = 0.62;
	METALLIC = 0.0;
}
