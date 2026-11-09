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

Minesweeper, Connect Four, 2048, Lights Out, Slide Puzzle, Tower Stack, Dodge Rain, Fruit Catcher, Dino Runner, and Whack-a-Mole now have dedicated gameplay logic, touch input, scoring, and end conditions in GDScript. 2048 supports swipe and keyboard controls.

## Source inventory

The uploaded HTML source identifies a catalogue of arcade minigames and five 3D worlds. This Godot project keeps the age-appropriate catalogue and omits the source's adults-only card pack.

## Implemented in this first commit series

- [x] Godot 4 project shell and main scene
- [x] Arcade menu and game catalogue
- [x] Five original 3D world entries
- [x] ENet LAN host/join session manager
- [x] Initial GDScript gameplay ports: Snake, Pong, Breakout, Flappy Flyer, Tic-Tac-Toe, Memory Match, Tap Rush, Number Sprint, Minesweeper, Connect Four, 2048, Lights Out, Slide Puzzle, Tower Stack, Dodge Rain, Fruit Catcher, Dino Runner, Whack-a-Mole
- [x] Native 3D tycoon framework with procedural structures, upgrades, passive income, saving and rebirth
- [x] Local high-score saving
- [x] Zoo Tycoon data pack copied into the project as a source mod asset

## Not complete yet

- [ ] Port the remaining minigames' original rules and visuals
- [ ] Rebuild all five 3D worlds' unique building models, player movement, animations, camera controls and source-specific progression
- [ ] Load and validate JSON mod packs in Godot
- [ ] Connect each game to game-specific LAN state synchronization
- [ ] Add LAN lobby roster/ready UI and per-game multiplayer rules
- [ ] Run Godot editor validation and two-device testing
- [ ] Configure Android export preset, app icon, package ID and signing

The game catalogue intentionally distinguishes between entries that are implemented and entries still in the porting queue. Do not treat the whole collection as converted until the checklist above is complete.
