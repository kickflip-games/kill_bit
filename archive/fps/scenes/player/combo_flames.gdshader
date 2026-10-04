shader_type canvas_item;
render_mode unshaded;

// Driven by game time so the fire freezes with the combo during pause.
uniform float effect_time = 0.0;
uniform float heat : hint_range(0.0, 1.0) = 0.0;
uniform float burst : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float t = effect_time;
	float edge = smoothstep(0.0, 0.12, uv.x) * smoothstep(0.0, 0.12, 1.0 - uv.x);
	float tongues = 0.5 + 0.25 * sin(uv.x * 49.0 + t * 7.0)
		+ 0.15 * sin(uv.x * 83.0 - t * 11.0)
		+ 0.10 * sin(uv.x * 121.0 + t * 5.0);
	float height = (0.2 + tongues * (0.3 + heat * 0.28) + burst * 0.1) * edge;
	float rise = 1.0 - uv.y;
	float flame = (1.0 - smoothstep(height - 0.07, height, rise));
	float core = (1.0 - smoothstep(0.0, max(height * 0.55, 0.001), rise));
	vec3 color = mix(vec3(0.85, 0.015, 0.035), vec3(1.0, 0.86, 0.8), core * core);
	float glow = exp(-rise * 7.0) * edge * 0.25;
	float sparks = 0.0;
	for (int i = 0; i < 8; i++) {
		float seed = float(i);
		float life = fract(t * (0.4 + seed * 0.037) + seed * 0.137);
		vec2 point = vec2(fract(seed * 0.618 + sin(t * 2.0 + seed) * 0.025), 1.0 - life);
		vec2 d = (uv - point) * vec2(2.3, 1.0);
		sparks += (1.0 - smoothstep(0.005, 0.018, length(d))) * sin(life * 3.14159);
	}
	COLOR = vec4(mix(color, vec3(1.0, 0.6, 0.5), clamp(sparks, 0.0, 1.0)),
		clamp(flame * 0.78 + glow + sparks * heat, 0.0, 1.0));
}
