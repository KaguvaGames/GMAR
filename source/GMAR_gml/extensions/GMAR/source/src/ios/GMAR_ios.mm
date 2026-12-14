#import "GMAR_ios.h"
#include <new>

@implementation GMAR
@end

// The runner's own memory functions for GMARMemory.framework (tools/mac/ar_memory_framework.cpp)
extern "C" __attribute__((used, visibility("default"))) void* gmar_runner_new(std::size_t n) { return ::operator new(n, std::nothrow); }
extern "C" __attribute__((used, visibility("default"))) void gmar_runner_delete(void* p) { ::operator delete(p); }
