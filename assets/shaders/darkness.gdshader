shader_type canvas_item;
// Darkness with up to six round holes of light, in pixels of the control.

uniform vec2 view = vec2(1920.0, 1080.0);
uniform vec3 lights[6];
uniform int light_count = 0;
uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 at = UV * view;
	float lit = 0.0;
	for (int i = 0; i < light_count; i++) {
		lit = max(lit, 1.0 - smoothstep(lights[i].z * 0.45, lights[i].z, distance(at, lights[i].xy)));
	}
	COLOR = vec4(0.01, 0.015, 0.04, strength * (1.0 - lit));
}
