shader_type canvas_item;
// A printed page: two colours, a screen of dots that thins out, and slow rays behind whoever stands in front.

uniform vec4 top : source_color = vec4(0.16, 0.13, 0.3, 1.0);
uniform vec4 bottom : source_color = vec4(0.85, 0.42, 0.32, 1.0);
uniform vec4 dots : source_color = vec4(0.05, 0.04, 0.075, 0.35);
uniform vec4 ray : source_color = vec4(1.0, 0.8, 0.4, 0.12);
uniform vec2 view = vec2(1920.0, 1080.0);
uniform vec2 centre = vec2(0.3, 0.6);
uniform float cell = 26.0;
uniform float speed = 1.0;
// Where the dots are thickest: 1 at the foot of the page, -1 at the top.
uniform float lean = 1.0;

void fragment() {
	vec2 at = UV * view;
	vec3 color = mix(top.rgb, bottom.rgb, UV.y);
	vec2 from = at - centre * view;
	float turn = atan(from.y, from.x) * 14.0 / 6.2831853 + TIME * 0.012 * speed * 14.0 / 6.2831853;
	float edge = clamp(length(from) * 0.012, 0.02, 40.0);
	float beam = clamp((abs(fract(turn) - 0.5) - 0.25) * edge * 8.0 + 0.5, 0.0, 1.0);
	color = mix(color, ray.rgb, ray.a * beam);
	vec2 grid = mat2(vec2(0.891, 0.454), vec2(-0.454, 0.891)) * at / cell;
	grid.x += TIME * 0.05 * speed;
	float far = length(fract(grid) - 0.5);
	float thick = lean > 0.0 ? UV.y : 1.0 - UV.y;
	thick = smoothstep(0.1, 1.15, thick + 0.06 * sin(at.x * 0.004 + TIME * 0.35 * speed));
	float size = thick * 0.6;
	color = mix(color, dots.rgb, dots.a * smoothstep(size + 0.045, size - 0.045, far) * step(0.03, size));
	COLOR = vec4(color, COLOR.a);
}
