shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// A slightly larger, inside-out copy of the model that shows as a dark outline.

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
/** Outline thickness in metres, before the model is scaled. */
uniform float width = 0.008;
/** Moves the outline away from the camera, so it only shows around the edges and not
    in small creases such as the mouth. */
uniform float push_back = 0.02;
/** The outline is a darkened version of the surface color. */
uniform float darkness : hint_range(0.0, 1.0) = 0.25;

void vertex() {
	vec3 camera = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	VERTEX += NORMAL * width + normalize(VERTEX - camera) * push_back;
}

void fragment() {
	vec4 color = texture(albedo_texture, UV);
	ALBEDO = color.rgb * darkness * vec3(0.8, 0.7, 1.0);
	ALPHA = color.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
