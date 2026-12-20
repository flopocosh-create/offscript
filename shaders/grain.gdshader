shader_type canvas_item;
render_mode unshaded;

uniform float amount = 0.12;
uniform float time_scale = 18.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float t = floor(TIME * time_scale);
	float n = hash(uv * vec2(1600.0, 900.0) + t);
	float scan = sin((uv.y + TIME * 0.03) * 900.0) * 0.015;
	float vignette = smoothstep(0.95, 0.35, distance(uv, vec2(0.5)));
	vec3 col = vec3(n * amount + scan);
	COLOR = vec4(col, amount * (1.15 - vignette * 0.35));
}
