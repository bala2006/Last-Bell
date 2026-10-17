# Last Bell rules

Updated 2026-10-17.

IT Tag is the only passing mechanic. Passing IT never resets the shared tag timer. Players still IT at zero are eliminated. Floor Is Lava and Hot Potato have been removed from the rule catalog, bell rotation, simulation, bot decisions, controls, HUD, props and snapshots.

## Current bell modifiers

| Rule | Effect |
| --- | --- |
| Red Light | Stop on red; moving costs a point. |
| Giant | One player grows, moves slowly and delivers stronger knockback. |
| Ice Floor | Slippery movement and longer knockback slides. |
| Darkness | Reduced visibility; player lights and landmarks guide the chase. |

The game facade and native simulation both derive their modifier pool from `Rules.ORDER`. TAG remains permanent. The bell cadence and modifier limit retain their existing behavior.

The removed floor and potato props are no longer instantiated. Raised arena routes remain available for normal chases; they no longer have misleading SAFE labels. No PASS action is bound on keyboard, gamepad or touch.

The surviving daily mission, “Outlast 3 tag rounds,” now uses tag-round identifiers. Loading an older profile migrates its mission ID while preserving progress and claimed rewards.

LAN inputs no longer contain a separate pass action. Snapshots carry a version marker because the rule bit layout and packet length changed. All players in a room must use the updated game. A full 50-player snapshot with 49 eliminations occupies 1289 bytes, below the 1300-byte limit.

## Suggested modifiers (not implemented)

| Priority | Rule | Effect | Interaction with IT Tag |
| --- | --- | --- | --- |
| 1 | Sprint Recess | Everyone runs 15% faster for this bell. | Faster chases using the same TAG control, roles and clock. |
| 2 | Footprints | Running leaves a short, fading trail visible to everyone. | Adds tracking and route deception without a second holder or timer. |
| 3 | Low Gravity | Higher jumps and slower falls for everyone. | Makes rooftops useful escape routes. Keep normal tag reach; do not combine with Red Light or Giant. |
| 4 | Power Outage | Powers pause for one bell; their cooldowns also pause. | Creates a chase decided by movement and tagging. Announce before ending active power effects. |
| 5 | Double Jump | A second press of JUMP gives one extra airborne hop. | Adds a dodge using the existing jump control. Do not combine with Low Gravity. |
| 6 | Shortcut Gates | A few marked arena gates alternate between open and closed after a clear warning. | Changes chase routes. Gates must never trap players, obstruct a spawn, or leave the ring without an exit. |

Start with Sprint Recess and Footprints. They are easy to explain and preserve the existing win condition. Introduce one candidate at a time; keep at most one movement-changing modifier active. Rule updates belong in the side panel. Avoid extra carriers, transferable bombs or parallel elimination countdowns.

## Verification for this change

- Windows x86-64 and Android ARM64 native builds passed; a second generation/build pass required no rebuild.
- `tools/verify_experience.ps1 -SkipNetwork -Visual -Ui` passed: 27 unit checks, 93 gameplay checks, 30 experience checks, touch/control checks and desktop/touch screen captures. Touch captures run on Windows and do not establish phone performance.
- The separate two-process `network_host_run` passed outside the restricted sandbox: joining, remote movement and camera pitch, authoritative earnings, elimination, rematch, winner payout and disconnect recovery. The restricted-sandbox run could create a room but could not connect its client.
- `graphics_integration`, `arena_lifecycle` and `avatar_animation_parity` passed across the imported graphics pipeline.
- Windows release and Android Debug APK exports passed. Exported native library hashes match the rebuilt libraries.
- The existing exit-time resource warnings remain. No Android device run or new FPS measurement was performed for this rule-removal change.
