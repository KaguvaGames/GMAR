// Light in the air; hidden where something real is nearer, like the models of shd_ar_thing
precision highp float;
varying vec4 v_colour;
varying vec4 v_uv;
varying float v_long;       // its length in half widths
varying vec3 v_view;
uniform sampler2D u_depth;
uniform vec4 u_proj;
uniform vec4 u_hide;
bool ar_hidden(vec3 view) {
    vec2 ndc = vec2(view.x * u_proj.x + view.z * u_proj.z, view.y * u_proj.y + view.z * u_proj.w) / -view.z;
    vec4 d = texture2D(u_depth, vec2(ndc.x * 0.5 + 0.5, 0.5 - ndc.y * 0.5));
    float metres = (floor(d.r * 255.0 + 0.5) * 256.0 + floor(d.g * 255.0 + 0.5)) * 0.001;
    return d.b > 0.5 && metres + u_hide.y < -view.z;
}
void main() {
    if (u_hide.x > 0.5 && ar_hidden(v_view)) discard;
    vec3 c = v_colour.rgb;
    float a = v_colour.a;
    if (v_uv.w > 1.5 && v_uv.w < 2.5) { gl_FragColor = vec4(c * a, 0.0); return; }
    float y = v_uv.y * (v_long + 2.0) - 1.0;                         // in half widths from the first end
    float r = length(vec2(v_uv.x, y - clamp(y, 0.0, v_long)));
    if (v_uv.w < 0.5) { float k = max(1.0 - r, 0.0); gl_FragColor = vec4((c * k * k + vec3(smoothstep(0.35, 0.0, r)) * 0.8 * c + vec3(0.5) * smoothstep(0.2, 0.0, r)) * a, 0.0); }
    else if (v_uv.w < 1.5) {
        float core = smoothstep(0.17, 0.10, r);
        float k = max(1.0 - r, 0.0);
        gl_FragColor = vec4((c * (k * k * k * 1.1 + 0.9 * smoothstep(0.30, 0.10, r)) + vec3(core)) * a, 0.0);
    }
    else { float k = smoothstep(1.0, 0.0, r); gl_FragColor = vec4(c * k * a, 0.0); }
}
