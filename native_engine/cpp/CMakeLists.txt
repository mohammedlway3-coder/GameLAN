cmake_minimum_required(VERSION 3.22)
project(gamelan_runtime LANGUAGES CXX)

add_library(gamelan_runtime STATIC
    src/engine_runtime.cpp
    src/material.cpp
    src/voxel_world.cpp
    src/voxel_raycast.cpp
)

target_include_directories(gamelan_runtime PUBLIC include)
target_compile_features(gamelan_runtime PUBLIC cxx_std_20)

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
    )
    target_include_directories(gamelan_android_jni PRIVATE include)
    target_compile_features(gamelan_android_jni PRIVATE cxx_std_20)
    target_link_libraries(gamelan_android_jni PRIVATE GLESv3 log)
endif()
