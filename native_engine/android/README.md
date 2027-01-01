# GameLAN Android native preview

This is the first Android host for the native engine. It opens a full-screen Android activity backed by an OpenGL ES 3 GLSurfaceView and calls the C++ renderer through JNI.

The GitHub Actions workflow builds a debug ARM64 APK. A local build needs JDK 17, Android SDK platform 35, NDK 27.2.12479018, CMake 3.22.1 and Gradle 8.9.

From this directory run: gradle assembleDebug

The APK is produced at app/build/outputs/apk/debug/app-debug.apk.

This preview proves the Android/Kotlin to JNI to C++ to OpenGL ES 3 path. It is not yet the migrated Pixel Mix Arcade collection. Rust simulation integration, asset loading, scene graph, materials, meshes, input routing and actual game migration remain subsequent milestones.
