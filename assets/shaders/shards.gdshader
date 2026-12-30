shader_type spatial;
render_mode unshaded, shadows_disabled;
// Crystal shards that burst out of the ground as a shockwave passes them.

uniform vec3 accent : source_color = vec3(0.44, 0.94, 0.88);
/** How far the shockwave has travelled, in seconds and as a share of the area. */
uniform float time = 0.0;
uniform float travel = 0.1;

const float RISE = 0.05;
const float HOLD = 0.14;
const float SINK = 0.18;

varying float height;
varying vec3 facet;

void vertex() {
	// The first custom value is where the shard is along the shockwave's path.
	float age = time - INSTANCE_CUSTOM.x * travel;
	float grown = smoothstep(0.0, RISE, age) * (1.0 - smoothstep(HOLD, HOLD + SINK, age));
	height = VERTEX.y + 0.5;
	VERTEX = vec3(VERTEX.x * min(grown * 1.5, 1.0), height * grown, VERTEX.z * min(grown * 1.5, 1.0));
	facet = NORMAL;
}

void fragment() {
	float side = 0.5 + 0.5 * dot(normalize(facet), normalize(vec3(-0.6, 0.3, 0.7)));
	ALBEDO = mix(accent * mix(0.3, 1.0, step(0.5, side)), vec3(1.4), smoothstep(0.45, 1.0, height) * 0.8);
}
