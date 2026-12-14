#import "ar_ios_image.h"
#include <cstring>
#include <vector>

namespace ar {

bool IosImage::make(CVPixelBufferRef image, gl::Source& out, std::string* error) {
    EAGLContext* context = EAGLContext.currentContext;
    if (!context) {
        *error = "No OpenGL ES context on this thread";
        return false;
    }
    if (!image || CVPixelBufferGetPlaneCount(image) != 2) {
        *error = "The camera image is not in the expected format";
        return false;
    }
    if (context_ != context) { // textures belong to the context they were made in
        release();
        context_ = context;
    }
    drop();
    const gl::StateGuard guard; // making textures binds them
    if (!cache_ && way_ != 3 &&
        CVOpenGLESTextureCacheCreate(kCFAllocatorDefault, nullptr, context, nullptr, &cache_) != kCVReturnSuccess)
        cache_ = nullptr;
    if (cache_) CVOpenGLESTextureCacheFlush(cache_, 0);
    // the first way that works is kept: which one it is depends on the device and the kind of context
    if ((way_ == 0 || way_ == 1) && from_cache(image, true)) way_ = 1;
    else if ((way_ == 0 || way_ == 2) && from_cache(image, false)) way_ = 2;
    else if (upload(image)) way_ = 3;
    else {
        way_ = 0;
        *error = "The camera image could not become a texture";
        return false;
    }
    out = gl::Source();
    out.red_green = way_ == 2;
    for (int i = 0; i < 2; i++) out.tex[i] = way_ == 3 ? copies_[i] : CVOpenGLESTextureGetName(textures_[i]);
    return true;
}

bool IosImage::from_cache(CVPixelBufferRef image, bool luminance) {
    if (!cache_) return false;
    const GLenum format[2] = { static_cast<GLenum>(luminance ? GL_LUMINANCE : GL_RED_EXT),
                               static_cast<GLenum>(luminance ? GL_LUMINANCE_ALPHA : GL_RG_EXT) };
    for (size_t p = 0; p < 2; p++) {
        const CVReturn r = CVOpenGLESTextureCacheCreateTextureFromImage(
            kCFAllocatorDefault, cache_, image, nullptr, GL_TEXTURE_2D, static_cast<GLint>(format[p]),
            static_cast<GLsizei>(CVPixelBufferGetWidthOfPlane(image, p)),
            static_cast<GLsizei>(CVPixelBufferGetHeightOfPlane(image, p)), format[p], GL_UNSIGNED_BYTE, p, &textures_[p]);
        if (r != kCVReturnSuccess || !textures_[p]) {
            drop();
            return false;
        }
    }
    return true;
}

bool IosImage::upload(CVPixelBufferRef image) {
    if (CVPixelBufferLockBaseAddress(image, kCVPixelBufferLock_ReadOnly) != kCVReturnSuccess) return false;
    GLint alignment = 4;
    glGetIntegerv(GL_UNPACK_ALIGNMENT, &alignment);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 1);
    if (!copies_[0] || !glIsTexture(copies_[0])) glGenTextures(2, copies_);
    std::vector<uint8_t> packed;
    for (size_t p = 0; p < 2; p++) {
        const size_t w = CVPixelBufferGetWidthOfPlane(image, p), h = CVPixelBufferGetHeightOfPlane(image, p);
        const size_t stride = CVPixelBufferGetBytesPerRowOfPlane(image, p), row = w * (p + 1);
        const uint8_t* data = static_cast<const uint8_t*>(CVPixelBufferGetBaseAddressOfPlane(image, p));
        if (stride != row) { // OpenGL ES 2 can't skip the end of a row
            packed.resize(row * h);
            for (size_t y = 0; y < h; y++) std::memcpy(&packed[y * row], data + y * stride, row);
            data = packed.data();
        }
        const GLenum format = p ? GL_LUMINANCE_ALPHA : GL_LUMINANCE;
        glBindTexture(GL_TEXTURE_2D, copies_[p]);
        glTexImage2D(GL_TEXTURE_2D, 0, static_cast<GLint>(format), static_cast<GLsizei>(w), static_cast<GLsizei>(h), 0, format, GL_UNSIGNED_BYTE, data);
    }
    glPixelStorei(GL_UNPACK_ALIGNMENT, alignment);
    CVPixelBufferUnlockBaseAddress(image, kCVPixelBufferLock_ReadOnly);
    return copies_[0] != 0;
}

void IosImage::drop() {
    for (CVOpenGLESTextureRef& t : textures_) {
        if (t) CFRelease(t);
        t = nullptr;
    }
}

void IosImage::release() {
    drop();
    if (cache_) CFRelease(cache_);
    cache_ = nullptr;
    if (copies_[0] && EAGLContext.currentContext == context_) glDeleteTextures(2, copies_);
    copies_[0] = copies_[1] = 0;
    context_ = nil;
    way_ = 0;
}

} // namespace ar
