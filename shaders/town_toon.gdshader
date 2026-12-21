shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_schlick_ggx;

uniform vec4 albedo : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform float use_texture = 0.0;
uniform float uv_scale = 1.0;
uniform float use_triplanar = 0.0;
uniform float use_world_uv = 0.0;
uniform float shade_floor = 0.22;
uniform float rim_strength = 0.18;
uniform float glow = 0.0;
uniform float use_alpha = 0.0;
uniform float sheen = 0.0;
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.36, 0.48, 1.0);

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
			vec4 painted = texture(albedo_tex, UV * uv_scale);
			if (use_alpha > 0.5 && painted.a < 0.4) {
				discard;
			}
			base *= painted.rgb;
		}
	}
	ALBEDO = base;
	ROUGHNESS = mix(0.92, 0.38, sheen);
	METALLIC = sheen * 0.35;
	SPECULAR = 0.18 + sheen * 0.45;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec3 ivory_rim = vec3(0.96, 0.9, 0.78) * rim * rim_strength;
	EMISSION = base * glow + ivory_rim;
}

void light() {
	float ndotl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float lit = smoothstep(0.0, 0.95, ndotl);
	float band = shade_floor;
	if (lit > 0.8) {
		band = 1.0;
	} else if (lit > 0.52) {
		band = mix(0.68, 1.0, (lit - 0.52) / 0.28);
	} else if (lit > 0.22) {
		band = mix(0.38, 0.68, (lit - 0.22) / 0.3);
	} else {
		band = mix(shade_floor, 0.38, lit / 0.22);
	}
	// Cool ink in the shade, warm lamp light on the lit face.
	vec3 shade = mix(shadow_tint.rgb, vec3(1.0), band);
	DIFFUSE_LIGHT += shade * ATTENUATION * LIGHT_COLOR * ALBEDO;
	if (sheen > 0.01) {
		vec3 half_v = normalize(LIGHT + VIEW);
		float spec = pow(clamp(dot(NORMAL, half_v), 0.0, 1.0), mix(18.0, 48.0, sheen));
		SPECULAR_LIGHT += spec * sheen * ATTENUATION * LIGHT_COLOR * 0.35;
	}
}
