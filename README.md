# GameLAN
GameLAN is a native-first Android game engine project. Development starts with **Blockworks**, a 3D building sandbox that is also the engine's first playable test.
- Tap a grid tile to place a block.
- Tap it again to stack a block.
- Press and hold to remove the top block.
- C++20 and OpenGL ES 3 render the world; Kotlin handles Android lifecycle and touch.
- Rust is reserved for portable deterministic simulation systems.
The former Pixel Mix Arcade collection has been retired from the active codebase. Its historical commits remain available.
See [native_engine/README.md](native_engine/README.md) for architecture and build details.
