shader_type canvas_item;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	float d = distance(UV, vec2(0.5));
	float a = 1.0 - smoothstep(0.46, 0.50, d);
	COLOR = vec4(col.rgb, col.a * a);
}
