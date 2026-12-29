shader_type spatial;
// Egghead shell: ivory with optional gold-leaf veins (high-tier eggs, here the
// player), hairline cracks that spread while stunned, and a dithered fade for
// PIANO (hushed). The fade discards pixels instead of using alpha, so hushed
// eggs stay in the opaque pass: no sorting problems and they keep their shadow.

uniform vec4 base_color : source_color = vec4(0.97, 0.93, 0.83, 1.0);
uniform float gold_veins : hint_range(0.0, 1.0) = 0.0;
uniform float crack : hint_range(0.0, 1.0) = 0.0;
uniform float hush : hint_range(0.0, 1.0) = 0.0;

varying vec3 obj_pos;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

// 1 along the "valleys" of the noise: thin branching lines.
float ridge(vec3 p) {
	return 1.0 - abs(noise(p) * 2.0 - 1.0);
}

void vertex() {
	obj_pos = VERTEX;
}

void fragment() {
	if (hush > 0.0) {
		float r = fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453);
		if (r < hush) {
			discard;
		}
	}
	vec3 col = base_color.rgb;
	float rough = 0.5;
	float metal = 0.0;

	// Thin branching veins: where two ridge fields both peak.
	float v1 = ridge(obj_pos * 3.0);
	float v2 = ridge(obj_pos * 6.5 + vec3(1.7));
	float vein = max(smoothstep(0.94, 0.975, v1), smoothstep(0.965, 0.99, v2) * 0.8) * gold_veins;
	col = mix(col, vec3(1.0, 0.8, 0.25), vein);
	metal = mix(metal, 0.9, vein);
	rough = mix(rough, 0.25, vein);

	float c = ridge(obj_pos * vec3(4.5, 2.2, 4.5) + vec3(3.1)) * 0.7 + ridge(obj_pos * 11.0) * 0.3;
	float w = 0.09 * crack;
	float line = smoothstep(1.0 - w, 1.0 - w * 0.4, c) * step(0.001, crack);
	col = mix(col, vec3(0.16, 0.08, 0.05), line);

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = vec3(1.0, 0.65, 0.15) * vein * 0.6;
}
