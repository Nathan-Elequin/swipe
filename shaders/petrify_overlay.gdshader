shader_type canvas_item;
// Compat path for Freeze overlay (same glacier blue as freeze_overlay.gdshader).
uniform sampler2D stone_tex : source_color, filter_nearest;
uniform float amount : hint_range(0.0, 1.0) = 0.52;
uniform vec3 stone_tint : source_color = vec3(1.0);
void fragment() {
	vec3 gtex = texture(stone_tex, UV * 13.0).rgb;
	float g = dot(gtex, vec3(0.30, 0.50, 0.20));
	vec3 col = vec3(0.55, 0.78, 0.96) * mix(0.80, 1.14, g);
	col *= stone_tint;
	float a = amount * mix(0.40, 0.80, g);
	COLOR = vec4(col, a);
}
