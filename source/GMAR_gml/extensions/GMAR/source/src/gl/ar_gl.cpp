#include "gl/ar_gl.h"
#include <string>

#ifndef GL_TEXTURE_EXTERNAL_OES
#  define GL_TEXTURE_EXTERNAL_OES 0x8D65
#  define GL_TEXTURE_BINDING_EXTERNAL_OES 0x8D67
#endif

namespace ar::gl {
namespace {

#if defined(__APPLE__)
constexpr bool HAS_OES = false;
#else
constexpr bool HAS_OES = true;
#endif

struct Program {
    GLuint id = 0;
    GLint u = -1, v = -1, t0 = -1, t1 = -1, rg = -1;
};
Program programs[2]; // 0: luma + chroma, 1: external
GLuint quad = 0;
std::string last_log;

const char* const VERTEX =
    "attribute vec2 p;\n"
    "uniform vec3 U;\n"
    "uniform vec3 V;\n"
    "varying vec2 t;\n"
    "void main() {\n"
    "    t = vec2(dot(U, vec3(p, 1.0)), dot(V, vec3(p, 1.0)));\n"
    "    gl_Position = vec4(p, 0.0, 1.0);\n"
    "}\n";

// ARKit's image: 8-bit full-range BT.601, luma in r and Cb / Cr in r / a of a luminance-alpha texture (RG = 0) or in r / g (RG = 1)
const char* const FRAGMENT_YUV =
    "precision mediump float;\n"
    "varying highp vec2 t;\n"
    "uniform sampler2D T0;\n"
    "uniform sampler2D T1;\n"
    "uniform float RG;\n"
    "void main() {\n"
    "    float y = texture2D(T0, t).r;\n"
    "    vec4 k = texture2D(T1, t);\n"
    "    vec2 c = vec2(k.r, mix(k.a, k.g, RG)) - vec2(0.50196);\n"
    "    gl_FragColor = vec4(y + 1.402 * c.y, y - 0.344136 * c.x - 0.714136 * c.y, y + 1.772 * c.x, 1.0);\n"
    "}\n";

const char* const FRAGMENT_EXTERNAL =
    "#extension GL_OES_EGL_image_external : require\n"
    "precision mediump float;\n"
    "varying highp vec2 t;\n"
    "uniform samplerExternalOES T0;\n"
    "void main() { gl_FragColor = vec4(texture2D(T0, t).rgb, 1.0); }\n";

GLuint compile(GLenum type, const char* source) {
    const GLuint s = glCreateShader(type);
    glShaderSource(s, 1, &source, nullptr);
    glCompileShader(s);
    GLint ok = 0;
    glGetShaderiv(s, GL_COMPILE_STATUS, &ok);
    if (ok) return s;
    char log[512] = {};
    glGetShaderInfoLog(s, sizeof(log) - 1, nullptr, log);
    last_log = std::string("The camera shader did not compile: ") + log;
    glDeleteShader(s);
    return 0;
}

bool ready(Program& p, bool external) {
    if (p.id && glIsProgram(p.id)) return true; // it goes away with the GL context
    p = Program();
    const GLuint vs = compile(GL_VERTEX_SHADER, VERTEX);
    const GLuint fs = compile(GL_FRAGMENT_SHADER, external ? FRAGMENT_EXTERNAL : FRAGMENT_YUV);
    if (vs && fs) {
        p.id = glCreateProgram();
        glAttachShader(p.id, vs);
        glAttachShader(p.id, fs);
        glBindAttribLocation(p.id, 0, "p");
        glLinkProgram(p.id);
        GLint ok = 0;
        glGetProgramiv(p.id, GL_LINK_STATUS, &ok);
        if (!ok) {
            last_log = "The camera shader did not link";
            glDeleteProgram(p.id);
            p.id = 0;
        }
    }
    if (vs) glDeleteShader(vs);
    if (fs) glDeleteShader(fs);
    if (!p.id) return false;
    p.u = glGetUniformLocation(p.id, "U");
    p.v = glGetUniformLocation(p.id, "V");
    p.t0 = glGetUniformLocation(p.id, "T0");
    p.t1 = glGetUniformLocation(p.id, "T1");
    p.rg = glGetUniformLocation(p.id, "RG");
    return true;
}

void drop_errors() { // bounded: without a context glGetError never says "none"
    for (int i = 0; i < 8 && glGetError() != GL_NO_ERROR; i++) {}
}

void clamp_linear(GLenum target) {
    glTexParameteri(target, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(target, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    glTexParameteri(target, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(target, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
}

void set(GLenum what, GLboolean on) {
    if (on) glEnable(what);
    else glDisable(what);
}

} // namespace

StateGuard::StateGuard() {
    glGetIntegerv(GL_CURRENT_PROGRAM, &program_);
    glGetIntegerv(GL_ACTIVE_TEXTURE, &active_);
    glGetIntegerv(GL_ARRAY_BUFFER_BINDING, &buffer_);
    glGetIntegerv(GL_FRAMEBUFFER_BINDING, &fbo_);
    glGetIntegerv(GL_VIEWPORT, viewport_);
    for (int i = 0; i < 2; i++) {
        glActiveTexture(static_cast<GLenum>(GL_TEXTURE0 + i));
        glGetIntegerv(GL_TEXTURE_BINDING_2D, &tex2d_[i]);
        if (HAS_OES) glGetIntegerv(GL_TEXTURE_BINDING_EXTERNAL_OES, &texoes_[i]);
    }
    blend_ = glIsEnabled(GL_BLEND);
    depth_ = glIsEnabled(GL_DEPTH_TEST);
    cull_ = glIsEnabled(GL_CULL_FACE);
    scissor_ = glIsEnabled(GL_SCISSOR_TEST);
    stencil_ = glIsEnabled(GL_STENCIL_TEST);
    glGetBooleanv(GL_DEPTH_WRITEMASK, &depth_mask_);
    glGetBooleanv(GL_COLOR_WRITEMASK, color_mask_);
    glGetVertexAttribiv(0, GL_VERTEX_ATTRIB_ARRAY_ENABLED, &at_enabled_);
    glGetVertexAttribiv(0, GL_VERTEX_ATTRIB_ARRAY_SIZE, &at_size_);
    glGetVertexAttribiv(0, GL_VERTEX_ATTRIB_ARRAY_TYPE, &at_type_);
    glGetVertexAttribiv(0, GL_VERTEX_ATTRIB_ARRAY_NORMALIZED, &at_norm_);
    glGetVertexAttribiv(0, GL_VERTEX_ATTRIB_ARRAY_STRIDE, &at_stride_);
    glGetVertexAttribiv(0, GL_VERTEX_ATTRIB_ARRAY_BUFFER_BINDING, &at_buffer_);
    glGetVertexAttribPointerv(0, GL_VERTEX_ATTRIB_ARRAY_POINTER, &at_pointer_);
    for (GLuint i = 0; i < 7; i++) {
        glGetVertexAttribiv(i + 1, GL_VERTEX_ATTRIB_ARRAY_ENABLED, &others_[i]);
        if (others_[i]) glDisableVertexAttribArray(i + 1);
    }
}

StateGuard::~StateGuard() {
    // attribute 0 first: its pointer is tied to the array buffer bound while it is set
    glBindBuffer(GL_ARRAY_BUFFER, static_cast<GLuint>(at_buffer_));
    glVertexAttribPointer(0, at_size_, static_cast<GLenum>(at_type_), static_cast<GLboolean>(at_norm_), at_stride_, at_pointer_);
    if (at_enabled_) glEnableVertexAttribArray(0);
    else glDisableVertexAttribArray(0);
    for (GLuint i = 0; i < 7; i++)
        if (others_[i]) glEnableVertexAttribArray(i + 1);
    glBindBuffer(GL_ARRAY_BUFFER, static_cast<GLuint>(buffer_));
    for (int i = 0; i < 2; i++) {
        glActiveTexture(static_cast<GLenum>(GL_TEXTURE0 + i));
        glBindTexture(GL_TEXTURE_2D, static_cast<GLuint>(tex2d_[i]));
        if (HAS_OES) glBindTexture(GL_TEXTURE_EXTERNAL_OES, static_cast<GLuint>(texoes_[i]));
    }
    glActiveTexture(static_cast<GLenum>(active_));
    glUseProgram(static_cast<GLuint>(program_));
    glBindFramebuffer(GL_FRAMEBUFFER, static_cast<GLuint>(fbo_));
    glViewport(viewport_[0], viewport_[1], viewport_[2], viewport_[3]);
    set(GL_BLEND, blend_);
    set(GL_DEPTH_TEST, depth_);
    set(GL_CULL_FACE, cull_);
    set(GL_SCISSOR_TEST, scissor_);
    set(GL_STENCIL_TEST, stencil_);
    glDepthMask(depth_mask_);
    glColorMask(color_mask_[0], color_mask_[1], color_mask_[2], color_mask_[3]);
    drop_errors(); // none of ours may reach GameMaker's own checks
}

bool draw(const Source& source, const UvMat& m, int width, int height, bool top_first, const char** error) {
    StateGuard guard;
    drop_errors();
    Program& p = programs[source.external ? 1 : 0];
    if (!ready(p, source.external)) {
        if (error) *error = last_log.c_str();
        return false;
    }
    if (!quad || !glIsBuffer(quad)) {
        static const GLfloat corners[8] = { -1, -1, 1, -1, -1, 1, 1, 1 };
        glGenBuffers(1, &quad);
        glBindBuffer(GL_ARRAY_BUFFER, quad);
        glBufferData(GL_ARRAY_BUFFER, sizeof(corners), corners, GL_STATIC_DRAW);
    }
    const GLenum target = source.external ? GL_TEXTURE_EXTERNAL_OES : GL_TEXTURE_2D;
    const int count = source.external ? 1 : 2;
    for (int i = 0; i < count; i++) {
        glActiveTexture(static_cast<GLenum>(GL_TEXTURE0 + i));
        glBindTexture(target, source.tex[i]);
        clamp_linear(target);
    }
    glViewport(0, 0, width, height);
    glDisable(GL_BLEND);
    glDisable(GL_DEPTH_TEST);
    glDisable(GL_CULL_FACE);
    glDisable(GL_SCISSOR_TEST);
    glDisable(GL_STENCIL_TEST);
    glDepthMask(GL_FALSE);
    glColorMask(GL_TRUE, GL_TRUE, GL_TRUE, GL_TRUE);
    glUseProgram(p.id);
    // clip space -> view 0-1 from the top-left -> image 0-1, in one step. Clip y = -1 is the first row in memory.
    const float s = top_first ? 0.5f : -0.5f;
    glUniform3f(p.u, m.a * 0.5f, m.c * s, (m.a + m.c) * 0.5f + m.e);
    glUniform3f(p.v, m.b * 0.5f, m.d * s, (m.b + m.d) * 0.5f + m.f);
    glUniform1i(p.t0, 0);
    if (p.t1 >= 0) glUniform1i(p.t1, 1);
    if (p.rg >= 0) glUniform1f(p.rg, source.red_green ? 1.0f : 0.0f);
    glBindBuffer(GL_ARRAY_BUFFER, quad);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 0, nullptr);
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
    const GLenum e = glGetError();
    if (e != GL_NO_ERROR && error) {
        last_log = "OpenGL ES error " + std::to_string(e) + " while drawing the camera image";
        *error = last_log.c_str();
    }
    return e == GL_NO_ERROR;
}

int probe() {
    drop_errors();
    GLubyte px[4] = {};
    glReadPixels(0, 0, 1, 1, GL_RGBA, GL_UNSIGNED_BYTE, px);
    if (glGetError() != GL_NO_ERROR) return -1;
    return px[0] > 127 ? 1 : 0;
}

GLuint make_external_texture() {
    StateGuard guard;
    GLuint t = 0;
    glGenTextures(1, &t);
    glActiveTexture(GL_TEXTURE0);
    glBindTexture(GL_TEXTURE_EXTERNAL_OES, t);
    clamp_linear(GL_TEXTURE_EXTERNAL_OES);
    return t;
}

void release() {
    for (Program& p : programs) {
        if (p.id && glIsProgram(p.id)) glDeleteProgram(p.id);
        p = Program();
    }
    if (quad && glIsBuffer(quad)) glDeleteBuffers(1, &quad);
    quad = 0;
}

} // namespace ar::gl
