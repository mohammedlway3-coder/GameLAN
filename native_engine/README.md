# GameLAN Native Engine

GameLAN currently starts with **Blockworks**, a native 3D open-world building sandbox.

## First playable slice
- Meme-style home screen with Play and a three-dot quick-settings menu.
- Update check remains available from quick settings.
- Broad procedural rolling terrain and scattered low-poly trees.
- Character-centred third-person camera, with first-person toggle.
- Lower-left virtual joystick for movement.
- Drag on the right side of the game view to look around.
- Build button places blocks in front of the character.

## Engine

- Jolt Physics 5.4.0 is pinned and built as the native rigid-body backend.
- The physics wrapper uses separate static/moving collision layers, fixed-step updates, and a small bounded worker pool suitable for mobile CPUs.
- The renderer caches voxel meshes until the world revision changes, and removes faces hidden between adjacent blocks.
- Voxel targeting uses grid DDA traversal rather than repeated tiny ray steps.

- Kotlin: Android lifecycle, menu, touch controls, and updater entry point.
- C++20 / OpenGL ES 3: world generation, camera, block placement, and rendering.
- C++20 / Jolt Physics: rigid-body simulation and collision primitives, introduced behind a small engine-owned API.
- Rust: deterministic portable simulation primitives. The next engine milestone will connect the Jolt world to player movement and streamed voxel collision, then replace the current OpenGL renderer with Filament.

## Current limitations
This is an early playable foundation, not a finished survival/building game. Terrain is procedural and currently has no chunk streaming, collision/physics, persistence, inventory, or multiplayer. Those are planned as engine systems rather than bolted-on UI features.

## Build
The Android workflow builds an ARM64 debug APK. The signed release workflow publishes production APKs and updater metadata.
