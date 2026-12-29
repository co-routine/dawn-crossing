shader_type canvas_item;
render_mode unshaded;

uniform vec3 cold;
uniform vec3 heat;
uniform float flash;

void fragment() {
    vec2 pixel = SCREEN_UV * vec2(480.0,270.0);
    float hot = heat.z * exp(-length(pixel-heat.xy)/38.0);
    float cool = cold.z * exp(-length(pixel-cold.xy)/34.0);
    vec2 edge = TEXTURE_PIXEL_SIZE * 2.0;
    float rim = 1.0 - 0.25 * (
        texture(TEXTURE, UV+vec2(edge.x,0.0)).a + texture(TEXTURE, UV-vec2(edge.x,0.0)).a +
        texture(TEXTURE, UV+vec2(0.0,edge.y)).a + texture(TEXTURE, UV-vec2(0.0,edge.y)).a);
    vec3 energy = hot*vec3(1.0,0.34,0.07) + cool*vec3(0.11,0.78,1.0);
    COLOR.rgb += (1.0-COLOR.rgb) * (1.0-exp(-energy*(0.63+rim*1.9) - flash));
}
