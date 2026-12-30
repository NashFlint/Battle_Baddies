shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Draws an attack area in the HUD's style: dark glass, a gold frame and gems.
// The outside of the gold frame is exactly where the attack reaches.

/** The user's color: used for the inner line, the gems and the progress fill. */
uniform vec3 accent : source_color = vec3(0.44, 0.94, 0.88);
/** 0 draws a rectangle and 1 draws a circle or a wedge. */
uniform int shape = 0;
/** Rectangle: width and length. Wedge: radius and half of the angle. */
uniform vec2 size = vec2(1.0);
/** How much of the area is filled, from the near end to the far end. */
uniform float progress = 0.0;
/** 1 while the attack hits. */
uniform float hit = 0.0;

const vec3 GLASS = vec3(0.014, 0.024, 0.075);
const vec3 GOLD_LIGHT = vec3(1.0, 0.82, 0.40);
const vec3 GOLD_DARK = vec3(0.60, 0.31, 0.08);
const float FRAME = 0.09;
const float LINE = 0.05;
const float CORNER = 0.2;
const float GEM = 0.2;

varying vec2 spot;  // x is to the right and y is forward, in metres.

float box_distance(vec2 p) {
	vec2 q = abs(p - vec2(0.0, size.y / 2.0)) - size / 2.0 + CORNER;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - CORNER;
}

float wedge_distance(vec2 p) {
	float edge = length(p) - size.x;
	if (size.y < PI - 0.001) {
		edge = max(edge, abs(p.x) * cos(size.y) - p.y * sin(size.y));
	}
	return edge;
}

float gem_distance(vec2 p) {
	p = abs(p);
	return (p.x + p.y - GEM) * 0.7071;
}

void vertex() {
	spot = vec2(VERTEX.x, -VERTEX.z);
}

void fragment() {
	float edge;
	float gem;
	float amount;
	if (shape == 0) {
		edge = box_distance(spot);
		gem = gem_distance(spot - vec2(0.0, size.y));
		amount = spot.y / size.y;
	} else {
		edge = wedge_distance(spot);
		vec2 p = spot;
		if (size.y >= PI - 0.001) {
			// A full circle has a gem on each of its four sides.
			p = abs(p);
			p = p.x > p.y ? p.yx : p;
		}
		gem = gem_distance(p - vec2(0.0, size.x));
		amount = length(spot) / size.x;
	}
	float soft = max(fwidth(edge), 0.001);
	float gem_soft = max(fwidth(gem), 0.001);

	// Glass, then the progress fill, then the bright moment of the hit.
	vec3 color = mix(GLASS, accent, 0.2);
	float alpha = 0.45;
	float filled = step(amount, progress) * step(0.001, progress);
	color = mix(color, accent, filled * 0.75);
	alpha = mix(alpha, 0.6, filled);
	color = mix(color, mix(accent, vec3(1.0), 0.35), hit);
	alpha = mix(alpha, 0.8, hit);

	// Accent line just inside the gold frame.
	float line = smoothstep(-FRAME - LINE - soft, -FRAME - LINE, edge);
	color = mix(color, accent, line);
	alpha = mix(alpha, 0.95, line);
	float frame = smoothstep(-FRAME - soft, -FRAME, edge);
	color = mix(color, mix(GOLD_LIGHT, GOLD_DARK, clamp(edge / FRAME + 1.0, 0.0, 1.0)), frame);
	alpha = mix(alpha, 1.0, frame);
	alpha *= 1.0 - smoothstep(-soft, 0.0, edge);

	// Gems sit on top of the frame, each with a thin gold edge.
	float gem_shape = 1.0 - smoothstep(-gem_soft, 0.0, gem);
	float gem_inside = 1.0 - smoothstep(-0.035 - gem_soft, -0.035, gem);
	color = mix(color, mix(GOLD_DARK, accent, gem_inside), gem_shape);
	ALBEDO = color;
	ALPHA = max(alpha, gem_shape);
}
