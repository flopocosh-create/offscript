shader_type spatial;
render_mode cull_back, diffuse_toon, specular_disabled;

uniform vec4 albedo : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform float use_texture = 0.0;
uniform float uv_scale = 1.0;
uniform float use_triplanar = 0.0;
uniform float use_world_uv = 0.0;
uniform float shade_floor = 0.34;
uniform float rim_strength = 0.12;
uniform float glow = 0.0;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 triplanar(vec3 point, vec3 normal, float scale) {
	vec3 blend = pow(abs(normal), vec3(5.0));
	blend /= max(blend.x + blend.y + blend.z, 0.0001);
	// Walls keep the texture V axis on world up so clapboard and brick courses stay level.
	vec3 x_face = texture(albedo_tex, vec2(point.z, point.y) * scale).rgb;
	vec3 y_face = texture(albedo_tex, vec2(point.x, point.z) * scale).rgb;
	vec3 z_face = texture(albedo_tex, vec2(point.x, point.y) * scale).rgb;
	return x_face * blend.x + y_face * blend.y + z_face * blend.z;
}

void fragment() {
	vec3 base = albedo.rgb;
	if (use_texture > 0.5) {
		if (use_triplanar > 0.5) {
			base *= triplanar(world_pos, world_normal, uv_scale);
		} else if (use_world_uv > 0.5) {
			// Ground planes keep one texel size in metres, so long roads do not stretch.
			base *= texture(albedo_tex, world_pos.xz * uv_scale).rgb;
		} else {
			base *= texture(albedo_tex, UV * uv_scale).rgb;
		}
	}
	ALBEDO = base;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	EMISSION = base * glow + vec3(rim * rim_strength * 0.04);
}

void light() {
	float ndotl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float lit = smoothstep(0.0, 0.92, ndotl);
	float band = shade_floor;
	if (lit > 0.78) {
		band = 1.0;
	} else if (lit > 0.5) {
		band = mix(0.72, 1.0, (lit - 0.5) / 0.28);
	} else if (lit > 0.24) {
		band = mix(0.5, 0.72, (lit - 0.24) / 0.26);
	} else {
		band = mix(shade_floor, 0.5, lit / 0.24);
	}
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR * ALBEDO;
}
