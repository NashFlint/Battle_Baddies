shader_type spatial;
render_mode unshaded;
// A plain color that ignores lighting. A strength above 1 makes it glow.

uniform vec3 color : source_color = vec3(1.0);
uniform float strength = 1.0;

void fragment() {
	ALBEDO = color * strength;
}
