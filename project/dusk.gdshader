shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_nearest, repeat_disable;

// ドットの境界を保ったまま、画面左上の夕日と舞う火の粉を重ねる。
void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 base = texture(scene, uv).rgb;
	vec2 delta = (uv - vec2(0.32, 0.03)) * vec2(1.7, 1.0);
	float haze = 0.42 * exp(-dot(delta, delta) * 6.0);
	float x = uv.x - 0.31 * uv.y;
	float rays = smoothstep(0.38, 0.98, sin(51.0 * x) * 0.63 + sin(112.0 * x) * 0.37);
	float light = haze + rays * 0.14 * (1.0 - uv.y);
	base += (1.0 - base) * vec3(1.0, 0.77, 0.41) * light;
	float edge = smoothstep(0.33, 0.74, length(uv - 0.5));
	base = mix(base, vec3(0.08, 0.08, 0.23), 0.36 * edge);
	vec2 grid = (uv * vec2(480.0, 270.0) + vec2(-4.0, 7.0) * TIME) / 43.0;
	vec2 cell = floor(grid);
	vec2 seed = fract(sin(vec2(dot(cell, vec2(17.1, 3.7)), dot(cell, vec2(19.3, 7.6)))) * 471.9);
	vec2 p = seed * 0.75 + 0.125 + vec2(sin(TIME + seed.y * 6.28) * 0.1, 0.0);
	float spark = 1.0 - smoothstep(0.01, 0.027, length(fract(grid) - p));
	COLOR = vec4(mix(base, vec3(1.0, 0.92, 0.61), spark * (0.5 + 0.5 * sin(TIME * 2.0 + seed.x * 6.28))), 1.0);
}
