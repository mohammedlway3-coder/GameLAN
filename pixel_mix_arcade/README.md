# Pixel Mix Arcade — Godot 4 conversion

This is the native Godot 4 / GDScript conversion of the uploaded `Pixel_Mix_Arcade_45_3D.html`. It lives in `pixel_mix_arcade/` on the repository's `main` branch.

## What's in this first conversion milestone

- Native Godot project configuration with the Compatibility renderer selected for Android-oriented rendering.
- Arcade home screen with the age-appropriate minigame catalogue found in the HTML source.
- Five 3D world/tycoon entries from the HTML source: Pizza Empire, Farm Simulator, Space Miner, Theme Park, and Robot Factory.
- LAN host/join networking foundation using ENet over UDP port 7777.
- First-pass playable GDScript implementations for all 51 age-appropriate arcade catalogue entries, including maze, memory, puzzle, racing, platform, reaction, timing, trivia, and arcade-action game types. Several source concepts are reinterpreted as non-weapon, non-wager arcade challenges.
- A shared 3D tycoon framework with procedural scenes, visitor movement and spending, passive income, XP/levels, unlocks, saving, upgrades, and rebirth progression. Theme Park Tycoon 3D adds entry pricing, guest needs/happiness, food/drink/restroom/bench/trash services, park rating, and a claimable park goal.
- Local high-score saving for supported arcade games.

## Recent gameplay and camera fixes

- Snake now has visible touch direction buttons, keyboard direction support, wall/self collision checks, legal tail-cell movement, and food placement that avoids the snake.
- Pong and Breakout use improved ball/paddle collision checks and wall bounds; Flappy Flyer updates pipe rectangles reliably and stops processing after a collision.
- Restart resets the Snake movement timer and 2048 swipe origin.
- All five 3D worlds share one camera rig: one-finger drag orbits, two-finger pinch zooms, a Reset View button restores the default framing, and desktop mouse drag/wheel controls remain available. The viewport follows the device aspect ratio.

These changes have been reviewed and committed, but they have **not** been compiled or run in the Godot editor in this environment. Godot parser/runtime validation and testing on the target tablet are still required.

## Honest porting status

All 51 arcade catalogue entries now have first-pass playable GDScript rulesets rather than porting-queue screens. They are not yet exact feature-for-feature reproductions of every original JavaScript game, and they still need balancing, visual polish, and device testing. The 3D worlds are native procedural recreations; detailed custom models, build placement, richer animations, and additional world-specific systems remain future work.

The original adults-only card pack is intentionally omitted. It is not included in this teen-appropriate build.

## Open in Godot

1. Install Godot 4.x.
2. Import `pixel_mix_arcade/project.godot`.
3. Run the main scene.

## LAN

- Host and join devices must be on the same Wi-Fi/LAN.
- The host taps **HOST LAN**.
- Other devices enter the host's local IPv4 address and tap **JOIN LAN**.
- ENet uses UDP port 7777.
- This milestone provides the session manager and reliable event relay. Each individual minigame still needs its own authoritative multiplayer rules and state synchronization before it can be called fully multiplayer.

## Android APK preparation

The project now includes `ANDROID_EXPORT_CHECKLIST.md` with the recommended Android package ID, Godot export-preset steps, SDK/template setup, safe signing guidance, and a device-testing checklist. The Android export preset must be generated and validated in the Godot editor; no APK has been built yet. Do not commit release keystores or signing passwords.

## Remaining development work

1. Refine all 51 minigames for closer rule accuracy, stronger visuals, sound, balancing, and touch controls.
2. Expand the five 3D worlds with more distinctive buildings, build placement, animations, and world-specific progression.
3. Expand JSON mod support with minigame rule modifiers, mod export/share tools, and richer custom-world options.
4. Add game-specific LAN synchronization and lobby/ready controls.
5. Run Godot editor validation and two-device LAN tests, then configure Android APK export.


## Latest 3D and arcade update

- All 51 minigame entries now have first-pass gameplay rules, controls, scoring, and end conditions or progression loops.
- All five 3D worlds share one-finger orbit, two-finger pinch zoom, a reset-camera control, and mouse equivalents.
- Tycoon prices, owned counts, affordability, levels, XP, visitor counts, and passive income refresh as the economy changes.
- The 3D worlds have themed procedural details and visible moving visitors. Theme Park Tycoon 3D adds guest services, needs, happiness, cleanliness, park rating, entry pricing, and a starter mission.
- These are committed source changes; Godot parser/runtime and tablet testing are still required.


## Incremental tycoon update

The five 3D worlds now share a visitor-and-income progression layer. Visitors circulate around the world, spend money, and contribute XP. Purchases increase passive income and unlock higher-tier upgrades as the player's level rises.

Theme Park Tycoon 3D has a deeper management loop inspired by the broad design ideas in Theme Park Tycoon 2: park entry pricing, visitor happiness and needs, service buildings (food, drink, restrooms, benches, and trash cans), park cleanliness/rating, and a claimable early park goal. This is an original implementation with simplified systems, not a copy of TPT2.


## Community JSON mods

GameLAN now has a data-only JSON mod loader.

- Built-in mod files are discovered from `res://mods/`.
- Imported community mods are copied into `user://mods/` and loaded on the next scan.
- Use **IMPORT JSON MOD** on the home screen to import a `.json` file, and **VIEW MODS** to see loaded packs and validation errors.
- Custom tycoon packs load as playable 3D worlds and render their six building recipes from JSON.
- Minigame packs add community challenge cards that launch the referenced built-in minigame. At this stage, the pack's challenge settings are descriptive metadata; they do not yet alter the underlying game's rules.
- Theme packs populate the home-page theme selector. The selected theme is saved locally.

### Mod safety and limits

Mods are intentionally open and editable, but the loader accepts **JSON data only**. It never executes GDScript, expressions, or embedded code. Files larger than 128 KB, malformed JSON, unsupported mod types, unknown minigame IDs, invalid colors, and invalid tycoon recipes are rejected. The current tycoon format supports six buildings with box (`b`), sphere (`s`), cylinder (`c`), and capsule (`k`) parts.

To share a mod, share its `.json` file. Another player can import it from the home screen. Mod files are not uploaded automatically; sharing is up to the creator.

See `mods/README.md` for the authoring format and examples.
