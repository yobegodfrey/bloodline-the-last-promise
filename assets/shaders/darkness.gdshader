shader_type canvas_item;
// Darkness with up to six round holes of light, in pixels of the control, and up to six faces lit by their own eyes.

uniform vec2 view = vec2(1920.0, 1080.0);
uniform vec3 lights[6];
uniform int light_count = 0;
uniform vec3 faces[6];
uniform int face_count = 0;
uniform vec4 face_color : source_color = vec4(0.05, 0.2, 0.15, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 at = UV * view;
	float lit = 0.0;
	for (int i = 0; i < light_count; i++) {
		lit = max(lit, 1.0 - smoothstep(lights[i].z * 0.45, lights[i].z, distance(at, lights[i].xy)));
	}
	float shine = 0.0;
	for (int i = 0; i < face_count; i++) {
		shine = max(shine, 1.0 - smoothstep(faces[i].z * 0.2, faces[i].z, distance(at, faces[i].xy)));
	}
	vec3 dark = mix(vec3(0.01, 0.015, 0.04), face_color.rgb, shine);
	COLOR = vec4(dark, strength * (1.0 - lit) * (1.0 - 0.36 * shine));
}
