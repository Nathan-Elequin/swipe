shader_type canvas_item;
render_mode blend_mul;
// Cool crypt wash for the background layer (multiply).
// Shadows lean toward #8fa4c8 without sampling the screen buffer.
// Must use blend_mul: MIX + mid cool RGB brightens dark dungeon floors.

uniform vec4 shadow_tint : source_color = vec4(0.561, 0.643, 0.784, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.22;
uniform float contrast_boost : hint_range(0.0, 0.2) = 0.05;
uniform float desat : hint_range(0.0, 0.2) = 0.04;

void fragment() {
	vec2 uv = UV;
	// Slightly stronger at top/corners so the floor candle warmth still reads.
	float edge = length((uv - vec2(0.5, 0.42)) * vec2(1.15, 1.35));
	float w = clamp(mix(0.55, 1.0, edge), 0.0, 1.0) * strength;
	vec3 cool = shadow_tint.rgb;
	// Encode as a multiply factor (1 = no change). Pair with BLEND_MODE_MUL —
	// MIX + mid cool RGB was brightening dark dungeon floors into a wash.
	vec3 mul = mix(vec3(1.0), cool, w);
	mul = mix(mul, vec3(dot(mul, vec3(0.299, 0.587, 0.114))), desat);
	mul *= 1.0 - contrast_boost * 0.35 * w;
	COLOR = vec4(mul, 1.0);
}
