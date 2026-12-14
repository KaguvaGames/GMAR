// Hides a pixel when the real thing at the same place of the view is nearer to the camera.
// To do the same in a shader of your own, copy ar_hidden, its uniforms and v_view.
varying vec2 v_texcoord;
varying vec4 v_colour;
varying vec3 v_view;

uniform sampler2D u_depth;   // ar_depth_get_surface: millimetres = r * 256 + g (bytes), b = known
uniform vec4 u_proj;         // projection elements 0, 5, 8, 9
uniform float u_tolerance;   // metres

bool ar_hidden(vec3 view)
{
    vec2 ndc = vec2(view.x * u_proj.x + view.z * u_proj.z, view.y * u_proj.y + view.z * u_proj.w) / -view.z;
    vec4 d = texture2D(u_depth, vec2(ndc.x * 0.5 + 0.5, 0.5 - ndc.y * 0.5));
    float metres = (floor(d.r * 255.0 + 0.5) * 256.0 + floor(d.g * 255.0 + 0.5)) * 0.001;
    return d.b > 0.5 && metres + u_tolerance < -view.z;
}

void main()
{
    if (ar_hidden(v_view)) discard;
    gl_FragColor = v_colour * texture2D(gm_BaseTexture, v_texcoord);
}
