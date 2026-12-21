shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float warmth = 0.08;
uniform float vignette = 0.28;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec4 src = texture(screen_tex, uv);
	vec3 col = src.rgb;
	col.r = min(1.0, col.r * (1.0 + warmth));
	col.b = col.b * (1.0 - warmth * 0.55);
	float d = distance(uv, vec2(0.5));
	col *= 1.0 - smoothstep(0.42, 0.92, d) * vignette;
	COLOR = vec4(col, 1.0);
}
