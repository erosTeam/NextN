cmake_minimum_required(VERSION 3.5.0)
project(NextNReaderGaze CXX)
if(DEFINED PACKAGE_FIND_FILE)
    include(${PACKAGE_FIND_FILE})
endif()

# Native AR Engine face tracker for the gaze page turn feature: eyeball
# blendshape coefficients through the HMS AREngine C API human-perception
# session. The faceDetector camera pipeline stays the fallback path.
# The AREngine NDK library ships in the HMS sysroot, not the OpenHarmony
# one OHOS_SDK_NATIVE points at, so its root is derived and linked by path.
add_library(nextn_gaze_ar SHARED gaze_ar_tracker.cpp)
target_compile_features(nextn_gaze_ar PRIVATE cxx_std_17)
string(REPLACE "openharmony" "hms" NEXTN_HMS_NATIVE "${OHOS_SDK_NATIVE}")
if(OHOS_ARCH STREQUAL "arm64-v8a")
    set(NEXTN_HMS_LIBDIR "aarch64-linux-ohos")
else()
    set(NEXTN_HMS_LIBDIR "${OHOS_ARCH}-linux-ohos")
endif()
set(NEXTN_ARENGINE_LIB "${NEXTN_HMS_NATIVE}/sysroot/usr/lib/${NEXTN_HMS_LIBDIR}/libarengine_ndk.z.so")
if(NOT EXISTS "${NEXTN_ARENGINE_LIB}")
    message(FATAL_ERROR "HMS AREngine NDK library not found at ${NEXTN_ARENGINE_LIB}")
endif()
target_include_directories(nextn_gaze_ar PRIVATE "${NEXTN_HMS_NATIVE}/sysroot/usr/include")
target_link_libraries(nextn_gaze_ar PRIVATE libace_napi.z.so "${NEXTN_ARENGINE_LIB}")
