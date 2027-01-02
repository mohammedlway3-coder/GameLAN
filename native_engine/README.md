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
- Jolt drives the player body and static voxel collision bodies, with separate static/moving collision layers, fixed-step updates, and a bounded worker pool.
- The current OpenGL ES renderer uses a Filament-inspired GGX / Cook-Torrance PBR model (Fresnel, Smith geometry, roughness, metallic response, AO, animated sun direction/color, time-varying ambient and fog, and tone mapping). It is not yet the Filament runtime.
- Voxel meshes are cached until the world revision changes, and faces hidden between adjacent blocks are removed.
- Voxel targeting uses grid DDA traversal rather than repeated tiny ray steps.

- Kotlin: Android lifecycle, menu, touch controls, and updater entry point.
- C++20 / OpenGL ES 3: world generation, camera, block placement, and rendering.
- C++20 / Jolt Physics: rigid-body simulation and collision primitives, introduced behind a small engine-owned API.
- Rust: deterministic portable simulation primitives. Next milestones: chunk-streamed voxel collision and mesh generation, then migrate the rendering backend from the current Filament-inspired OpenGL path to the actual Filament Android runtime.

## Current limitations
This is an early playable foundation, not a finished survival/building game. Terrain is procedural and currently has no chunk streaming, collision/physics, persistence, inventory, or multiplayer. Those are planned as engine systems rather than bolted-on UI features.

## Build
The Android workflow builds an ARM64 debug APK. The signed release workflow publishes production APKs and updater metadata.
