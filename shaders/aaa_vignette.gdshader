shader_type canvas_item;
// Background-only vignette. Multiply dark corners up to ~34%.

uniform vec4 vignette_color : source_color = vec4(0.047, 0.051, 0.071, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.34;
uniform float inner : hint_range(0.0, 1.0) = 0.42;
uniform float outer : hint_range(0.0, 1.5) = 1.05;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float d = length(uv);
	float t = smoothstep(inner, outer, d);
	float a = t * strength;
	COLOR = vec4(vignette_color.rgb, a);
}
