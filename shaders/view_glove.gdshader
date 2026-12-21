shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

// First-person gloves are untextured spheres. Scene lamps wash them to one
// pale value. A fixed camera-side light keeps a lit face and a shaded face
// so the imported fingers stay separate.

uniform vec4 albedo : source_color = vec4(0.62, 0.58, 0.48, 1.0);
uniform vec3 light_dir = vec3(-0.42, 0.62, 0.66);

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 l = normalize(light_dir);
	float ndotl = clamp(dot(n, l), 0.0, 1.0);
	// Finger spheres are about a centimetre across. A hard light break
	// keeps each joint readable instead of one pale mass.
	float band = 0.18;
	if (ndotl > 0.74) {
		band = 0.86;
	} else if (ndotl > 0.48) {
		band = 0.58;
	} else if (ndotl > 0.24) {
		band = 0.36;
	}
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = albedo.rgb * band + vec3(rim * 0.03);
}
