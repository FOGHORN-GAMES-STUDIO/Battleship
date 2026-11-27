shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 hull_color : source_color = vec4(0.72, 0.76, 0.82, 1.0);
uniform vec4 accent_color : source_color = vec4(0.15, 0.45, 0.75, 1.0);
uniform float metallic_amount = 0.85;
uniform float roughness_amount = 0.28;

void fragment() {
	float band = step(0.72, UV.y);
	ALBEDO = mix(hull_color.rgb, accent_color.rgb, band * 0.35);
	METALLIC = metallic_amount;
	ROUGHNESS = roughness_amount;
	SPECULAR = 1.0;
}
