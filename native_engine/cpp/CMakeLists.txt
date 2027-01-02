cmake_minimum_required(VERSION 3.22)
project(gamelan_runtime LANGUAGES CXX)

# Jolt is pinned to a stable release so native builds are reproducible.
include(FetchContent)
set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
set(ENABLE_INSTALL OFF CACHE BOOL "" FORCE)
set(ENABLE_ALL_WARNINGS OFF CACHE BOOL "" FORCE)
set(GENERATE_DEBUG_SYMBOLS OFF CACHE BOOL "" FORCE)
set(INTERPROCEDURAL_OPTIMIZATION OFF CACHE BOOL "" FORCE)
set(DEBUG_RENDERER_IN_DEBUG_AND_RELEASE OFF CACHE BOOL "" FORCE)
set(PROFILER_IN_DEBUG_AND_RELEASE OFF CACHE BOOL "" FORCE)
set(TARGET_UNIT_TESTS OFF CACHE BOOL "" FORCE)
set(TARGET_HELLO_WORLD OFF CACHE BOOL "" FORCE)
set(TARGET_PERFORMANCE_TEST OFF CACHE BOOL "" FORCE)
set(TARGET_SAMPLES OFF CACHE BOOL "" FORCE)
set(TARGET_VIEWER OFF CACHE BOOL "" FORCE)
FetchContent_Declare(JoltPhysics
    GIT_REPOSITORY https://github.com/jrouwe/JoltPhysics.git
    GIT_TAG v5.4.0
    GIT_SHALLOW TRUE
    SOURCE_SUBDIR Build
)
FetchContent_MakeAvailable(JoltPhysics)

add_library(gamelan_runtime STATIC
    src/engine_runtime.cpp
    src/material.cpp
    src/voxel_world.cpp
    src/voxel_raycast.cpp
    src/physics_world.cpp
)

target_include_directories(gamelan_runtime PUBLIC include)
target_compile_features(gamelan_runtime PUBLIC cxx_std_20)
target_link_libraries(gamelan_runtime PUBLIC Jolt)

if(MSVC)
    target_compile_options(gamelan_runtime PRIVATE /W4 /WX)
else()
    target_compile_options(gamelan_runtime PRIVATE -Wall -Wextra -Wpedantic -Werror)
endif()

include(CTest)
if(BUILD_TESTING)
    add_executable(gamelan_runtime_tests tests/engine_runtime_tests.cpp)
    target_link_libraries(gamelan_runtime_tests PRIVATE gamelan_runtime)
    add_test(NAME gamelan_runtime_tests COMMAND gamelan_runtime_tests)
endif()

if(ANDROID)
    add_library(gamelan_android_jni SHARED
        src/android_jni.cpp
        src/android_renderer.cpp
        src/engine_runtime.cpp
        src/material.cpp
        src/voxel_world.cpp
        src/voxel_raycast.cpp
        src/physics_world.cpp
    )
    target_include_directories(gamelan_android_jni PRIVATE include)
    target_compile_features(gamelan_android_jni PRIVATE cxx_std_20)
    target_link_libraries(gamelan_android_jni PRIVATE GLESv3 log Jolt)
endif()
