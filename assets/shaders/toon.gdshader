shader_type spatial;
render_mode specular_disabled;
// Two-tone anime shading: a light color, a shadow color, and a crisp edge between.
// The directional light picks which color shows. Other lights only tint the surface.

uniform vec3 light_color : source_color = vec3(0.8);
uniform vec3 shade_color : source_color = vec3(0.4);
/** How much separate pieces differ in brightness. */
uniform float piece_variation : hint_range(0.0, 0.5) = 0.05;
/** Strength and size of the soft, painted-looking brightness changes. */
uniform float paint_strength : hint_range(0.0, 0.5) = 0.12;
uniform float paint_scale = 0.5;
/** Brightens the arena's center and darkens its edges. */
uniform float moonlight_pool : hint_range(0.0, 0.5) = 0.0;
/** How strongly colored lights such as the lanterns tint the surface. */
uniform float light_tint : hint_range(0.0, 2.0) = 0.35;

// Must match the ambient light energy in arena.tscn, so shadows show shade_color.
const float SCENE_AMBIENT = 0.4;

varying vec3 world_position;
varying vec3 painted_shade;
varying float brightness;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	vec4 near = vec4(hash(i), hash(i + vec3(1, 0, 0)), hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)));
	vec4 far = vec4(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)));
	vec4 z = mix(near, far, f.z);
	vec2 y = mix(z.xy, z.zw, f.y);
	return mix(y.x, y.y, f.x);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = world_position * paint_scale + 100.0;
	float paint = (value_noise(p) * 4.0 + value_noise(p * 2.0) * 2.0 + value_noise(p * 4.0)) / 7.0;
	// The vertex color holds one random number per piece of the model.
	brightness = 1.0 + paint_strength * (paint * 2.0 - 1.0);
	brightness *= 1.0 + piece_variation * (COLOR.r * 2.0 - 1.0);
	brightness *= 1.0 + moonlight_pool * (1.0 - 2.0 * smoothstep(4.0, 19.0, length(world_position.xz)));
	painted_shade = max(shade_color, vec3(0.001)) * brightness;
	ALBEDO = painted_shade / SCENE_AMBIENT;
	ROUGHNESS = 1.0;
}

void light() {
	float facing = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	vec3 added;
	if (LIGHT_IS_DIRECTIONAL) {
		added = (light_color - shade_color) * brightness * smoothstep(0.22, 0.34, facing);
	} else {
		vec3 color = LIGHT_COLOR / PI;
		color -= min(color.r, min(color.g, color.b));
		added = min(color * facing, vec3(1.0)) * light_tint;
	}
	// Godot multiplies this by ALBEDO, so divide that back out.
	DIFFUSE_LIGHT += added / ALBEDO;
}
