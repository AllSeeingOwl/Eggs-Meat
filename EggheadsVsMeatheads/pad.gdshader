shader_type spatial;
// Station / tile floor pad: a glowing rim, a darker inlaid field with fine
// rings or stripes, and a slow pulse so "stand here" reads from across the room.

uniform vec4 base_color : source_color = vec4(0.3, 0.5, 1.0, 1.0);
uniform float half_size = 3.0;
uniform bool square = false;
uniform float metal = 0.0;
uniform float glow = 0.6;

varying vec3 opos;

void vertex() {
	opos = VERTEX;
}

void fragment() {
	vec2 p = opos.xz / half_size;
	float d = square ? max(abs(p.x), abs(p.y)) : length(p);
	vec3 base = base_color.rgb;
	vec3 col = base * 0.55;
	if (square) {
		float stripe = step(0.5, fract((p.x + p.y) * 3.0));
		col = mix(col, base * 0.7, stripe * 0.5);
	} else {
		float ring = step(0.5, fract(d * 5.0));
		col = mix(col, base * 0.7, ring * 0.45);
	}
	float pulse = 0.6 + 0.4 * sin(TIME * 2.5);
	float rim = smoothstep(0.84, 0.88, d) * (1.0 - smoothstep(0.96, 0.995, d));
	float inner = smoothstep(0.74, 0.76, d) * (1.0 - smoothstep(0.77, 0.79, d));
	col = mix(col, base * 1.25 + 0.15, max(rim, inner * 0.7));
	ALBEDO = col;
	ROUGHNESS = 0.45;
	METALLIC = metal;
	EMISSION = base * (rim * pulse + inner * 0.3) * glow;
}
