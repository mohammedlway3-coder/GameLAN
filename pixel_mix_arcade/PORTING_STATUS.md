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

## Static QA pass — 2026-11-10

- [x] Re-scan the seven core GDScript files: main, catalogue, adventure, arcade, tycoon, mod loader, and network manager.
- [x] Check for duplicate function and constant declarations; none were found after the AdventureGame fix.
- [x] Check balanced brackets/parentheses/braces and terminated quoted strings; no structural mismatches were found by the lightweight scanner.
- [x] Check private helper calls against function declarations; no unresolved underscore-prefixed helper calls were found.
- [x] Check all 51 arcade catalogue IDs against the arcade rules script; all 51 are present with no duplicate catalogue IDs.
- [x] Confirm main.gd contains exactly one AdventureGame preload.
- [x] Fix the adventure touch pad so multiple directions can be held together and released independently; reset held directions on level start.
- [ ] Run the Godot 4 editor/parser, import the project, and play-test every mode.
- [ ] Test touch movement, pinch/orbit, collision, extraction, saving, and LAN on physical Android devices.

This pass is static source inspection only. The environment used for this review has no Godot executable or GDScript linter, and GitHub reports no CI statuses or workflow runs for the current fix commit. Therefore parser correctness, runtime behavior, rendering performance, and Android compatibility remain unverified. The LAN layer is still an event relay rather than an authoritative synchronized simulation. Do not treat this checklist as a completed runtime QA pass.

## 3D action and horror expansion — first playable pass

- [x] Reframe The Backrooms as **A.S.D. — Anomalous Survey Division: Operation Hydrite**, a five-threshold extraction campaign.
- [x] Add five distinct level palettes, seeded layouts, escalating creature counts and level-specific environmental props.
- [x] Make Hydrite the central objective: recover each threshold's quota, trigger structural destabilization, then reach the extraction door before the countdown expires.
- [x] Add first-person 3D movement, touch controls, drag-look, sprint stamina, flashlight battery, a marked extraction beacon and retry flow.
- [x] Add optional field supplies: battery cells, suit patches and stabilizer charges that extend the escape window.
- [x] Add five creature archetypes with distinct procedural silhouettes and grid pathfinding.
- [x] Add skippable cinematic briefing cards, threshold-specific radio moments, extraction dialogue and a five-level ending sequence.
- [x] Add non-flashing destabilization feedback through fog density, subtle camera movement, lighting changes and more aggressive pursuit.
- [x] Add Night Shift: Blackout as a short horror mission using the survival framework.
- [x] Add Neon Breach as a five-sector first-person action variant with pulse-blaster combat, enemy-clearing objectives and a final Warden boss.
- [x] Add optional LAN player-presence, objective pickup, enemy defeat and level-transition events for these adventure modes.
- [ ] Replace procedural placeholder geometry with authored high-detail environment and monster assets, full character animation, spatial audio, music, and polished cinematic camera sequences.
- [ ] Validate the generated mazes, AI, touch controls and co-op event flow in Godot and on two Android devices.

The Backrooms now follows a complete first-pass extraction loop: collect the Hydrite quota, trigger a timed destabilization phase, then sprint to the beacon while the creatures pursue more aggressively. Optional battery, medical and stabilizer supplies support the run. Story delivery currently uses skippable, tween-driven briefing/cinematic cards and radio text; these are not yet fully animated 3D cinematics with recorded voice acting. Environments and creature silhouettes remain procedural placeholder geometry rather than final high-art assets. Co-op synchronizes selected player and objective events, but is not yet a fully authoritative shared simulation or complete lobby/ready flow. No Godot runtime or Android device test has been run in this environment.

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
