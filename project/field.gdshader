shader_type canvas_item;
render_mode unshaded;

// エディタの地形 PNG。上はセルと面、下は見下ろした高さ。
uniform sampler2D surface : filter_nearest, repeat_disable;
uniform vec4 cold;
uniform vec4 heat;
uniform vec4 danger;
uniform vec4 scorch;
uniform float time;

vec3 normal_for(vec3 raw) {
    float n = dot(floor(raw / 128.0), vec3(1.0, 2.0, 4.0));
    if (n < 1.5) { return vec3(-1, 0, 0); }
    if (n < 2.5) { return vec3(1, 0, 0); }
    if (n < 3.5) { return vec3(0, -1, 0); }
    if (n < 4.5) { return vec3(0, 1, 0); }
    if (n < 5.5) { return vec3(0, 0, -1); }
    return vec3(0, 0, 1);
}

float bounce_light(vec3 p, vec3 n, vec4 lamp) {
    vec3 d = lamp.xyz - p;
    float dist = length(d);
    if (lamp.w <= 0.0 || dist >= 34.0 || dot(n, d) <= 0.0) { return 0.0; }
    float energy = lamp.w * max(0.0, dot(n,d) / max(0.01, dist));
    energy *= 1.0 - smoothstep(5.0, 34.0, dist);
    for (int i = 1; i < 14; i++) {
        vec3 q = p + d * float(i) / 14.0;
        if (min(q.x, q.y) < 0.0 || max(q.x, q.y) >= 128.0) { break; }
        float h = texelFetch(surface, ivec2(q.xy) + ivec2(0,270), 0).r * 255.0;
        if (h > q.z + 0.15) { return energy * 0.06; }
    }
    return energy;
}

void fragment() {
    vec4 raw = floor(texelFetch(surface, ivec2(UV * vec2(480,270)), 0) * 255.0 + 0.5);
    if (raw.a > 0.0 && COLOR.a > 0.0) {
        vec3 n = normal_for(raw.rgb);
        vec3 p = mod(raw.rgb, vec3(128.0)) + 0.5 + n * 0.54;
        float cool = bounce_light(p, n, cold);
        float hot = bounce_light(p, n, heat);
        vec3 tint = vec3(0.16,0.86,1.0) * cool + vec3(1.0,0.33,0.05) * hot;
        float noise = fract(sin(dot(floor(p.xy), vec2(33.51, 13.04))) * 1817.0);
        if (n.z > 0.5 && scorch.w > 0.0) {
            float r = length(p.xy - scorch.xy) + noise * 1.8;
            COLOR.rgb *= 1.0 - (1.0 - smoothstep(3.0, 9.0, r)) * 0.62 * scorch.w;
            tint += vec3(0.8,0.14,0.04) * step(0.72,noise) * (1.0 - smoothstep(1.0,7.0,r)) * scorch.w;
        }
        COLOR.rgb += (1.0 - COLOR.rgb) * (1.0 - exp(-tint * 1.46));
        // 同じ床面で距離を測るため、奥の輪は画面の縦方向に自然に縮む。
        if (danger.w > 0.0 && n.z > 0.5) {
            vec2 d = p.xy - danger.xy;
            float r = length(d);
            float edge = 1.0 - smoothstep(0.18,0.72,abs(r - danger.z));
            float core = (1.0 - smoothstep(0.0, danger.z, r)) * (0.4 + 0.2 * sin(14.0*time));
            float mark = step(0.75, cos(6.0*atan(d.y,d.x) + 4.0*time));
            float rim = (1.0 - smoothstep(0.28,0.75,abs(r-danger.z-1.7))) * mark;
            COLOR.rgb = mix(COLOR.rgb, vec3(1.0,0.17,0.03), danger.w*core);
            COLOR.rgb = mix(COLOR.rgb, vec3(1.0,0.78,0.20), danger.w*(edge+rim));
        }
    }
}
