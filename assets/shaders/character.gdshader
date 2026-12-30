shader_type spatial;
render_mode specular_disabled, cull_disabled, alpha_to_coverage;
// Anime shading for characters: the painted texture, a tinted shadow, and a crisp
// edge between them. The directional light picks which one shows.

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
/** Multiplied with the texture where the surface is in shadow. */
uniform vec3 shade_tint : source_color = vec3(0.7);
/** Higher values keep more of the surface lit. */
uniform float shade_offset : hint_range(-1.0, 1.0) = 0.0;
uniform float edge_softness : hint_range(0.0, 1.0) = 0.05;
/** How much shadows cast by other things darken this. Zero for the face, where
    cast shadows look bad. */
uniform float shadow_strength : hint_range(0.0, 1.0) = 1.0;
uniform float light_tint : hint_range(0.0, 2.0) = 0.25;

// Must match the ambient light energy in arena.tscn.
const float SCENE_AMBIENT = 0.4;

varying vec3 lit_color;

void fragment() {
	vec4 color = texture(albedo_texture, UV);
	lit_color = color.rgb;
	ALBEDO = max(lit_color * shade_tint, vec3(0.002)) / SCENE_AMBIENT;
	ALPHA = color.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(albedo_texture, 0));
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 1.0;
}

void light() {
	vec3 added;
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = smoothstep(-edge_softness, edge_softness, dot(NORMAL, LIGHT) + shade_offset);
		lit *= mix(1.0, smoothstep(0.3, 0.7, ATTENUATION), shadow_strength);
		added = lit_color * (1.0 - shade_tint) * lit;
	} else {
		vec3 color = LIGHT_COLOR / PI;
		color -= min(color.r, min(color.g, color.b));
		added = min(color * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION, vec3(1.0)) * light_tint;
	}
	DIFFUSE_LIGHT += added / ALBEDO;
}
