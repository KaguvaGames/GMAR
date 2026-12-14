// A translucent mask: stripes along the mesh's texture coordinates, lit from the camera
varying vec3 v_normal;
varying vec2 v_texcoord;

void main()
{
    float light = 0.35 + 0.65 * max(0.0, normalize(v_normal).z);
    float stripe = step(0.5, fract(v_texcoord.y * 14.0));
    gl_FragColor = vec4(mix(vec3(0.1, 0.55, 0.95), vec3(0.95, 0.75, 0.2), stripe) * light, 0.7);
}
