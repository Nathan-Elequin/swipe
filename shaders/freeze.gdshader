shader_type canvas_item;
// Freeze icon litho — glacier blue frost over card art (Pixel 2026-12-25).
uniform float creep : hint_range(0.0, 1.0) = 0.0;
uniform float mix_amt : hint_range(0.0, 1.0) = 0.88;
uniform sampler2D stone_tex : source_color, filter_nearest;
uniform vec3 stone_tint : source_color = vec3(1.0);
void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec3 grain = texture(stone_tex, UV * 7.0).rgb;
	float grey = dot(base.rgb, vec3(0.299, 0.587, 0.114));
	vec3 litho = vec3(grey) * vec3(0.62, 0.80, 0.98);
	vec3 stone_col = mix(litho, grain * vec3(0.80, 0.92, 1.0), 0.58);
	stone_col *= stone_tint;
	float edge = abs(UV.y - creep);
	float crack = 1.0 - smoothstep(0.0, 0.030, edge);
	float stoned = step(UV.y, creep);
	vec3 col = mix(base.rgb, stone_col, stoned * mix_amt);
	col = mix(col, vec3(0.36, 0.56, 0.78) * stone_tint, crack * stoned * 0.9);
	COLOR = vec4(col, base.a);
}
