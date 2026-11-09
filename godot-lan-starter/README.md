# Pixel Mix Arcade — Godot LAN Starter

This folder is a starter project for rebuilding Pixel Mix Arcade as a native Godot 4 project that can later be exported as an Android APK.

## Current prototype contents

- Godot 4 project using the Compatibility renderer for broad Android device support.
- ENet LAN host/join lobby on UDP port 7777.
- Player names and ready states.
- Host-controlled synchronized game launch.
- A small playable Pong networking sample with touch-drag and keyboard paddle controls.
- A single-player fallback opponent so Pong can be tested without a second device.

## Important scope note

This is a foundation, not a completed conversion of the original HTML game. The original Pixel Mix Arcade collection contains many 2D and 3D games. Their game logic, assets, progression, mod support, and individual multiplayer rules still need to be ported and tested game by game. The menu currently lists a few future game slots, but Pong is the only implemented game in this starter.

Only age-appropriate content should be included in this build.

## Open the project

1. Install Godot 4.x on a computer that can run the Godot editor.
2. Open Godot and choose Import.
3. Select this folder's project.godot file.
4. Run the project.

## Test LAN multiplayer

1. Connect both Android devices (or computers) to the same Wi-Fi network.
2. Run the project on both devices.
3. On the first device, enter a player name and tap HOST ROOM.
4. Find the host device's local IPv4 address in its Wi-Fi network details.
5. On the second device, enter a player name and the host's local IP, then tap JOIN ROOM.
6. Both players tap READY.
7. The host taps START GAME and chooses Pong.
8. Drag on the screen to move your paddle. Keyboard controls are also available in desktop testing.

The host controls the left paddle and the joining player controls the right paddle. If connection fails, check that both devices are on the same Wi-Fi network and that the router does not have client/AP isolation enabled. ENet uses UDP port 7777.

## Android APK export

The project is configured with the Godot Compatibility renderer, but APK export is not configured yet. Before producing an APK, set up Godot's Android export templates and Android SDK/JDK, then configure the package identifier, app icon, permissions, and signing settings in Godot's Android export preset.

## Suggested porting sequence

1. Validate the LAN lobby and Pong sample on two devices.
2. Port turn-based games such as Tic-Tac-Toe and Connect Four.
3. Port other 2D real-time games with an authoritative host simulation.
4. Port the 3D games individually and profile performance on the target Android devices.
5. Rebuild mod loading and save/high-score behavior using safe, versioned data formats.
6. Run a complete multiplayer test pass for every supported game mode.
