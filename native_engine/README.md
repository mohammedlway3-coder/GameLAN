# GameLAN Native Engine
GameLAN now starts with one native-first game: **Blockworks**, a compact 3D building sandbox used to exercise the engine.
## Prototype controls
- Tap a grid tile to place a block.
- Tap the same tile again to stack another block.
- Press and hold a tile to remove its top block.
- Fixed perspective camera and an 8×8 build area for the first slice.
## Architecture
- Kotlin: Android lifecycle and touch input.
- C++20 / OpenGL ES 3: rendering and initial world state.
- Rust: portable deterministic simulation primitives, to be integrated into gameplay systems in a later milestone.
## Roadmap
1. Stable native startup and rendering.
2. Block placement/removal and world interaction.
3. Camera controls, block palette, and save/load.
4. Reusable engine systems and richer building mechanics.
5. Multiplayer after local building and persistence are reliable.
The former Pixel Mix Arcade Godot collection has been removed from the active tree. Its historical commits remain in Git history.
