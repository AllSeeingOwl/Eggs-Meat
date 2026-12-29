shader_type canvas_item;
// The Meathead's Intimidation Aura: drains colour from the screen and darkens
// the edges with a red pulse as it closes in on you.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(grey), strength * 0.6);
	vec2 d = SCREEN_UV - 0.5;
	float edge = smoothstep(0.25, 0.75, length(d * vec2(1.3, 1.0)));
	float pulse = 0.75 + 0.25 * sin(TIME * 6.0);
	c = mix(c, vec3(0.4, 0.0, 0.03), edge * strength * 0.75 * pulse);
	COLOR = vec4(c, 1.0);
}
