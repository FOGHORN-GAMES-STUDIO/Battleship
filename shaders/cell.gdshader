shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 albedo_color : source_color = vec4(0.08, 0.28, 0.42, 1.0);
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform float metallic_amount = 0.35;
uniform float roughness_amount = 0.45;
uniform float pulse_speed = 0.0;

void fragment() {
	float pulse = 1.0;
	if (pulse_speed > 0.01) {
		pulse = 0.75 + 0.25 * sin(TIME * pulse_speed);
	}
	ALBEDO = albedo_color.rgb;
	METALLIC = metallic_amount;
	ROUGHNESS = roughness_amount;
	EMISSION = emission_color.rgb * emission_energy * pulse;
}
