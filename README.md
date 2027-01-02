# GameLAN
GameLAN is a native-first Android game engine project. Development starts with **Blockworks**, a 3D building sandbox that is also the engine's first playable test.
- Tap a grid tile to place a block.
- Tap it again to stack a block.
- Press and hold to remove the top block.
- C++20 and OpenGL ES 3 render the world; Kotlin handles Android lifecycle and touch.
- Rust is reserved for portable deterministic simulation systems.
The former Pixel Mix Arcade collection has been retired from the active codebase. Its historical commits remain available.
See [native_engine/README.md](native_engine/README.md) for architecture and build details.


## Android delta updates

The Android app includes a delta-first updater. Tap the Blockworks banner to check for an update. When a matching base build is available, GameLAN downloads a binary patch, verifies the installed APK hash, reconstructs the new APK, checks its SHA-256 and signing identity, and hands it to Android's package installer. If any delta check fails, it downloads the complete APK instead.

Tagged releases use one permanent signing key. Configure this single GitHub Actions repository secret:

- `GAMELAN_ANDROID_SIGNING_JSON`: paste the complete contents of the private signing JSON file generated for this repository.

The JSON contains the Base64 keystore and its signing credentials. Keep both the JSON file and the original keystore backup private and safe. Never commit either file to GitHub or share them publicly.

The first signed release requires a one-time uninstall/reinstall if you installed an earlier CI debug build. Later releases keep the same signing identity and update in place.

<!-- Release pipeline trigger: v0.3.1 -->
