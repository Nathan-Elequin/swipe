shader_type canvas_item;
// Top-edge rim light: lighten pixels just under a top-facing outline.
// 1 native px full strength + half-strength second px. Outline #100e0c stays dark.

uniform vec4 rim_color : source_color = vec4(0.941, 0.902, 0.824, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.64;
uniform float outline_luma_max : hint_range(0.0, 1.0) = 0.12;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	if (col.a < 0.08) {
		COLOR = col;
		return;
	}
	float luma = dot(col.rgb, vec3(0.299, 0.587, 0.114));
	// Leave the 1px dark outline alone.
	if (luma <= outline_luma_max) {
		COLOR = col;
		return;
	}
	vec2 px = TEXTURE_PIXEL_SIZE;
	float a_up = texture(TEXTURE, UV + vec2(0.0, -px.y)).a;
	float a_up2 = texture(TEXTURE, UV + vec2(0.0, -2.0 * px.y)).a;
	float edge1 = step(a_up, 0.08);
	float edge2 = step(a_up2, 0.08) * (1.0 - edge1);
	float rim = edge1 * rim_strength + edge2 * rim_strength * 0.5;
	vec3 lit = mix(col.rgb, rim_color.rgb, rim);
	COLOR = vec4(lit, col.a);
}
