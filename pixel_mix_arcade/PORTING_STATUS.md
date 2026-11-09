# Pixel Mix Arcade — porting checklist

Last updated: 2026-11-09

## Latest bug-fix pass

- [x] Add on-screen Snake direction buttons for touch tablets
- [x] Correct Snake wall/self collisions, tail-cell movement, and food placement
- [x] Improve Pong and Breakout ball collision handling
- [x] Correct Flappy Flyer pipe movement and collision exit handling
- [x] Add 3D camera framing, one-finger orbit, two-finger pinch zoom, and aspect-ratio-aware viewport sizing
- [x] Refresh tycoon owned counts, upgrade prices, affordability, income and rebirth labels dynamically
- [x] Port first playable versions of Dodge Rain, Fruit Catcher, Dino Runner and Whack-a-Mole
- [ ] Run Godot parser/editor validation and test on the target Android tablet

## Latest batch

All 51 arcade catalogue entries now have first-pass dedicated gameplay rulesets, including the earlier 18 games and the remaining maze, reaction, memory, racing, platform, timing, trivia, and arcade-action entries. A few source concepts have been simplified into age-appropriate arcade challenges.

## Source inventory

The uploaded HTML source identifies a catalogue of arcade minigames and five 3D worlds. This Godot project keeps the age-appropriate catalogue and omits the source's adults-only card pack.

## Implemented in this first commit series

- [x] Godot 4 project shell and main scene
- [x] Arcade menu and game catalogue
- [x] Five original 3D world entries
- [x] ENet LAN host/join session manager
- [x] First-pass GDScript gameplay rulesets for all 51 age-appropriate arcade minigames
- [x] Native 3D tycoon framework with procedural structures, upgrades, passive income, saving and rebirth
- [x] Local high-score saving
- [x] Zoo Tycoon data pack copied into the project as a source mod asset
- [x] Add six additional tycoon packs, four minigame packs, and five home-page palettes
- [x] Add JSON mod discovery, validation, user://mods import, community mod cards, custom tycoon recipe rendering, and saved home-page theme selection

## Not complete yet

- [x] Give all 51 age-appropriate minigame catalogue entries a first-pass playable GDScript ruleset
- [ ] Refine each minigame to improve original-rule accuracy, visuals, sound, balancing, and touch ergonomics
- [x] Apply shared one-finger orbit / two-finger pinch camera controls and reset framing across all five 3D worlds
- [x] Add shared visitor, passive-income, XP/level unlock and rebirth progression
- [x] Add Theme Park Tycoon-style park entry pricing, visitor needs/happiness, services, cleanliness/rating and a starter mission
- [ ] Expand world-specific building models, placement/build mode, animations and deeper progression
- [x] Load and validate JSON tycoon, minigame-pack, and home-page theme definitions
- [ ] Connect each game to game-specific LAN state synchronization
- [ ] Add LAN lobby roster/ready UI and per-game multiplayer rules
- [ ] Run Godot editor validation and two-device testing
- [ ] Configure Android export preset, app icon, package ID and signing

The JSON loader and UI have been reviewed statically, but have not yet been run through the Godot parser/editor. Minigame pack entries currently launch the referenced built-in game rules; their challenge parameters are displayed as metadata and are not gameplay modifiers yet.

All 51 minigames have first-pass playable implementations. The remaining arcade work is refinement and quality assurance, not filling blank porting-queue screens. Full feature parity, LAN synchronization, and Godot runtime validation are still outstanding.
