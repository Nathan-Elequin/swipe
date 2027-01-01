shader_type canvas_item;
render_mode unshaded, blend_mix;

// Telescope-fan intro: composite hubless wedges + optional brass rim tint.
// UV is the full wheel texture. Angles: 0 at 12 o'clock, clockwise.

uniform sampler2D hubless_tex : source_color, filter_nearest;
uniform vec2 tex_size = vec2(594.0, 594.0);
uniform float R_px = 297.0;
uniform float hub_r_px = 101.0;
uniform float progress_0 = 0.0;
uniform float progress_1 = 0.0;
uniform float progress_2 = 0.0;
uniform float progress_3 = 0.0;
uniform float progress_4 = 0.0;
uniform float progress_5 = 0.0;
uniform float brass_u = -1.0;
uniform float brass_fade = 1.0;
uniform vec3 brass_rgb = vec3(0.839, 0.659, 0.306);

float ang_cw(vec2 p) {
	float a = degrees(atan(p.x, -p.y));
	if (a < 0.0) {
		a += 360.0;
	}
	return a;
}

bool in_wedge(float ang, float a0, float a1) {
	a0 = mod(a0, 360.0);
	a1 = mod(a1, 360.0);
	ang = mod(ang, 360.0);
	if (abs(a0 - a1) < 0.001) {
		return false;
	}
	if (a0 < a1) {
		return ang >= a0 && ang < a1;
	}
	return ang >= a0 || ang < a1;
}

float prog_at(int i) {
	if (i == 0) return progress_0;
	if (i == 1) return progress_1;
	if (i == 2) return progress_2;
	if (i == 3) return progress_3;
	if (i == 4) return progress_4;
	return progress_5;
}

vec2 dir_cw(float deg) {
	float r = radians(deg);
	return vec2(sin(r), -cos(r));
}

void fragment() {
	vec2 half = tex_size * 0.5;
	vec2 p = UV * tex_size - half;
	float dist = length(p);
	float ang = ang_cw(p);
	vec4 col = vec4(0.0);

	if (dist <= R_px + 1.5) {
		for (int i = 0; i < 6; i++) {
			float pr = prog_at(i);
			if (pr <= 0.001) {
				continue;
			}
			float a0 = float(i) * 60.0 - 30.0;
			float a1 = float(i) * 60.0 + 30.0;
			if (i == 0) {
				float rr = hub_r_px * 0.2 + (R_px + 2.0 - hub_r_px * 0.2) * pr;
				if (dist <= rr && in_wedge(ang, a0, a1)) {
					col = texture(hubless_tex, UV);
				}
			} else {
				float rot = -60.0 * (1.0 - pr);
				float lead = a0 + 60.0 * pr;
				if (!in_wedge(ang, a0, lead)) {
					continue;
				}
				// Sample hubless at the pre-rotation location (content swings CW into seat).
				float src_ang = ang - rot;
				vec2 src_p = dir_cw(src_ang) * dist;
				vec2 src_uv = (src_p + half) / tex_size;
				if (src_uv.x < 0.0 || src_uv.y < 0.0 || src_uv.x > 1.0 || src_uv.y > 1.0) {
					continue;
				}
				// Only keep pixels that belong to this slice in the seated texture.
				if (!in_wedge(src_ang, a0, a1)) {
					continue;
				}
				vec4 sample_c = texture(hubless_tex, src_uv);
				if (sample_c.a > col.a) {
					col = sample_c;
				}
			}
		}
	}

	// Brass rim chase on the outer band (R-16 .. R-2), clockwise from 12.
	if (brass_u >= 0.0 && brass_fade > 0.001 && dist >= R_px - 16.0 && dist <= R_px - 2.0) {
		float front = brass_u * 360.0 * 1.15;
		if (ang <= front || front >= 360.0) {
			float a = 0.72 * brass_fade;
			col.rgb = mix(col.rgb, brass_rgb, a);
			col.a = max(col.a, a);
		}
	}

	if (col.a < 0.01) {
		discard;
	}
	COLOR = col;
}
