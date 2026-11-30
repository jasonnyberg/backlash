# BACKLASH · Neon Frontier

A playable, independent Godot 4 reinterpretation of the Amiga-era first-person arena shooter: low-altitude hover combat, hostile craft approaching from every direction, radar, and score chasing. This is a new implementation, not an emulator or a port of the original code.

## Play

Requires **Godot 4.3+** (verified here with Godot 4.7.2). No addons or downloads are needed; generated WAV assets are included.

```sh
cd /home/jwnyberg/backlash
godot --path .
```

Or open `project.godot` in the Godot editor and press **F6/F5** to run the main scene/project.

| Input | Action |
|---|---|
| Enter / left click | Deploy from title |
| W / S | Forward / reverse |
| A / D | Strafe |
| Mouse | Aim / turn |
| Arrow keys | Keyboard-only aiming |
| Left mouse / Space | Twin pulse cannons |
| Right mouse / E | Homing missile; acquires nearest hostile |
| Shift | Boost |
| Esc / P | Pause / resume |
| Tab | Release / capture mouse |
| M | Mute / unmute |
| Enter / R | Redeploy after game over |

Losing window focus automatically pauses gameplay. Controls work without mouse capture using the arrow keys and Space/E.

## Included

- First-person 3D hovercraft with inertial movement, cockpit, bank, boost FOV, and hit shake.
- Procedural neon-grid arena, solid relay towers, perimeter beacons, mountainous skyline, stars, and slow lighting cycle.
- Three enemy variants: skirmishers, armored crawlers, and bobbing aerial drones; enemy fire leads a moving player.
- Twin pulse cannons with overheating and cooling; nearest-target homing missiles.
- Swept projectile collision (fast bullets cannot skip through targets), solid tower collisions, explosion debris.
- Escalating sectors, shield repairs between sectors, collectible green salvage, five starting hulls, respawn protection.
- Kill chains (up to 4×), extra hulls every 10,000 points, saved personal best on game over.
- Resolution-independent vector HUD: hostile brackets, distance labels, compass, radar, heat, shield, missiles, hulls.
- Original synthesized sound effects and looped engine hum. `tools/generate_audio.py` regenerates the WAV assets using Python's standard library.
- Title, pause, game-over, restart, keyboard-only controls, automated demo/screenshot hooks, and tests.

## Verify

```sh
python3 tools/verify.py
```

The verification runner imports the project, runs **40 state and scene-integration checks**, then runs an automated combat smoke test. It treats Godot script errors as failures even if Godot exits with status zero.

Individual commands:

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/run_all.gd
godot --headless --path . -- --auto --frames 3600
```

Capture real rendered gameplay (requires a graphical display; do not use `--headless` for screenshots):

```sh
godot --path . -- --auto --frames 400 --shot /absolute/path/gameplay.png
```

`--auto` pilots and shoots automatically for smoke testing, not as a player-facing difficulty setting. `--frames` quits after the specified render-frame count; it is not a fixed-duration replay.

## Layout

- `scripts/main.gd` — world, player, enemies, weapons, effects, audio, lifecycle.
- `scripts/game_state.gd` — renderer-independent scoring, lives, shield, waves, swept-hit helper.
- `scripts/hud.gd` — vector HUD and menu drawing.
- `tests/run_all.gd` — state and actual scene-integration assertions.
- `audio/` — original PCM WAV effects.
- `tools/` — audio generation and verification.

## Scope

This is a complete **first playable**, not a claim of feature-for-feature historical fidelity or a finished commercial release. It currently has one procedural arena, escalating survival sectors, and keyboard/mouse controls. There is no campaign, gamepad binding UI, network multiplayer, or packaged platform export. World axes follow Godot convention: Y up, forward -Z. Hover physics and collision are deliberately arcade-style; distant mountains and the cockpit are visual geometry, not rigid-body simulations.

## Attribution

Inspired by *Backlash* from Novagen. The original game's name and historical assets belong to their respective owners. No original game code, art, music, ROMs, or disk images are included. All artwork here is procedural; audio is synthesized from source in this repository. This project is an unofficial tribute, not affiliated with the original creators.

New source code and generated assets are provided under the MIT license in `LICENSE`; that license does not grant rights to the original game's branding or assets.
