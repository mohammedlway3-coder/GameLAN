# GameLAN Native Engine

This is the native successor track for Pixel Mix Arcade. The existing Godot project remains intact while games are migrated in small, testable slices.

## Runtime split

- **Kotlin / Android:** application lifecycle, activities, permissions, touch input, audio focus, storage and app packaging.
- **C++:** renderer, graphics resources, platform rendering bridge and performance-critical engine systems. The initial graphics target is OpenGL ES 3 on Android, with Vulkan treated as a later optional backend after device coverage is measured.
- **Rust:** deterministic simulation, gameplay services, save-data validation and networking. Rust owns portable engine logic, not Android UI.
- **C#:** optional high-level gameplay/content scripting only if a real use case justifies shipping a managed runtime. It is not a mandatory dependency of the base APK.

## Migration rules

1. Keep the current Godot build playable while native systems mature.
2. Port one vertical slice at a time: boot, input, scene, rendering, save/load, then a game.
3. Keep stable data formats so existing JSON catalogues and safe JSON mods can be reused.
4. Never load or execute arbitrary code from mods. Mods remain declarative data.
5. Measure on physical Android devices before claiming performance wins.
6. Prefer ARM64 initially; add other ABIs after the first device test passes.

## Current milestone

The first milestone is a portable Rust simulation core and a C++ engine-runtime foundation with host-side automated tests. This is **not yet an Android APK** and does not claim that rendering or Android integration is complete. The Android Kotlin shell and native rendering bridge are the next integration milestone.
