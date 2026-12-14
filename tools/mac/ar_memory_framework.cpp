// GMARMemory.framework (tools/mac/build_memory_framework.sh), iOS only.
// GameMaker's iOS runner replaces operator new and delete, and the system applies that to every library, Apple's own
// included. The runner's delete reads a header in front of the block. ARKit deletes blocks that came straight from malloc,
// which have no such header: the game crashed as soon as a world session started (iPhone 13, 2026-12-13).
// GMAR.yy keeps the runner's versions inside the game (maclinkerflags, -unexported_symbol), so the system takes these instead:
// new is still the runner's, delete gives malloc's blocks back to malloc and everything else to the runner.
#include <atomic>
#include <cstddef>
#include <cstdlib>
#include <dlfcn.h>
#include <malloc/malloc.h>
#include <new>

#define GMAR_PUBLIC __attribute__((visibility("default")))

namespace
{
    // The game exports the runner's functions under these names (src/ios/GMAR_ios.mm)
    template <class F> F find(std::atomic<F>& kept, const char* name) noexcept
    {
        F f = kept.load(std::memory_order_acquire);
        if (!f) { f = reinterpret_cast<F>(dlsym(RTLD_MAIN_ONLY, name)); kept.store(f, std::memory_order_release); }
        return f;
    }
    void* take(std::size_t n) noexcept
    {
        static constinit std::atomic<void* (*)(std::size_t)> runner{nullptr};
        if (n == 0) n = 1; // C++ wants a real block for 0 bytes too; the runner gives null. ARKit's face light asks for 0
        auto f = find(runner, "gmar_runner_new");
        void* p = f ? f(n) : nullptr;
        return p ? p : std::malloc(n);
    }
    void give(void* p) noexcept
    {
        static constinit std::atomic<void (*)(void*)> runner{nullptr};
        if (!p) return;
        if (malloc_size(p) != 0) { std::free(p); return; } // the start of a block of malloc's: the runner's are inside one
        auto f = find(runner, "gmar_runner_delete");
        if (f) f(p); else std::free(p);
    }
    void* take_or_throw(std::size_t n)
    {
        void* p = take(n);
        if (!p) throw std::bad_alloc();
        return p;
    }
}

GMAR_PUBLIC void* operator new(std::size_t n) { return take_or_throw(n); }
GMAR_PUBLIC void* operator new[](std::size_t n) { return take_or_throw(n); }
GMAR_PUBLIC void* operator new(std::size_t n, const std::nothrow_t&) noexcept { return take(n); }
GMAR_PUBLIC void* operator new[](std::size_t n, const std::nothrow_t&) noexcept { return take(n); }
GMAR_PUBLIC void operator delete(void* p) noexcept { give(p); }
GMAR_PUBLIC void operator delete[](void* p) noexcept { give(p); }
GMAR_PUBLIC void operator delete(void* p, std::size_t) noexcept { give(p); }
GMAR_PUBLIC void operator delete[](void* p, std::size_t) noexcept { give(p); }
GMAR_PUBLIC void operator delete(void* p, const std::nothrow_t&) noexcept { give(p); }
GMAR_PUBLIC void operator delete[](void* p, const std::nothrow_t&) noexcept { give(p); }
