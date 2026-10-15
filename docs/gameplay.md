# Last Bell

A last-one-standing schoolyard party game. Everyone starts with **15 points**. Mistakes cost **1**, checkpoints give **+3**, and at **0** you are out and spectate. The last player standing wins.

## Modes

| Mode | Players | Clock | Ranked |
| --- | ---: | --- | --- |
| Survival | 50 | 10 min, then sudden death | yes |
| Quick Recess | 20 | 4 min, then sudden death | yes |
| Training Yard | 12 | untimed | no (rewards capped) |

Sudden death removes checkpoints and keeps shrinking the play ring until one player is left. Online rooms (LAN, room codes) run the same rules with the host as the authority.

## Rules

TAG is always on. Roughly 8% of the survivors are IT. A tag costs the victim a point and hands them IT. There is a short no-tag-back window, and IT players who don't tag before their timer runs out lose a point.

The bell rings on a schedule that speeds up as the match goes on. Each bell adds or removes one modifier. The HUD previews the next change before it happens, and every change gives a short settle-in period:

- **Red Light**: an amber warning, then freeze. Moving or jumping costs a point. Attacks, passes and the potato fuse pause.
- **Floor Is Lava**: the ground hurts. Climb crates, roofs and the tunnel.
- **Hot Potato**: holding the potato when it explodes costs a point. Pass it by hitting someone.
- **Giant**: random players grow, hit harder and are easier to catch.
- **Ice Floor**: low traction. It never overlaps with lava.
- **Darkness**: lights dim and IT players glow.

At most two modifiers run in the first seven minutes, and three after that. Every fourth bell is a recovery bell that removes one.

## Powers

Each player equips two powers. Bots use the same set, cooldowns and upgrade levels.

| Power | Unlock level | Effect |
| --- | ---: | --- |
| Dash | 1 | burst forward |
| Pogo | 1 | super jump |
| Bubble | 3 | 2.5 s immune to tags, hits and the potato |
| Magnet | 5 | pull nearby Bells for 5 s |
| Stomp | 8 | knock back everyone close |
| Sneak | 12 | 3 s hidden from bots, +20% speed |

Upgrades (to level 5) shorten cooldowns. Keyboard: Q / E. Gamepad and touch buttons are bound by default.

## Progression

- **Bells** come from coins picked up in matches (a pickup combo multiplies them), placement, victories, tags, missions, level-ups and the 7-day login calendar. Day 7 gives a free Bell Box.
- **Shop**: cosmetics (outfits, hats, packs and trails, in four rarities), four daily deals at 20% off, and Bell Boxes with odds shown on screen. A duplicate from a box is refunded in Bells.
- **XP and levels** unlock powers. **RP** from ranked modes moves you through the rank tiers. The weekly Recess League ladder is a seeded **offline** leaderboard of bots. It is not an online leaderboard.
- **Daily missions**: three per day, chosen from the date.

The profile is stored at `user://profile.json` and the settings at `user://settings.cfg`.

## Arenas

Pick an arena (or RANDOM) at the top of the PLAY screen. The choice is saved in the profile and the menu backdrop rebuilds behind a short loading overlay. Online, the host's arena is sent with the round start, so every client builds the same map.

| Arena | Look | Highlights |
|---|---|---|
| SCHOOLYARD | Golden hour | Brick school and bell tower, playground, court, giant LAST/BELL lettering, bus loop, picnic tables, four outer districts |
| OFFICE PARK | Midday, city skyline | Glass HQ with cubicle floors and a roof helipad, two-deck parking garage, cafe, amphitheater, lab, gym, warehouse docks, annexes |
| IRON GATE PRISON | Desert sunset | Two-tier cell blocks with barred cells and catwalks, yard, control tower, mess hall, laundry, walled perimeter with guard towers and sweeping searchlights |
| LAST BELL STADIUM | Floodlit dusk | Striped pitch, walk-on goals, track, seven-tier seating bowl with tunnels, live scoreboard, LED ad boards, trophy plaza, parking |

All arenas share the 160x160 voxel world, rules and balance. Each map script in `src/world/maps/` exposes `generate(world) -> map_info` and `dress(props)`; shared builders live in `src/world/map_kit.gd`, themes in `src/data/arenas.gd`. Sixteen extra blocks (asphalt, carpet, marble, steel, bars, chain-link, turf, seats, hazard stripes, ...) are painted at load time by `src/world/extra_tiles.gd`. To add an arena: write a map script, add an entry to `Arenas.ARENAS`/`ORDER`, and the headless per-arena checks cover it automatically.
## Code layout

```
src/core        Settings, Profile and Sfx autoloads; pure ProfileModel
src/data        arenas, catalog, modes, missions, powers, ranks, rules (data only)
src/game        game.gd orchestrator, match_state, match_balance, actor, power_system,
				pickups, bot_brain, camera_rig, fx
src/world       voxel world, map kit, extra tiles, sky, props, navigation; maps/ per arena
src/characters  blocky avatar and cosmetics
src/net         LAN networking, room codes, snapshots
src/ui          UI kit, HUD, touch controls, minimap, menu_controller, screens/
```

## Platforms

Desktop uses Forward+. Mobile uses the Mobile renderer, sensor-landscape orientation and ETC2/ASTC textures. Quality presets (AUTO/LOW/MED/HIGH/ULTRA) and dynamic resolution keep the frame rate up. `export_presets.cfg` has an Android (arm64-v8a) preset and a Windows preset.

## Android build

Already configured on this machine:

- Export templates 4.7.2 in `%APPDATA%\Godot\export_templates\4.7.2.stable` (Android and Windows).
- Editor settings: Android SDK `%LOCALAPPDATA%\Android\Sdk`, Java `C:/Program Files/Java/jdk-17`, debug keystore `%APPDATA%\Godot\keystores\debug.keystore` (standard `android`/`androiddebugkey`).
- Release keystore `android/keystores/lastbell-release.keystore` (alias `lastbell`, RSA 4096, 10000 days). Its password is only in `.godot/export_credentials.cfg`. Both are ignored by `.gitignore`, and `android/keystores` has a `.gdignore` so it is never packed. **Back up the keystore and password**: Play Store updates must be signed with the same key.
- Launcher icons in `assets/icons/` (regenerate with `godot --headless --path . -s res://tools/make_icons.gd`).

Build from the editor (Project > Export > Android) or headless:

```
godot --headless --path . --export-debug "Android" build/android/LastBell-debug.apk
godot --headless --path . --export-release "Android" build/android/LastBell.apk
apksigner verify --print-certs build/android/LastBell.apk
adb install -r build/android/LastBell.apk
```

The APK is arm64-v8a, minSdk 24, targetSdk 36, about 28 MB. Google Play requires an AAB: enable Gradle build (Project > Install Android Build Template) and set `gradle_build/export_format` to AAB when you are ready to publish.
## Verification

```
godot --headless --path . -s res://tests/run_headless.gd
```

This runs `tests/test_match_state.gd` (13 tests) and `tests/test_profile_model.gd` (13 tests), then 82 in-engine checks from `tests/gameplay_checks.gd` against the real `main.tscn`. The checks cover menus, modes, pause/resume, penalties, tagging, the shield, combos, checkpoints, rule rotation, powers, elimination and spectating, sudden death, results, network snapshots, the home layout, and for every arena: build, navigation size, spawn/showcase/bell placement, lava refuges, props, minimap, clear spawns and a simulated match. The run exits non-zero if anything fails, and the report goes to `.godot/verification/survival-checks.json`. The gameplay checks back up your profile and restore it when they finish.

The balance values (bell timing, rewards, RP curve) still need human playtesting.
