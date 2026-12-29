shader_type spatial;
// Procedural surfaces for the arena (no textures shipped). Works in world
// space, so one material covers the floor and the walls.
//   pattern 0 = record-shop checkerboard   1 = riveted steel plates
//   pattern 2 = wooden planks              3 = soot-stained brick

uniform int pattern = 0;
uniform vec4 color_a : source_color = vec4(0.1, 0.1, 0.1, 1.0);
uniform vec4 color_b : source_color = vec4(0.9, 0.88, 0.8, 1.0);
uniform vec4 line_color : source_color = vec4(0.05, 0.05, 0.05, 1.0);
uniform float scale = 2.5;
uniform float roughness_value = 0.75;
uniform float metallic_value = 0.0;
uniform float edge_shadow = 0.45; // Darken towards the arena walls.

varying vec3 wpos;
varying vec3 wnorm;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	bool wall = abs(wnorm.y) < 0.5;
	vec2 uv = wall ? vec2(wpos.x + wpos.z, wpos.y) : wpos.xz;
	vec2 g = uv / scale;
	vec3 col = color_a.rgb;
	float rough = roughness_value;
	float metal = metallic_value;
	float grime = vnoise(uv * 0.7) * 0.6 + vnoise(uv * 3.1) * 0.4;

	if (pattern == 0) {
		vec2 c = floor(g);
		float k = mod(c.x + c.y, 2.0);
		col = mix(color_a.rgb, color_b.rgb, k);
		col *= 0.9 + 0.1 * grime;
		vec2 f = fract(g);
		float seam = step(f.x, 0.015) + step(f.y, 0.015);
		col = mix(col, line_color.rgb, clamp(seam, 0.0, 1.0) * 0.5);
	} else if (pattern == 1) {
		vec2 c = floor(g);
		vec2 f = fract(g);
		float tint = hash2(c) * 0.25;
		col = mix(color_a.rgb, color_b.rgb, tint + grime * 0.35);
		float seam = step(f.x, 0.02) + step(f.y, 0.02);
		col = mix(col, line_color.rgb, clamp(seam, 0.0, 1.0));
		// Rivets in each corner of a plate.
		vec2 r = abs(f - 0.5);
		float rivet = 1.0 - smoothstep(0.025, 0.035, length(r - vec2(0.43)));
		col = mix(col, color_b.rgb * 1.4, rivet);
		// Diamond tread.
		vec2 d = fract(uv * 2.2 * mat2(vec2(0.7, 0.7), vec2(-0.7, 0.7)));
		float tread = step(0.85, d.x) * step(d.y, 0.35);
		col *= 1.0 - tread * 0.12;
		metal = metallic_value * (1.0 - grime * 0.5);
	} else if (pattern == 2) {
		float row = floor(g.y * 2.0);
		float along = g.x + hash2(vec2(row, 3.0)) * 7.0;
		float plank = floor(along / 3.0);
		float id = hash2(vec2(row, plank));
		col = mix(color_a.rgb, color_b.rgb, id * 0.7);
		float grain = vnoise(vec2(along * 6.0, g.y * 60.0 + id * 9.0));
		col *= 0.85 + 0.25 * grain;
		float fy = fract(g.y * 2.0);
		float fx = fract(along / 3.0);
		float seam = step(fy, 0.04) + step(fx, 0.006);
		col = mix(col, line_color.rgb, clamp(seam, 0.0, 1.0) * 0.8);
	} else {
		float row = floor(g.y * 3.0);
		vec2 b = vec2(g.x * 1.5 + mod(row, 2.0) * 0.5, g.y * 3.0);
		vec2 f = fract(b);
		float id = hash2(floor(b));
		col = mix(color_a.rgb, color_b.rgb, id * 0.6);
		float mortar = step(f.x, 0.05) + step(f.y, 0.08);
		col = mix(col, line_color.rgb, clamp(mortar, 0.0, 1.0));
		// Soot creeping down from the top of the walls.
		col *= mix(1.0, 0.45, smoothstep(1.5, 4.5, wpos.y) * grime);
	}

	if (!wall) {
		float edge = max(abs(wpos.x), abs(wpos.z));
		col *= 1.0 - edge_shadow * smoothstep(15.0, 19.6, edge);
	} else {
		col *= mix(1.0 - edge_shadow * 0.8, 1.0, smoothstep(-0.5, 1.5, wpos.y));
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
}
