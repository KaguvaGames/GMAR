attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec2 in_TextureCoord;

varying vec3 v_normal;
varying vec2 v_texcoord;

void main()
{
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position, 1.0);
    v_normal = (gm_Matrices[MATRIX_WORLD_VIEW] * vec4(in_Normal, 0.0)).xyz;
    v_texcoord = in_TextureCoord;
}
