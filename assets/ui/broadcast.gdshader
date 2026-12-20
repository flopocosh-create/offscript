shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float split = 0.0012;
uniform float scan = 0.12;
uniform float roll = 0.08;

void fragment() {
	vec2 uv = SCREEN_UV;
	float tear = step(0.992, fract(sin(TIME * 2.7) * 43758.5453));
	float band = step(abs(uv.y - fract(TIME * 0.21)), 0.018) * tear;
	uv.x += band * 0.012;
	vec4 base = texture(screen_tex, uv);
	vec4 r = texture(screen_tex, uv + vec2(split, 0.0));
	vec4 b = texture(screen_tex, uv - vec2(split * 0.8, 0.0));
	vec3 col = vec3(r.r, base.g, b.b);
	float lines = sin(uv.y * 920.0) * scan;
	float crawl = smoothstep(0.0, 0.08, abs(uv.y - fract(TIME * 0.09)));
	col *= 1.0 - lines;
	col = mix(col, col * vec3(1.04, 0.98, 0.90), 0.35);
	col += vec3(roll * (1.0 - crawl) * 0.08);
	COLOR = vec4(col, 1.0);
}
