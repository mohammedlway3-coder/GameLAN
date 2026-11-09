# GameLAN Community Mod Format

GameLAN mods are open, editable JSON files. You can create a mod in any text editor, save it as `.json`, and share the file with other players.

## Install and share

1. Open GameLAN.
2. Tap **IMPORT JSON MOD** on the home screen.
3. Select the mod's `.json` file.
4. The loader validates it and copies it to `user://mods/`.
5. Use **VIEW MODS** to inspect loaded packs. Share the original JSON file with other players.

Built-in packs live in `res://mods/`; imported packs live in `user://mods/`. Imported files remain local to that device.

## Supported mod types

### Tycoon world

A tycoon JSON file uses the existing structure shown in `tycoon_zoo.json` and the newer world packs. Required top-level fields are `id`, `name`, `author`, `version`, and `tycoon`.

The `tycoon` object uses:
- `n`: in-game world name
- `e`: icon or emoji
- `d`: description
- `cur`: currency label
- `tap`: main tap-button label
- `sky`, `gr`, `core`: HTML colors for sky, ground, and world accent
- `names`: exactly six building names
- `rec`: exactly six building recipes, one per building

Each recipe is an array of parts. A part is:
`[type, width, height, depth, x, y, z, color]`

Supported part types:
- `b`: box
- `s`: sphere
- `c`: cylinder
- `k`: capsule

Example part: `["b", 2.0, 1.0, 2.0, 0, 0.5, 0, "#4aa3df"]`

### Minigame pack

Use `"category": "minigame_pack"` and a `games` array. Each entry requires a `game_id` that matches a built-in age-appropriate game and a `title`. Optional fields such as `mode`, `difficulty`, `time_limit`, and `target_score` are currently descriptive challenge metadata. Cards launch the referenced game's standard rules; gameplay modifiers are a future extension.

### Home-page themes

A theme pack contains a `themes` array. Every theme requires `id`, `name`, `background`, `panel`, `accent`, `secondary`, `highlight`, `text`, and `muted`. Colors use HTML hex notation, for example `#3df2ff`.

## Validation and safety

- JSON only; no scripts or executable code.
- Maximum file size: 128 KB.
- Mod IDs use lowercase letters, numbers, and underscores.
- Tycoon packs need exactly six building names and six recipes.
- Each recipe supports up to 20 parts.
- Minigame packs can reference only game IDs already included in GameLAN.
- Invalid or unsupported files are skipped and listed in **VIEW MODS**.

Community authors are responsible for the content they share. Only import files from people or sources you trust.
