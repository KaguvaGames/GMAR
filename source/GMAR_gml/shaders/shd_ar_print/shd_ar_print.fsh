precision highp float;
varying vec2 v_uv;
varying vec3 v_view;
varying vec4 v_colour;
uniform sampler2D u_depth;
uniform vec4 u_proj;
uniform vec4 u_hide;        // 1: look at the depth; tolerance; 1: a card with round corners
bool ar_hidden(vec3 view) {
    vec2 ndc = vec2(view.x * u_proj.x + view.z * u_proj.z, view.y * u_proj.y + view.z * u_proj.w) / -view.z;
    vec4 d = texture2D(u_depth, vec2(ndc.x * 0.5 + 0.5, 0.5 - ndc.y * 0.5));
    float metres = (floor(d.r * 255.0 + 0.5) * 256.0 + floor(d.g * 255.0 + 0.5)) * 0.001;
    return d.b > 0.5 && metres + u_hide.y < -view.z;
}
void main() {
    if (u_hide.x > 0.5 && ar_hidden(v_view)) discard;
    vec2 p = v_uv * vec2(8.0, 4.0);
    vec2 q = abs(fract(p) - 0.5) * vec2(2.0, 1.0) - vec2(0.97, 0.47) + 0.18;      // in halves of the card's height
    float a = 1.0;
    if (u_hide.z > 0.5) { float d = length(max(q, 0.0)) - 0.18; a = smoothstep(0.012, -0.002, d); if (a < 0.01) discard; }
    gl_FragColor = vec4(texture2D(gm_BaseTexture, v_uv).rgb * v_colour.rgb, a);
}
