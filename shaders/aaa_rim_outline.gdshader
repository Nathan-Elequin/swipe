shader_type canvas_item;
// Tier outline + AAA top-edge rim for TextureRect sprites (combat stage).

uniform vec4 outline_color : source_color = vec4(0.753, 0.502, 0.314, 1.0);
uniform float outline_size : hint_range(0.0, 3.0) = 1.5;
uniform vec4 rim_color : source_color = vec4(0.941, 0.902, 0.824, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.64;
uniform float outline_luma_max : hint_range(0.0, 1.0) = 0.12;
uniform float rim_enabled : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * outline_size;
	float glow = 0.0;
	glow = max(glow, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
	glow = max(glow, texture(TEXTURE, UV + vec2(-px.x, 0.0)).a);
	glow = max(glow, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
	glow = max(glow, texture(TEXTURE, UV + vec2(0.0, -px.y)).a);
	glow = max(glow, texture(TEXTURE, UV + vec2(px.x, px.y)).a);
	glow = max(glow, texture(TEXTURE, UV + vec2(-px.x, px.y)).a);
	glow = max(glow, texture(TEXTURE, UV + vec2(px.x, -px.y)).a);
	glow = max(glow, texture(TEXTURE, UV + vec2(-px.x, -px.y)).a);
	vec4 ring = vec4(outline_color.rgb, outline_color.a * glow);
	vec4 base = mix(ring, col, col.a);

	if (rim_enabled > 0.5 && col.a >= 0.08) {
		float luma = dot(col.rgb, vec3(0.299, 0.587, 0.114));
		if (luma > outline_luma_max) {
			vec2 n = TEXTURE_PIXEL_SIZE;
			float a_up = texture(TEXTURE, UV + vec2(0.0, -n.y)).a;
			float a_up2 = texture(TEXTURE, UV + vec2(0.0, -2.0 * n.y)).a;
			float edge1 = step(a_up, 0.08);
			float edge2 = step(a_up2, 0.08) * (1.0 - edge1);
			float rim = edge1 * rim_strength + edge2 * rim_strength * 0.5;
			base.rgb = mix(base.rgb, rim_color.rgb, rim * col.a);
		}
	}
	COLOR = base;
}
