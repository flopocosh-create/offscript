shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, fog_disabled;

uniform float width = 0.035;
uniform vec4 ink : source_color = vec4(0.03, 0.03, 0.03, 1.0);

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = ink.rgb;
}
