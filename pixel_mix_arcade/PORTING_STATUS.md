# Pixel Mix Arcade — porting checklist

Last updated: 2026-11-10

## Latest bug-fix pass

- [x] Add on-screen Snake direction buttons for touch tablets
- [x] Correct Snake wall/self collisions, tail-cell movement, and food placement
- [x] Improve Pong and Breakout ball collision handling
- [x] Correct Flappy Flyer pipe movement and collision exit handling
- [x] Add 3D camera framing, one-finger orbit, two-finger pinch zoom, and aspect-ratio-aware viewport sizing
- [x] Refresh tycoon owned counts, upgrade prices, affordability, income and rebirth labels dynamically
- [x] Port first playable versions of Dodge Rain, Fruit Catcher, Dino Runner and Whack-a-Mole
- [ ] Run Godot parser/editor validation and test on the target Android tablet

## 3D action and horror expansion — first playable pass

- [x] Add The Backrooms: Five Floors Down to the 3D catalogue with five distinct level palettes, layouts, objective counts and escalating monster counts.
- [x] Add first-person 3D movement, touch controls, drag-look, sprint stamina, flashlight battery, pickups, exits and retry flow.
- [x] Add five creature archetypes and grid pathfinding so monsters can navigate the generated maze.
- [x] Add Night Shift: Blackout as a short horror mission using the survival framework.
- [x] Add Neon Breach as a five-sector first-person action variant with pulse-blaster combat, enemy-clearing objectives and a final Warden boss.
- [x] Add optional LAN player-presence, objective pickup, enemy defeat and level-transition events for these adventure modes.
- [ ] Add authored environment art, unique monster models/animations, spatial audio, music, effects and level-specific set pieces.
- [ ] Validate the generated mazes, AI, touch controls and co-op event flow in Godot and on two Android devices.

These adventure scenes are procedural first-playable builds using primitive 3D geometry. The five Backrooms levels have distinct palettes, seeded maze layouts, level-specific environmental props and different objective item shapes, but they are not yet at a finished high-art asset standard. Co-op currently synchronizes player presence and selected objective events; it is not yet a fully authoritative shared simulation or a complete lobby/ready flow. No Godot runtime or Android device test has been run in this environment.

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
- [ ] Complete authoritative game-specific LAN state synchronization across every game
- [ ] Add LAN lobby roster/ready UI and per-game multiplayer rules
- [ ] Run Godot editor validation and two-device testing
- [ ] Configure Android export preset, app icon, package ID and signing

The JSON loader and UI have been reviewed statically, but have not yet been run through the Godot parser/editor. Minigame pack entries currently launch the referenced built-in game rules; their challenge parameters are displayed as metadata and are not gameplay modifiers yet.

All 51 minigames have first-pass playable implementations. The remaining arcade work is refinement and quality assurance, not filling blank porting-queue screens. Full feature parity, LAN synchronization, and Godot runtime validation are still outstanding.
