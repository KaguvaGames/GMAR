// ARKit's camera image (a bi-planar YCbCr CVPixelBuffer) as two OpenGL ES textures for ar_gl.
// tests/ios_gl runs this file in the simulator.
#pragma once
#import <CoreVideo/CoreVideo.h>
#import <OpenGLES/EAGL.h>
#include <string>
#include "gl/ar_gl.h"

namespace ar {

class IosImage {
public:
    IosImage() = default;
    ~IosImage() { release(); }
    IosImage(const IosImage&) = delete;
    IosImage& operator=(const IosImage&) = delete;

    // The textures of an image, for the current context. Restores GameMaker's OpenGL state.
    bool make(CVPixelBufferRef image, gl::Source& out, std::string* error);
    void drop();    // gives the image back
    void release(); // and the cache
    int way() const { return way_; } // 1 luminance textures, 2 red / red-green textures (both without a copy), 3 copied

private:
    bool from_cache(CVPixelBufferRef image, bool luminance);
    bool upload(CVPixelBufferRef image);

    CVOpenGLESTextureCacheRef cache_ = nullptr;
    EAGLContext* __unsafe_unretained context_ = nil; // only compared
    CVOpenGLESTextureRef textures_[2] = {};
    GLuint copies_[2] = {};
    int way_ = 0;
};

} // namespace ar
