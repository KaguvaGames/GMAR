// The background behind a face, out of focus
precision highp float;
varying vec2 v_uv;
uniform vec4 u_size;    // how wide the blur is across and down (0..1)
void main() {
    vec3 c = vec3(0.0);
    float all = 0.0;
    for (int i = 0; i < 64; i++) {
        float a = float(i) * 2.39996;
        float r = sqrt((float(i) + 0.5) / 64.0);
        vec3 t = texture2D(gm_BaseTexture, clamp(v_uv + vec2(cos(a), sin(a)) * r * u_size.xy, 0.002, 0.998)).rgb;
        t *= t;
        float w = 0.3 + 3.0 * dot(t, vec3(0.33));
        c += t * w;
        all += w;
    }
    gl_FragColor = vec4(sqrt(c / all), 1.0);
}
