shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Glowing cracks and a shockwave on the ground. Stays inside the attack's area.

uniform vec3 accent : source_color = vec3(0.44, 0.94, 0.88);
/** 0 is a rectangle and 1 is a circle, matching the attack area shader. */
uniform int shape = 0;
/** Rectangle: width and length. Circle: radius. */
uniform vec2 size = vec2(1.0);
/** How far the shockwave has travelled. 1 is the far end. */
uniform float front = 1.0;
/** Goes from 0 to 1 as the cracks cool down. */
uniform float fade = 0.0;
/** Makes each slam crack differently. */
uniform vec2 variation = vec2(0.0);

const vec3 DARK = vec3(0.014, 0.024, 0.075);

varying vec2 spot;

vec2 random(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5);
}

// Distance to the nearest border between random cells.
float crack_distance(vec2 p) {
	vec2 cell = floor(p);
	vec2 inner = p - cell;
	vec2 nearest = vec2(0.0);
	vec2 to_nearest = vec2(0.0);
	float best = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 offset = vec2(float(x), float(y));
			vec2 to_point = offset + random(cell + offset) - inner;
			if (dot(to_point, to_point) < best) {
				best = dot(to_point, to_point);
				to_nearest = to_point;
				nearest = offset;
			}
		}
	}
	float border = 8.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 offset = nearest + vec2(float(x), float(y));
			vec2 to_point = offset + random(cell + offset) - inner;
			vec2 between = to_point - to_nearest;
			if (dot(between, between) > 0.0001) {
				border = min(border, dot(0.5 * (to_nearest + to_point), normalize(between)));
			}
		}
	}
	return border;
}

void vertex() {
	spot = vec2(VERTEX.x, -VERTEX.z);
}

void fragment() {
	float reach = shape == 0 ? size.y : size.x;
	float travelled = shape == 0 ? spot.y : length(spot);
	float edge = shape == 0
			? max(abs(spot.x) - size.x / 2.0, max(-spot.y, spot.y - size.y))
			: length(spot) - size.x;
	float inside = 1.0 - smoothstep(-0.12, 0.0, edge);
	float behind = front * reach - travelled;
	float passed = smoothstep(0.0, 0.05, behind);

	// Cracks are widest in the middle of the area and close as they fade.
	float middle = clamp(-edge / 0.6, 0.0, 1.0);
	float crack = crack_distance(spot * 1.5 + variation) / 1.5;
	float width = 0.075 * mix(0.25, 1.0, middle) * (1.0 - fade * 0.8);
	float hot = 1.0 - smoothstep(width * 0.5, width * 0.5 + 0.02, crack);
	float rim = 1.0 - smoothstep(width + 0.03, width + 0.06, crack);
	float cooled = 1.0 - fade;

	vec3 color = mix(DARK, accent * 1.5, hot);
	float alpha = max(rim * 0.9, 0.28 * middle) * passed * min(cooled * 2.0, 1.0);

	// The shockwave: a bright band at the front with a softer tail behind it.
	float moving = 1.0 - smoothstep(1.0, 1.25, front);
	float wave = exp(-max(behind, 0.0) * 3.5) * passed * moving;
	color = mix(color, mix(accent, vec3(1.6), smoothstep(0.5, 0.95, wave)), wave);
	alpha = max(alpha, wave);
	ALBEDO = color;
	ALPHA = alpha * inside;
}
