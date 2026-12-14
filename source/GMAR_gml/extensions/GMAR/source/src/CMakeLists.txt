set(SRC_DIR ${CMAKE_CURRENT_LIST_DIR})

# =============================================================================
# GameMaker iOS integration (optional)
# =============================================================================
set(EXT_GM_XCODEPROJ_OVERRIDE "/ABS/PATH/TO/GAME.xcodeproj" CACHE STRING "" FORCE)
set(EXT_GM_APP_TARGET_OVERRIDE "" CACHE STRING "" FORCE)

# =============================================================================
# Public headers for Apple XCFramework packaging
# =============================================================================
set(EXT_PUBLIC_HEADERS_IOS
    "${CMAKE_SOURCE_DIR}/src/ios/${PROJECT_NAME}_ios.h;${CMAKE_SOURCE_DIR}/code_gen/ios/${PROJECT_NAME}Internal_ios.h"
    CACHE STRING "Semicolon-separated list of public headers to embed in the iOS xcframework")

# =============================================================================
# Sources
#   src/native    the core: handles, events, hit tests, the frame hand-off. The same on every platform.
#   src/ios       ARKit             \ both draw the camera image with src/gl (GameMaker renders with OpenGL ES on
#   src/android   ARCore (C API)    / both phones)
#   src/sim       desktop: a synthetic room
# =============================================================================
file(GLOB TARGET_SRCS CONFIGURE_DEPENDS "${SRC_DIR}/native/*.cpp")

if(ANDROID)
  file(GLOB _PLATFORM CONFIGURE_DEPENDS "${SRC_DIR}/android/*.cpp" "${SRC_DIR}/gl/*.cpp")
elseif(APPLE AND (CMAKE_OSX_SYSROOT MATCHES "iphone"))
  file(GLOB _PLATFORM CONFIGURE_DEPENDS "${SRC_DIR}/ios/*.mm" "${SRC_DIR}/gl/*.cpp")
  target_compile_definitions(${PROJECT_NAME} PRIVATE GLES_SILENCE_DEPRECATION) # it is what GameMaker renders with
else()
  file(GLOB _PLATFORM CONFIGURE_DEPENDS "${SRC_DIR}/sim/*.cpp")
endif()
list(APPEND TARGET_SRCS ${_PLATFORM})

target_sources(${PROJECT_NAME} PRIVATE ${TARGET_SRCS})
target_include_directories(${PROJECT_NAME} PRIVATE "${SRC_DIR}" "${SRC_DIR}/native" "${SRC_DIR}/include")

if(ANDROID)
  # Google's ARCore C library: not in this repository (its licence is the ARCore Additional Terms of Service), fetched
  # by tools/android/fetch_arcore.py. Only linked here: the game's APK gets libarcore_sdk_c.so from the gradle
  # dependency com.google.ar:core (GMAR.yy), so both must be the same version.
  set(ARCORE_DIR "${CMAKE_SOURCE_DIR}/third_party/arcore")
  set(_ARCORE_LIB "${ARCORE_DIR}/jni/${ANDROID_ABI}/libarcore_sdk_c.so")
  if(NOT EXISTS "${_ARCORE_LIB}" OR NOT EXISTS "${ARCORE_DIR}/include/arcore_c_api.h")
    message(FATAL_ERROR "ARCore is missing: run  python tools/android/fetch_arcore.py")
  endif()
  add_library(arcore_sdk_c SHARED IMPORTED)
  set_target_properties(arcore_sdk_c PROPERTIES IMPORTED_LOCATION "${_ARCORE_LIB}" IMPORTED_NO_SONAME OFF)
  target_include_directories(${PROJECT_NAME} PRIVATE "${ARCORE_DIR}/include")
  target_link_libraries(${PROJECT_NAME} PRIVATE arcore_sdk_c GLESv2 log)
  # Android 15+ devices with 16 KB pages need 16 KB-aligned segments (NDK r27 does not do it by default)
  target_link_options(${PROJECT_NAME} PRIVATE "-Wl,-z,max-page-size=16384")
endif()
# iOS is a static library: the game's Xcode project links ARKit and the rest (GMAR.yy, iosSystemFrameworkEntries).
