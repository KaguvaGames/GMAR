precision highp float;
varying vec3 v_local;
varying vec3 v_view;
varying vec4 v_colour;      // alpha: 1 at its edge
uniform sampler2D u_depth;
uniform vec4 u_proj;
uniform vec4 u_hide;
uniform vec4 u_wave;        // how far the wave has come (metres), its middle on the surface (x, z); how clearly one sees the surface
bool ar_hidden(vec3 view) {
    vec2 ndc = vec2(view.x * u_proj.x + view.z * u_proj.z, view.y * u_proj.y + view.z * u_proj.w) / -view.z;
    vec4 d = texture2D(u_depth, vec2(ndc.x * 0.5 + 0.5, 0.5 - ndc.y * 0.5));
    float metres = (floor(d.r * 255.0 + 0.5) * 256.0 + floor(d.g * 255.0 + 0.5)) * 0.001;
    return d.b > 0.5 && metres + u_hide.y < -view.z;
}
void main() {
    if (u_hide.x > 0.5 && ar_hidden(v_view)) discard;
    vec2 p = v_local.xz;
    float r = length(p - u_wave.yz);
    float on = smoothstep(u_wave.x, u_wave.x - 0.25, r);
    float front = smoothstep(0.30, 0.0, abs(r - u_wave.x + 0.12)) * step(r, u_wave.x + 0.2);
    vec2 g = fract(p * 12.5) - 0.5;
    float fine = 0.012 * -v_view.z;
    float dot_ = smoothstep(0.10 + 0.10 * front + fine, 0.05 + 0.10 * front, length(g));
    vec2 w = abs(fract(p * 2.5) - 0.5);
    float line = smoothstep(0.012 + fine * 0.5, 0.004, 0.5 - max(w.x, w.y));
    float edge = smoothstep(0.90, 1.0, v_colour.a);
    vec3 c = v_colour.rgb;
    float a = on * (0.10 + 0.75 * dot_ + 0.28 * line + 0.8 * edge) * u_wave.w + front * (0.20 + 0.9 * dot_ + 0.4 * line);
    gl_FragColor = vec4(c * a + vec3(1.0) * front * dot_ * 0.6, 0.0);
}
