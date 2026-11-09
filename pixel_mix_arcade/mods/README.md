# GameLAN Mod Packs

These JSON files are **content definitions**. The current Godot build does not yet include a runtime JSON mod/theme loader, so the packs are not selectable in-game until that loader is implemented.

## Tycoon packs
- dinosaur_park.json
- aquarium_tycoon.json
- city_builder.json
- fantasy_kingdom.json
- restaurant_expansion.json
- space_colony.json

Tycoon files follow the existing `tycoon_zoo.json` data shape (`tycoon` metadata plus six procedural building recipes). They are intended for the future custom-world/mod loader; the current 3D tycoon scene only loads the five built-in catalogue worlds.

## Minigame packs
- speed_circuit.json
- brain_lab.json
- adventure_arcade.json
- friendly_party.json

Each pack references existing age-appropriate game IDs and describes challenge variants. The current minigame scripts do not yet read these JSON variants.

## Home-page themes
- homepage_themes.json

Contains five palettes. The theme picker and application to the live home screen still need to be connected in GDScript.

The adult-only uploaded card pack is intentionally excluded.
