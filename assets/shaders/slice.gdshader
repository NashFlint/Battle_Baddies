shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A crescent of light left by a blade. The outer edge is the attack's reach.

uniform vec3 accent : source_color = vec3(0.44, 0.94, 0.88);
/** The reach in metres, and half of the angle. */
uniform vec2 size = vec2(2.5, 1.05);
/** 1 sweeps from right to left and -1 from left to right. */
uniform float direction = 1.0;
/** Share of the reach covered by the crescent at its widest. */
uniform float thickness = 0.4;
/** Where the blade is and where the trail ends, from 0 to 1 along the arc. */
uniform float head = 1.0;
uniform float tail = 0.0;

varying vec2 spot;

float noise(float x) {
	float i = floor(x);
	return mix(fract(sin(i * 91.7) * 4375.5), fract(sin((i + 1.0) * 91.7) * 4375.5), smoothstep(0.0, 1.0, x - i));
}

void vertex() {
	spot = vec2(VERTEX.x, -VERTEX.z);
}

void fragment() {
	float along = 0.5 - direction * atan(spot.x, spot.y) / (2.0 * size.y);
	float trail = clamp((along - tail) / max(head - tail, 0.001), 0.0, 1.0);
	float inside = step(0.0, along) * step(along, 1.0) * step(tail, along) * step(along, head);
	// Pointed at both ends and widest near the blade.
	float width = thickness * size.x * pow(sin(trail * PI), 0.6) * mix(0.6, 1.0, trail);
	float depth = (size.x - length(spot)) / max(width, 0.001);
	float soft = max(fwidth(depth), 0.001);
	float shape = smoothstep(0.0, soft, depth) * (1.0 - smoothstep(1.0 - soft, 1.0, depth)) * inside;

	float streaks = noise(length(spot) * 16.0);
	float core = 1.0 - smoothstep(0.12, 0.38, depth + streaks * 0.12);
	ALBEDO = mix(accent * mix(1.0, 0.55, depth), vec3(1.5), core);
	ALPHA = shape * mix(1.0 - depth * (0.45 + 0.5 * streaks), 1.0, core) * (1.0 - tail * 0.5);
}
