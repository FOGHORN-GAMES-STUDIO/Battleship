shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.03, 0.16, 0.32, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.1, 0.48, 0.58, 1.0);
uniform vec4 foam_color : source_color = vec4(0.85, 0.95, 1.0, 1.0);
uniform float wave_scale = 0.04;
uniform float wave_height = 0.55;
uniform float wave_speed = 0.45;
uniform float foam_strength = 0.4;
uniform float metallic_amount = 0.2;
uniform float roughness_amount = 0.12;
uniform float fresnel_power = 3.0;

varying float v_wave;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.05;
		a *= 0.5;
	}
	return v;
}

float wave(vec2 p, float t) {
	float w1 = sin(p.x * 1.6 + t * 1.2) * cos(p.y * 1.05 - t * 0.85);
	float w2 = sin((p.x + p.y) * 2.1 - t * 1.4) * 0.45;
	float w3 = fbm(p * 1.5 + vec2(t * 0.15, -t * 0.12)) * 2.0 - 1.0;
	return (w1 + w2) * 0.5 + w3 * 0.55;
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	vec2 p = world.xz * wave_scale;
	float h = wave(p, t) * wave_height;
	float hx = wave(p + vec2(0.06, 0.0), t) * wave_height;
	float hz = wave(p + vec2(0.0, 0.06), t) * wave_height;
	VERTEX.y += h;
	vec3 tangent = normalize(vec3(0.06, hx - h, 0.0));
	vec3 bitangent = normalize(vec3(0.0, hz - h, 0.06));
	NORMAL = normalize(cross(bitangent, tangent));
	v_wave = h;
}

void fragment() {
	float height_factor = clamp((v_wave / max(wave_height, 0.001)) * 0.5 + 0.5, 0.0, 1.0);
	vec3 water = mix(deep_color.rgb, shallow_color.rgb, height_factor);
	float foam = smoothstep(0.6, 0.95, height_factor) * foam_strength;
	water = mix(water, foam_color.rgb, clamp(foam, 0.0, 1.0));
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), fresnel_power);
	ALBEDO = mix(water, vec3(0.55, 0.75, 0.95), fresnel * 0.45);
	METALLIC = metallic_amount;
	ROUGHNESS = mix(roughness_amount, 0.4, foam);
	SPECULAR = 0.85;
	EMISSION = foam_color.rgb * foam * 0.08;
}
