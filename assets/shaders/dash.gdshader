shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
// Streaks along the path of a dash. They appear behind the runner, then thin out.

uniform vec3 accent : source_color = vec3(0.4, 0.9, 0.9);
/** How much of the path has been covered, from 0 to 1. */
uniform float front = 1.0;
/** Goes from 0 to 1 as the streaks disappear. */
uniform float fade = 0.0;

float random(float x) {
	return fract(sin(x * 91.7) * 4375.5);
}

void fragment() {
	// Along the path: 0 is the start and 1 is the end.
	float along = 1.0 - UV.y;
	float lane = floor(UV.x * 9.0);
	float across = abs(fract(UV.x * 9.0) - 0.5) * 2.0;
	float begin = random(lane) * 0.45 + fade * 0.6;
	float end = min(front, 0.65 + random(lane + 20.0) * 0.35);
	float inside = step(begin, along) * step(along, end);
	float width = (along - begin) / max(end - begin, 0.01) * (1.0 - fade);
	float streak = inside * step(across, width * (0.35 + random(lane + 40.0) * 0.5));
	ALBEDO = mix(accent, vec3(1.0), 0.35) * 1.4;
	ALPHA = streak * (1.0 - fade) * 0.85;
}
