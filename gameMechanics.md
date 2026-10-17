# Current rule decision (2026-10-17)

Floor Is Lava and Hot Potato have been removed at the player's request. IT Tag is the only passing mechanic. The live bell modifiers are Red Light, Giant, Ice Floor and Darkness. The older proposal below is historical; its suggestions to restore Hot Potato or add lava-dependent mechanics are superseded. See [the current rules and candidate modifiers](docs/rules.md).

---

# Last Bell — Game Mechanics Improvement Plan

**Artifact.** Current vs proposed game mechanics: rule text, numbers, evidence, implementation hooks, tests, sequencing.

**Path.** `C:\Users\balac\.opencode\plan\gameMechanics.md`. Plan mode restricts writes to this directory. To land it in the repo after switching agents:
`Copy-Item 'C:\Users\balac\.opencode\plan\gameMechanics.md' '.\docs\gameMechanics.md'`

**Method.** Six parallel read-only workers: four web-research slices (top games, Squid Game canon, fun psychology, social/mobile/bot design) and two code slices (current-mechanic inventory, extension points). Every code claim carries `file:line`; every research claim carries an evidence ID resolved in §14. Workers wrote nothing.

**Evidence grades.** `[STRONG]` peer-reviewed/replicated · `[MOD]` credible industry or single study · `[FOLK]` designer wisdom, unsourced · `[CANON]` Squid Game / media rule text · `[CODE]` verified in this repo.

**Read order.** §1 diagnosis → §2 pillars → §3 master current-vs-proposed table (the requested core) → §4 new mechanic specs → §5 workstream deep dives → §6 sequencing + tests + telemetry → §7 risks → §8 ledger.

---

## 1. Diagnosis

### 1.1 What Last Bell is today (verified)

A 50-player 3D voxel last-one-standing party game, Squid-Game flavoured. Everyone starts on 15 points, capped at 15; checkpoints give +3 (`gameplay.cpp:478`), mistakes cost −1 (`gameplay.cpp:489`), 0 = eliminated and you spectate, last one standing wins. TAG runs permanently in rounds: ~8% of survivors become IT (`gameplay.cpp:1825`), one shared countdown (32/26/20/15 s at balance_time 120/420/600, `src/game/match_balance.gd:16`), passing IT hands it over and costs the victim a point, whoever holds IT at zero is out, 3 s break, new IT. Every ~26 s the school bell adds or removes a global modifier from RED LIGHT / FLOOR IS LAVA / GIANT / ICE FLOOR / DARKNESS, max 2 before 7:00 and 3 after, every 4th bell removes one. Two equipowers from Dash / Pogo / Bubble / Magnate / Stomp / Sneak. Modes: Survival 50p/10 min, Quick 20p/4 min, Training 12p untimed. Winner-takes-all prize pool, Bells/XP/RP progression, LAN room codes.

### 1.2 The eight evidenced problems

| # | Problem | Evidence | Consequence for the player |
|---|---|---|---|
| D1 | **HOT POTATO is fully built and switched off by one line.** `rule_pool` omits it in the live facade while the spec includes it; a test enshrines its absence. | `src/game/game.gd:649`, `native/spec/game.gd:626`, `tests/gameplay_checks.gd:196` | The single cheapest content win in the repo sits unused; the `pass_potato` input is already bound. |
| D2 | **0–120 s is a risk-free window.** Ring pinned at 112 (whole arena), 26 s bells, no forced contact, no objective. | `src/game/match_balance.gd:28`, `:16` | Passive play is optimal for the first 15% of every match — the exact window where churn happens. |
| D3 | **Elimination double-punishes at the emotional peak.** Non-winners forfeit every collected Bell while the HUD tells them their Bells grew the pot. | `native/spec/profile_model.gd:367-375`, `native/spec/hud.gd:495` | Peak-end memory of the match is "I lost my money and it funded someone else." |
| D4 | **Prize pool, coins and combo are never synced.** The pot shown to clients is faked as `(match_count − alive) × 100`. | `native/spec/hud.gd:495`, `src/game/game.gd:650` | Every non-host player watches a lie; LAN winners can be paid a different pot than the one displayed. |
| D5 | **IT assignment is a die roll and collapses to exactly 1 IT late.** | `gameplay.cpp:1825` | Ranked-feeling unfairness, plus an endgame tag ping-pong farm when one IT can only chase one victim. |
| D6 | **Protection windows stack** (spawn 2.0 s + teleport 0.9 s + snapshot 0.2 s). | `gameplay.cpp:1911`, `:1959`, `native/spec/snapshot.gd:119` | A freshly-spawned player can free-roam through a tag round unpunished. |
| D7 | **Dual-source drift is the top breakage risk.** `native/spec/game.gd` compiles to C++; `src/game/game.gd` shadows it; editing one silently changes only that path. | W6 §A, §H; live proof: D1 | The exact bug class that already shipped D1. |
| D8 | **Snapshot rule bitmask comes from `Rules.ORDER` (u8): 2 free slots.** Header 42 B, per-actor 22 B, per-checkpoint 7 B, hard `<1300 B` assert; 7 of 8 actor flag bits used. | `native/spec/snapshot.gd:21-30,119`, `tests/gameplay_checks.gd:243` | Any new-rule plan must respect a real bit budget, not hand-wave it. This plan does (§4.2). |

### 1.3 Thesis

Last Bell is a 10-minute tag game with random weather. The fix is not more rules — it is **structure**: three timed acts, a social layer, a bell that conducts instead of interrupting, elimination as a peak rather than a dead end, and stuck-on value for players who are losing. The three rules to steal from the series are exact-size groups (Mingle), order-as-drama (Relay/Pentathlon), and the exit vote (kept as an optional social mode, not the default) — all three are rule *mechanics*, not set dressing.

---

## 2. Design pillars

Each pillar names the research it comes from and the one structural change it forces. Pillars that rest only on `[FOLK]` are marked and are never load-bearing.

| # | Pillar | Rule of the pillar | Forced change | Evidence |
|---|---|---|---|---|
| P-I | **Readable chaos beats more chaos** | A 50-player screen is only fun while the player can name what is happening. Every hazard and every threat gets three simultaneous signals (colour + shape + text/haptic). | Hazard tri-coding on RED LIGHT / LAVA / ICE / DARKNESS; entity outline budget; event feed entries always tap-to-spectate. | `[MOD]` G4, G25, G26, G27, G28 |
| P-II | **Tension is a sawtooth, not a ramp** | Punishment windows must alternate with named recovery windows, or arousal flattens into noise. | Every 4th bell becomes the **RECESS BELL**: always positive (clears a hazard *and* grants a gift), and every bell gets a 4-beat telegraph. | `[STRONG]` P4, P5, P7; `[MOD]` G1, G13 |
| P-III | **Endowed points, defended points** | A visible pool of 15 that drains is an endowment, not a health bar. Players defend, hoard and grieve it — so the moment of loss must be staged, and the last 3 points must be hard to take. | Adaptive grace below 4 points; `STAKE SITE` framing for coins; staged elimination; no double-loss payout. | `[STRONG]` P8, P9, P10; `[MOD]` P11, P12 |
| P-IV | **Elimination is the peak, and the loser keeps a story** | Peak-end memory is set by the best moment and the final screen. Losing must feel like a moment of drama that pays out something. | Death cam, farewell taunt, pool receipt line, accolade payouts paid from a separate channel; VIP BOX for spectators. | `[STRONG]` P6, P7; `[MOD]` G12, G24 |
| P-V | **Fairness is procedural, not statistical** | Players forgive randomness they can see coming and blame randomness they cannot. Random IT in a scored match is the worst of both. | IT selection becomes positional and telegraphed (closest to the bell), never a die roll; every penalty prints its cause. | `[STRONG]` P21; `[MOD]` G16, P3; `[CANON]` S24 |
| P-VI | **The room is the content** | Social games live on other people, not systems. Even a bot lobby must produce grudges, callouts and betrayals the player can retell. | Bot persona packages with visible habits, grudge tracking, post-match highlight card, emote/ping wheel. | `[STRONG]` P2, P20; `[MOD]` G5, G7, G19, G23 |

---

## 3. Master table — current vs proposed

`Cost` keys: `data` = data table only · `gd` = GDScript only · `spec` = needs `native/spec` edit + `tools/native_codegen.py` regeneration · `cpp` = hand-written `native/src/*.cpp` · `snap` = touches the snapshot format (bit budget, §4.2) · `props` = needs world props.

### 3.1 Match flow

| Area | Current | Proposed | Why | Cost |
|---|---|---|---|---|
| Match structure | Flat: countdown → ring closes on a timer → sudden death. Stages at 120/420/600 s. | **Three named acts**: `ACT I RECESS` 0–100 s, `ACT II CLASS ELECTION` 100–420 s, `ACT III LAST BELL` 420 s→, plus `EXTRA RECESS` sudden death. Stage banner + audio stinger on each transition, scale by mode. | Acts give a narrative spine and let each phase have its own objective; act names are cheap retellable content. `[MOD]` G1, G4 | `gd` |
| Opening window | 112-radius arena, 26 s bells, no objective. Passive play optimal (D2). | **STAKE SITES**: 3 announced clusters (checkpoint + 6-coin trail each) revealed at t=0 with edge arrows; first bell at 100 s is the act transition. Roll call at 60 s names the 3 stake sites to the whole lobby. | Gives the first 100 s a reason to move, and makes the opening a race rather than a wait. `[STRONG]` P4 (flow needs a goal); `[FOLK]` G30 | `gd` + `props` |
| Ring | 112 → 18 (120–600 s) → 0.1; outside grace 4 s, 2 s in sudden death. | Keep radii; start the visible `RING CLOSING` stage at **100 s** (act change), damage onset unchanged at 120 s. Add ring-edge tick sound in the final 3 s of grace. | Warning-before-punishment is the PUBG lesson: the player must never be surprised by a rule they could have read. `[MOD]` G1 | `gd` |
| Bell cadence | 26/22/18 s at 0/120/420 s; 4 s SFX preview, ≤5 s HUD `NEXT`; hazard recovery 4 s; max 2 mods (3 after 7:00); every 4th bell removes one. | **26 / 20 / 17 / 15 / 12 s** at balance_time **0/100/300/480/600 s**; max mods **3 from 300 s**; keep 4 s hazard recovery. Every 4th bell is the **RECESS BELL** (§4.3). | Increasing bell density is the cleanest arousal ramp, and it needs no new systems. `[STRONG]` P4, P5 | `gd` |
| Bell telegraph | A jingle + HUD text. | **4-beat ritual**: (1) distant bell audio, (2) chalkboard slam + camera nudge ≤2 px, (3) sky/light pulse ≤3 flashes/s, (4) rule card with icon + 5-word rule text + one-line counterplay hint ("FREEZE ON RED. THE YARD IS WIDE."). | Telegraphing converts a punishment into a skill check, and it fixes the accessibility flash limit at the same time. `[MOD]` G1, G25; `[STRONG]` P17 | `gd` + `props` |
| Sudden death | Pickups hidden, ring at 0.1, milestones 25/10/5/3/2. | Add **EXTRA RECESS**: hazard rain on a fixed cadence (deterministic RNG from `match_seed`), a 10 s countdown banner, and the 1v1 **FINAL BELL** court when alive hits 2 (§4.6). | Sudden death currently reads as "everything got quiet and small"; it should read as an event. `[MOD]` G13 | `spec` |
| Milestones | 25/10/5/3/2 announcements. | Keep; add a **PAIR-COUNTS-DOWN** shout at 3 alive ("TWO MORE AND IT'S THE COURT") and a single zoomed camera beat at 2 alive. | Anticipation is a pleasure beat on its own; the last two are the only players everyone remembers. `[MOD]` G24 | `gd` |

### 3.2 TAG

| Area | Current | Proposed | Why | Cost |
|---|---|---|---|---|
| IT count | `clamp(ceil(alive × 0.08), 1, alive − 1)` → 1 IT at ≤13 alive. | `clamp(ceil(alive × 0.08), 2, alive − 1)` from `ACT II` onward, and `3` when alive ≤ 8. | One IT in a 13-player lobby means 12 people can safely ignore the tag system — the anti-farm floor also removes the ping-pong endgame (D5). `[MOD]` S24 | `spec` |
| IT selection | Uniform random (`gameplay.cpp:1825`). | **Positional and telegraphed**: IT = the N survivors nearest the bell tower at round start, announced 2 s early ("THE BELL HAS CHOSEN…"). Ties broken by lowest points, then by actor id. | Positional selection is learnable, dodgeable and printable to the player — it converts a die roll into a decision. `[STRONG]` P21; `[MOD]` G16 | `spec` |
| Tag penalty | Victim −1, tagger +1 tag / +2 combo / +2 coins. | Keep, plus **anti-farm**: re-tagging the same victim inside 10 s pays nothing and prints "NO REPEATS". No-tag-back 2.5 s → **3.5 s** in ACT II, 4 s in ACT III. | The current numbers punish the victim twice per second in a cluster; the chain rule keeps the fear without the farm. `[STRONG]` P21 | `spec` |
| IT movement | IT speed ×1.08. | Keep ×1.08 in ACT I, ramp to **×1.12** in ACT III. Mirror the change in the HUD ("YOUR LEGS ARE FASTER. SO ARE THEIRS."). | The IT should feel like a role with a clock, not a label. `[MOD]` G4 | `spec` |
| Tag countdown | 32/26/20/15 s at 120/420/600 s; passing never resets; holder at zero is out; 3 s break. | Keep values, add a **visible ring dial** on the HUD and a floor-level tick under 5 s. Add a `TAG CHAIN` stat: 3 tags in one round grants "HOT HANDS" (a cosmetic badge + 1 point). | The countdown is the game's best tension object and currently lives as a number only. `[STRONG]` P4; `[MOD]` G6 | `gd` + `spec` |
| Training tag | Same rules, no pool; a Training loss costs a point instead. | **Coach mode**: first tag round shows a 20 s tutorial overlay (how to pass, what the dial means, that passing costs the receiver a point), then never again. | Training's job is to teach the rule that kills people. `[MOD]` G29, G30 | `gd` |

### 3.3 Points, checkpoints, coins, prize pool

| Area | Current | Proposed | Why | Cost |
|---|---|---|---|---|
| Points | Start 15, cap 15, +3 checkpoint, −1 mistake, 2.2 s penalty grace, protections 2.0/0.9/0.2 s. | Keep 15/+3/−1. **Adaptive grace**: 2.2 s normally, **3.2 s while at ≤3 points**. Merge the protections into one window of ≤2.0 s (no stacking), and print one reason line per penalty. | The endowment pillar says the last points must be expensive to take; stacked protection plus instant re-penalty is both too safe and too cruel in the same code path. `[STRONG]` P8, P12 | `spec` + `cpp` |
| Penalty telegraph | HUD penalty flash. | Every penalty prints **cause + loss** in the feed ("LAVA · −1 · 11 LEFT") and the vignette colour is hazard-coded. The player must never lose a point without knowing the rule's name. | Perceived fairness is procedural, not statistical. `[STRONG]` P21 | `gd` |
| Checkpoints | `clamp(ceil(alive × 0.09), 2, 10)`, 32 s lifetime, respawn 12/18 s + rand(0,4), 1.0 s lock. | Keep, add **STAKE SITE** checkpoints (announced, 2× point value at +3 but with a 4 s longer respawn) as the Act I objective, and a brief `+3` arc line from the checkpoint to the player. | Value needs a target; a checkpoint race is the cheapest fun in the game. `[MOD]` G1 | `gd` + `data` |
| Coins | Groups 3–5, 18% five-value, respawn 4–9 s, combo ×1–×5 window 4.0 s, magnet r9/v14. | Keep values; add a **coin value tag on the model** (x1/x5 readable at 20 m) and let combos print to the feed at ×3 and ×5. | A five-value coin that looks identical to a one-value coin wastes the best surprise in the economy. `[STRONG]` P13; `[MOD]` G25 | `gd` |
| Prize pool | 100-Bell stake per elimination + the eliminated player's collected Bells; shown as a fake `(match_count − alive) × 100`; host-only truth. | Keep the rule exactly (it is the show's rule). Fix the display to the **real host-authoritative pool**, sync it (§3.7), and make the elimination receipt explicit: "YOUR 342 BELLS ARE IN THE BANK." Add **accolade payouts** from a separate channel: MOST BELLS COLLECTED, MOST TAGGED, LONGEST SURVIVAL — 250/150/150 Bells. | Keeps winner-takes-all spectacle while removing the double-loss dead end (D3). Peak-end memory is repaired by the receipt plus the accolade. `[STRONG]` P6, P9; `[CANON]` S2 | `snap` + `spec` |
| Loser value | Non-winners forfeit match Bells; keep XP/RP/missions. | Keep forfeiture. Add: Bells display "PAID INTO THE BANK" not "LOST"; the results screen leads with the highlight, then placement, then bank; a defeated player still banks accolade Bells and a highlight card. | Same rule, different final screen — the cheapest retention change in the plan. `[STRONG]` P7; `[MOD]` G12 | `gd` |
| VIP BOX (spectator stake) | None; eliminated players can only watch. | Eliminated players get a **VIP BOX**: bet **Chalk Tokens** (non-purchasable, cosmetic-only, replaced each match) on the winner; correct bet pays cosmetic tokens and a "VIP" badge line in the results. No real money, no Bell wagering, visible odds-free "who do you like" framing. | Directly ports the show's VIP stands into spectator retention, with the gambling surface explicitly removed for a teen audience. `[CANON]` S7; `[MOD]` G24 | `gd` |

### 3.4 Powers, combat, movement

| Area | Current | Proposed | Why | Cost |
|---|---|---|---|---|
| Powers | Six: Dash 7 s, Pogo 9 s, Bubble 16 s/2.5 s, Magnet 18 s/5 s/r9, Stomp 14 s/r4.5/f13, Sneak 20 s/3 s/+20%; unlock L1/1/3/5/8/12; −8%/level. | Keep all six and their numbers. Add **loadout presets** in the lobby ("RUSHER", "CAMPER", "TRICKSTER") that pre-pick 2 powers, and one-line counterplay text on each power card. | The empower system is good and under-explained; presets give autonomy without a menu tax. `[STRONG]` P1 | `gd` + `data` |
| Combat | cd 0.55/0.65 s, windup 0.12/0.20 s, 2.8× reach, cone dot ≥0.45, force 10, cap 22, impact cd 0.8 s, stun 0.35 s. | Keep feel. Add **hit-stop 60 ms** on a landed tag and a distinct ring-out sound; on-screen "TAGGED MICA" name card for the tagger. | Juice is cheap and it is what players describe as "feels good". `[STRONG]` P15, P17; `[MOD]` P16 | `cpp` + `gd` |
| Movement | Run 7.2, giant ×0.62, IT ×1.08, sneak ×1.2, coyote 0.12 s, jump buffer 0.14 s, mantle vy 6.2, curb 0.38, ice 5.5/3.0. | Keep. Expose **assist toggles** in settings: auto-aim (documented rule: cone snap, never through walls), autofire, and left/right thumb-stick swap. | Mobile ergonomics is a fairness feature; publishing the auto-aim rule prevents the "bots cheat" reaction. `[MOD]` G20, G26 | `gd` |

### 3.5 Bots and social layer

| Area | Current | Proposed | Why | Cost |
|---|---|---|---|---|
| Bot identity | Names (MICA/JUNO/SKIP…), skill 0.25–0.95, think interval, goal selection, path budget, red-light reaction, separation. No personas. | **Habit packages**: 12 archetypes (SPRINTER, CAMPER, DAREDEVIL, HOARDER, GLUE, LONER, COPYCAT…) that weight existing goals only — no new goals, no stat cheats. Each bot gets a name + one habit line shown in the lobby. | "49 classmates, each with a habit" is content; stat rubber-banding is what players resent. `[STRONG]` P3; `[MOD]` G14, G16, G19, G21 | `spec` + `data` |
| Bot fairness | Invisible. | **Disclose**: lobby line reads "48 classmates + you · 6 with grudges". Never hide bot counts. | Hidden bot ratios cause player fury; disclosure costs nothing. `[MOD]` G17, G18 | `gd` |
| Grudges | None. | **Grudge engine**: a bot remembers who tagged it or stole its checkpoint; for the next 45 s it prefers them as a target and taunts on contact. Displayed as a small rivalry icon after two exchanges. | This is the single cheapest source of retellable stories in a bot lobby. `[STRONG]` P20; `[MOD]` G5, G7 | `spec` |
| Emotes / pings | None. | **Emote wheel (6)** + 4 context pings (WATCH OUT, OVER HERE, NICE, THIS WAY). Ping on a player marks them for 2 s to your team/spectators only. | Communication is the social layer; a ping system is the highest-value social feature per line of code. `[MOD]` G23 | `gd` + `props` |
| Griefing | Not modelled. | Soft limits: no tagging the same victim inside 10 s for reward, emote cooldown 3 s, no emote spam in the feed, and a report button on the results radar. | Anti-griefing protects the teens this game is built for. `[MOD]` G22 | `gd` |

### 3.6 Progression, missions, economy

| Area | Current | Proposed | Why | Cost |
|---|---|---|---|---|
| First session | Missions, boxes and the shop exist; a new player meets menus first. | **First-match contract**: on first launch, go straight into a scripted 90 s Training match whose scripted bells teach freeze/tag/checkpoint in order, then hand out mission slot 1 pre-filled and one free common cosmetic. | Onboarding must happen inside the fun, not before it. `[MOD]` G30; `[STRONG]` P1 (competence) | `gd` |
| Missions | 10 templates, 3 per day, rewards 100–300. | Add **near-miss shaping**: one mission per day is a "one more try" objective ("survive to the last 10 — twice"), and progress is shown on the results screen. Never a mission that pays only for winning. | Missions are the D1/D7 loop; making all three winnable by a mid-skill player is the retention fix. `[STRONG]` P12, P13; `[MOD]` P22 | `data` |
| XP / RP | XP `120 + (L−1)×45`, level reward `60 + L×10`; RP −12…+34 lerp, +18 win, rookie floor. | Keep numbers; add a **visible RP explanation** ("+12 for placement, +6 for tags, −4 for going out early") so progression reads as skill, not luck. | Procedural fairness is perception. `[STRONG]` P21; `[MOD]` G15 | `gd` |
| Boxes | 300/800 Bell boxes with published odds; refunds 40/100/250/600; featured −20%. | Keep; add **duplicate protection = tokens** and surface odds one tap from the box. Show "next 3 duplicates become tokens" before purchase. | Free-to-play goodwill, and it is the kind of claim the plan can defend as non-predatory. `[FOLK]` P22 | `gd` |
| Value of currency | Bells buy cosmetics; forfeiture makes Bells feel punishing. | Rename the loser line to `PAID INTO THE BANK`; add a **permanent** cosmetic-only "Recess Pass" track that pays on matches played, not matches won. | The endowment pillar: the player must keep something after every match. `[STRONG]` P8, P11 | `gd` |
| Training economy | Training collected Bells capped at 30; no pool. | Keep the cap but state it up front in the mode card ("TRAINING PAYS 30 BELLS. THE POOL IS CLOSED."). Add a sandbox toggle to force any single rule for practice. | Removes the "why did I earn nothing" surprise and makes Training a real practice tool. `[CODE]` `src/game/game.gd`, `native/spec/profile_model.gd` | `gd` |

### 3.7 Netcode, integrity, presentation

| Area | Current | Proposed | Why | Cost |
|---|---|---|---|---|
| Prize pool sync | Real pool host-only; HUD fakes it (D4). | Put **prize_pool** in the snapshot header (+4 B); clients render truth. Host remains authoritative for the payout. | Fixes a visible lie and prevents "you were paid a different pot". `[CODE]` `native/spec/snapshot.gd:21-30` | `snap` |
| Coins / combo sync | Coins, combo, stats, match_count unsynced. | Add **coins (u16)** and **combo (u8)** to the per-actor flag block by using the **one free actor flag bit** and packing coins into the existing pad. | Clients currently cannot draw a coin total or trust a combo; both are on the HUD. `[CODE]` `native/spec/snapshot.gd:119` | `snap` |
| Rate budget | Input 30 Hz, snapshot 10 Hz, header 42 B / actor 22 B / checkpoint 7 B, `<1300 B` assert. | Keep 10 Hz; the plan adds ~4 B header + ~2 B/actor = ~140 B at 50 players, inside budget. Re-assert in the headless test. | The bit budget is real; every proposal here is priced. `[CODE]` `tests/gameplay_checks.gd:243` | `snap` |
| Rule bit budget | `Rules.ORDER` u8 → 2 free slots (D8). | Fill the two slots: **POTATO** (revived, already implemented) + **MINGLE** (new). Ship **RELAY** as ACT III structure (not a rule) so it costs no bits. Only extend to u16 if a third rule is later added (+1 B header). | A plan that ignores the mask is not implementable. `[CODE]` `native/spec/snapshot.gd:21-30` | `snap` |
| Protection stacking | 2.0 + 0.9 + 0.2 s stack (D6). | Single merged window ≤2.0 s; the snapshot path may only shorten it, never add to it. | Removes an exploit without subtracting the mercy. `[CODE]` `gameplay.cpp:1911,1959` | `spec` |
| Accessibility | Not specified. | **Hazard tri-coding** (colour + icon + haptic): colourblind-safe red-light signalling, ≤3 flashes/s, a **luminance floor** on DARKNESS (never below ~12% black), text scale, reduce-motion, remappable touch, 48 dp touch targets, subtitle for every announcement. | Non-negotiable for a phone-first game, and cheap if designed with the hazard art rather than retrofitted. `[MOD]` G26, G27, G28, G29; `[STRONG]` P2 | `gd` + `props` |
| Readability at 50 | Entity count is high; no outline priority budget. | **Threat-outline budget**: at most 3 outlined entities at once, prioritised IT → HALL MONITOR → nearest; everyone else gets silhouette colour-dots (bib colour), plus a kill/event feed that is always tap-to-spectate. | A 50-entity phone screen needs a stated policy, not more particles. `[MOD]` G4, G25 | `gd` + `props` |
| Results screen | Placement, rewards, RP change. | Order: **highlight clip → placement → bank receipt → accolades → RP line → rematch CTA**. One button to "watch the winner" (feeds VIP BOX). | The final screen is the only part of the match the player remembers clearly. `[STRONG]` P6, P7 | `gd` |
| Shareability | None. | **Highlight card**: auto-generated 6 s "best moment" (biggest combo, best tag, or the elimination) with bib number, rank and pool figure, share-ready. | Turns 50-player chaos into free social acquisition. `[MOD]` G24, P20 | `gd` |

---

## 4. New mechanic specs

Full rules text, numbers and hooks for every addition. Each spec states its **failure mode** — how it breaks and what the guard is — because a mechanic without a stated failure mode is a wish.

### 4.1 Slot budget (the constraint every spec obeys)

`Rules.ORDER` is serialised as a u8 bitmask (`native/spec/snapshot.gd:21-30`). Six rules occupy it. Two slots remain.

| Slot | Contents | Status |
|---|---|---|
| 0–5 | RED LIGHT, LAVA, GIANT, ICE, DARKNESS (+ one reserved ordering gap) | live |
| 6 | **POTATO** (HOT POTATO, revived) | implemented natively, excluded from `rule_pool` (`src/game/game.gd:649`) and asserted absent (`tests/gameplay_checks.gd:196`) |
| 7 | **MINGLE** | new, ACT II gate |
| — | RELAY, LIGHTS OUT, FINAL BELL, EXIT VOTE | delivered as act structure / mutators / optional mode, **no mask bits** |

Only if a further rule is wanted later: widen the mask to u16, +1 B header, and re-run the `<1300 B` assert.

### 4.2 POTATO — revive HOT POTATO (highest ROI change in the repo)

| Field | Spec |
|---|---|
| Premise | One survivor carries the POTATO. It counts down on their HUD. `pass_potato` hands it to the nearest player in front within 2.5 m. |
| Rules | 12 s fuse. Holder at zero: −2 points and the potato teleports to the current score leader. Passing is free but prints "GOT IT" to the receiver. Holder cannot pass for 0.6 s after receiving (anti-ping-pong), then a 2.5 s no-return window. |
| When | Bell-granted, ACT II onward only, max one at a time, never with LAVA (it already conflicts with ICE; the potato's own conflict list is `[LAVA]`). |
| Balance | −2 is the only double penalty in the game; that is why it is rare and loud. It should read as a spectacle, not a tax. |
| Hooks | `rule_pool` line (`src/game/game.gd:649`), remove/relax `tests/gameplay_checks.gd:196`, keep `native/spec` and `src/game` pool lines in sync (D7), `_update_potato` already bound in `gameplay.cpp`. |
| Failure mode | AI hands never pass → the potato becomes a tax on bots only. Guard: bot pass heuristic rewards passing when a valid target is closer to a hazard than the holder, or when the fuse is under 3 s. |
| Cost | `gd` + `data` + one test change. **No new native code.** |

### 4.3 The RECESS BELL + rule mutators

The current 4th bell silently removes a modifier. Replace it with a conducted, positive beat, and add a **second axis**: mutators that change a *live* rule instead of adding one. Mutators are free of mask bits — they are an index into a data table, carried as 2 B in the header.

**RECESS BELL (every 4th bell).** Always positive: clears the oldest modifier *and* grants one gift, chosen in priority order: (1) `MERCY BELL` — every survivor below 8 points gains +1 (capped at 15); (2) `BELL SHOWER` — 12 five-value coins drop on the arena centre line; (3) `CHECKPOINT FRENZY` — checkpoint count ×2 for 30 s; (4) `GOLD RUSH` — all coins are five-value for 30 s. Announced with a different bell timbre and warm lighting so it is unmistakably good news.

**Mutators (one per bell, 40–60 s, table-driven).**

| Mutator | Applies to | Effect | Evidence |
|---|---|---|---|
| AMBUSH | RED LIGHT, ACT II+ | Red light gives no amber warning; first 3 s of red are lethal only if sprinting. | `[MOD]` G1 |
| RISING TIDE | LAVA | Lava plane rises 3× faster; still never coexists with ICE. | `[CANON]` S1 |
| TITANS | GIANT | 3 giants instead of 1 (three `set_giant` calls, no new state). | `[CODE]` facility already exists |
| BLACKOUT | DARKNESS | All tags count double for 40 s. | `[CANON]` S4 — the lights-out special game |
| DOUBLE BELLS | any | Bell interval halved for 60 s. | `[STRONG]` P4 |
| CROWDED | MINGLE | Required group sizes shift up by one. | `[CANON]` S10 |
| HOT HANDS | TAG | Tagger also steals 1 point, not just the tag. | `[CANON]` S3 |
| STICKY FLOOR | ICE | Knock decay halved; gets up slower. | `[CODE]` |

Failure mode: mutator stacking on top of 3 modifiers overloads a phone screen. Guard: mutators never apply while 3 modifiers are live; the HUD shows at most 3 pills plus one mutator pill, and the mutator pill is always visually different (dashed border, warm colour).

### 4.4 Comeback: HALL MONITOR and HOMEWORK

Anti-snowball without rubber-banding stats — the two ends of the scoreboard each get an objective, expressed as rules the whole lobby can see.

| Mechanic | Spec | Failure mode / guard | Evidence |
|---|---|---|---|
| **HALL MONITOR** | The points leader wears a visible badge (lanyard + overhead icon), drops +25% coins, and tagging them pays +1 point to the tagger (this is the only positive point from a tag). Badge moves the instant the lead changes. | Dog-piling the leader could turn into mobbing; guard: only IT and the nearest 2 players get the bounty, and the badge resets the bounty after one claim per round. | `[CANON]` S3 reveals hunting the strong is the show's own pressure valve; `[MOD]` G11 |
| **HOMEWORK** | A player at ≤3 points gets a private objective valid for one tag round: "survive" (+2 points) or "tag the leader" (+3). One per player per match, no notification to others until completed. | Feels random if the objective is impossible; guard: the objective is always achievable with one action, and the HUD states the clock. | `[STRONG]` P12 (near-miss recovery), P9 |
| **ADAPTIVE GRACE** | Penalty grace 2.2 s → 3.2 s below 4 points. | Could be exploited to tank on purpose; guard: grace applies only to hazard penalties, never to tag penalties. | `[STRONG]` P8; `[MOD]` P12 |
| **MERCY BELL** | See §4.3. | Only fires below 8 points so leaders cannot farm it. | `[STRONG]` P9 |

### 4.5 MINGLE — the exact-size-group rule (new mask slot 7)

| Field | Spec |
|---|---|
| Premise | The bell announces a target group size (2, 3 or 4). Survivors must be inside a room/locked zone in groups of exactly that size when the 20 s music stops. Wrong size or unassigned = −1 point. |
| Rooms | Reuse existing building districts + safe spots as "rooms". A room is valid when the count inside equals the target; the room door draws a green ring when the count is exact, red when wrong, no ring when empty. |
| Numbers | Lead-in 8 s announcement, 20 s to mingle, 5 s final countdown with a heartbeat per second. Sizes drawn from a seeded bag so sizes never repeat back-to-back. Target size +1 during CROWDED. |
| What it adds | The show's most social rule: it forces strangers together, creates betrayal at the door ("no, we're full"), and produces the exact-size panic that maps perfectly onto a schoolyard with buildings. |
| Failure mode | Bots may not coordinate; guard: bots path to the nearest room with an open slot, and a bot already inside never leaves unless the room is over-full. Late joining is allowed only until the lock. If fewer than 2 rooms are reachable per group, the rule is cancelled before it starts (checked at preview time). |
| Hooks | `_activate_rule`/`_deactivate_rule`/`_plan_next_rule` in `native/spec/game.gd` + the shadowing copies in `src/game/game.gd`; one new per-actor u8 (`mingle_room`) via the free flag bit; props: reuse `zone_wall` + `banner` + door ring decal. |
| Cost | `spec` + `data` + `props` + `snap` (1 flag bit) — the most expensive spec in the plan, and the one with the highest ceiling. |

### 4.6 FINAL BELL — the 1v1 court

| Field | Spec |
|---|---|
| Premise | When two survivors remain, the ring collapses onto a chalk-drawn court in the schoolyard (a "squid court" imprint, reused as a decal prop) and the match becomes a 30 s duel. |
| Rules | The court edge is lethal after 2 s outside. Each player keeps their points; first to 0 points, first to leave the court, or lowest points at the 30 s whistle loses. Powers stay live. Tag is suspended — this is a direct duel. |
| Presentation | Camera locks to a 2-shot over-the-shoulder frame; crowd noise (bots on the court edge, spectating models), bib numbers burned in, one-line "LAST BELL" card. |
| Why | The final two are the only moment the whole lobby watches. A structured duel converts 50 players' investment into one peak — the peak-end pillar applied to the finale. |
| Failure mode | Stalemate if both players refuse to fight; guard: the court shrinks 1.5 m every 5 s and points drain 1 per 8 s once the court is at minimum size. |
| Cost | `spec` + `props` (decal + crowd). Uses the existing ring and points systems. |

### 4.7 LIGHTS OUT (night phase) and BLACKOUT

| Field | Spec |
|---|---|
| Premise | Port of the show's dormitory lights-out: for 25 s, the arena goes dark, all sound drops to a low hum, and **tags are worth double** while IT glows. |
| Numbers | Triggered once, mid-ACT II or ACT III, never within 40 s of a MINGLE. IT glow radius 12 m, faint. Luminance floor 12% so the arena is always navigable (accessibility guard). |
| Why | It is the only rule in the show that turns the players themselves into the hazard, and DARKNESS already exists as a modifier — this is a mutator with a story, not new tech. |
| Failure mode | Dark + LAVA + GIANT is unplayable on a phone; guard: LIGHTS OUT refuses to coexist with LAVA, and it counts as one of the three modifier slots. |
| Cost | `data` + `gd` (mutator) + one luminosity clamp in `props`. |

### 4.8 RELAY — the six-legged pentathlon as ACT III structure

| Field | Spec |
|---|---|
| Premise | In ACT III, survivors form temporary **squads of 4** by proximity (or by the last MINGLE grouping). Each squad gets one shared timer and a chain of 4 checkpoints; the chain is only credited when all four members have touched each link in order. A squad that fails the shared timer before the ACT III midpoint loses 1 point each. |
| Why | It ports the show's pentathlon — a team rule inside an individual elimination match — and creates the only cooperative moment in the game, which is what makes betrayals in ACT III feel like betrayals. |
| Numbers | Chain links: 4. Shared timer: 75 s (Survival), 45 s (Quick). Squad timer HUD shows the slowest member by name — this is the social hook. |
| Failure mode | A squad with a dominant player carries 3 others; guard: the chain requires all four touches, and a dead/missing member removes that link's point requirement after 10 s so the squad is not hostage. |
| Cost | `spec` + `gd`. No mask bit (act structure, §4.1). Needs a squad id per actor (reuse the MINGLE room field, already proposed). |

### 4.9 GHOST TASKS — spectating with agency

| Field | Spec |
|---|---|
| Premise | Eliminated players become ghosts: free-fly, no collision, and **one** utility they can spend: a 4 s tag-spot (**GHOST CHALK**) that highlights one living IT to everyone, once per match, on a 90 s cooldown if multiple ghosts exist. Plus emotes into the living world at 30% opacity. |
| Why | The single most common failure in party royales is that eliminated players leave. Ghost utility gives the loser a reason to stay, and it converts dead players into a broadcast layer. |
| Failure mode | Ghosts griefing their killer; guard: GHOST CHALK has one use, reveals IT (never the victim), and ghosts cannot vote in any mode. |
| Evidence | `[MOD]` G6 (dead-player utility), G24 |
| Cost | `gd` + `snap` (ghost state already implied) |

### 4.10 VIP BOX detail (spectator stakes without gambling)

| Field | Spec |
|---|---|
| Premise | On elimination, the player enters the VIP BOX: a stadium-seat camera, a leaderboard of survivors, and three Chalk Tokens to place on "who's winning". |
| Rules | Tokens are **replaced every match**, cannot be bought, cannot be converted to Bells or cosmetics that have Bell value; the payout is a badge line, a seat colour and a highlight card. No odds are shown, no wagering loops, no purchase path exists in code. |
| Why | It ports the show's VIP gallery and repairs the spectator's stake — the emotional fix for D3 — while staying strictly non-gambling for a teen audience. |
| Cost | `gd` |

### 4.11 EXIT VOTE — optional social mode, off by default

| Field | Spec |
|---|---|
| Premise | In private LAN lobbies only, ACT II can include a **vote to end class early**: majority "STOP" splits the pooled bank per surviving head, weighted by points; majority "GO" continues. |
| Why | This is the show's most famous rule and it is genuinely great at a LAN party — but in a random 50-player lobby with bots it converts a 10-minute match into a 2-minute one, and it rewards quitting. Hence: opt-in, host-only, never in Quick/Survival defaults, never in Training. |
| Numbers | Vote window 8 s, abstention counts as GO, needs 60% to stop, can fire at most twice per match. |
| Failure mode | A coalition of low-score players ends the match to deny the leader; guard: the split pays per-point so the leader still takes the largest single share, and the host can disable the mode in the lobby. |
| Evidence | `[CANON]` S3, S9; `[STRONG]` P1 (autonomy) |
| Cost | `gd` + `snap` (vote state) |

---

## 5. Sequencing

Ordered so every phase ends in a verifiable state, cheap wins land first, and the one expensive native rule (MINGLE) comes after the plumbing it needs. Run the headless suite after each phase:
`godot --headless --path . -s res://tests/run_headless.gd`

**P0 — Hygiene and the free wins (`gd`+`data`, half a session).**
Sync the two `rule_pool` definitions and revive POTATO (§4.2); remove the POTATO-absence assertion; merge the three protection windows into one ≤2.0 s window; put `prize_pool` in the snapshot header and coins/combo in the per-actor block; replace the faked pot in `native/spec/hud.gd:495`. *Done when:* a LAN client's pot equals the host's pot on every elimination, and POTATO appears in a seeded quick match. *Test:* extend `tests/gameplay_checks.gd` with a pool-parity check and a rule-pool-parity check that reads both source strings.

**P1 — Structure and the conducted bell (`gd`+`data`).**
Three acts with banners; bell cadence 26/20/17/15/12 at 0/100/300/480/600; max 3 modifiers from 300 s; the 4-beat telegraph; RECESS BELL; the mutator table. *Done when:* a headless match logs act transitions at the right balance_times, a mutator never coexists with 3 modifiers, and every 4th bell grants exactly one gift.

**P2 — TAG fairness (`spec`).**
Positional, telegraphed IT selection; IT floor of 2 (3 when alive ≤ 8); anti-farm chain rule; no-tag-back 3.5/4.0 s; visible dial; HALL MONITOR; HOMEWORK; adaptive grace (hazard-only). *Done when:* a scripted 50-bot match never has a survivor untouchable for a whole round, and no player is tagged twice in 10 s for reward.

**P3 — Elimination as a peak (`gd`+`snap`).**
Death cam, cause line, bank receipt, accent payouts (250/150/150 from a separate channel), results screen reorder, highlight card, ghost chalk, VIP BOX. *Done when:* every eliminated player sees a non-zero Bells line on the results screen and a clip plays.

**P4 — New rules and finale (`spec`+`props`+`snap`).**
MINGLE (mask slot 7, room props, `mingle_room` flag), RELAY squads in ACT III, FINAL BELL court at 2 alive, LIGHTS OUT. *Done when:* a MINGLE round resolves with correct counts for bots and the loser takes exactly −1, and the FINAL BELL court triggers in a 3-player headless match.

**P5 — Readability, accessibility, personas (`gd`+`data`).**
Threat-outline budget, hazard tri-coding, luminance floor, 48 dp targets, reduce-motion, text scale, autofire/auto-aim toggles with a published rule, bot persona packages, grudge engine, emote/ping wheel, lobby bot disclosure, missions/onboarding shaping, telemetry. *Done when:* the a11y checklist passes on a phone at 720p and each bot in a lobby traces to a named archetype in the log.

**Implementation recipes (evidence from W6).**

| To add… | Touch exactly | Trap |
|---|---|---|
| a bell rule | `native/spec/game.gd` (`_activate_rule`, `_deactivate_rule`, `_plan_next_rule`, `_update_rules`) **and** the shadowing copies in `src/game/game.gd`; one `Rules.ORDER` slot; a `RULES` entry; if it needs world props, `props` + a conflict-list entry | editing only one of the two files (that is D1/D7) |
| a power | `src/data/powers.gd` entry + icon + `native/spec/power_system.gd` effect branch + unlock level | unlock balance is asserted by tests; a power with no counterplay text fails the UX bar |
| a mission | `src/data/missions.gd` template + a progress hook in `profile_model.apply_match` | rewards are read by both GDScript and native; keep them data-only |
| an arena | a map script returning `map_info` keys + `checkpoint_spots`/`spawn_spots` + nav bake; add to `src/data/arenas.gd` | nav bake must include any new climbable refuge, or MINGLE rooms will be unreachable |
| a snapshot field | `native/spec/snapshot.gd` pack/apply + the flag bit + the header layout, then the `<1300 B` assert | the mask is u8 and 7 of 8 actor flag bits are used (§4.1) |

---

## 6. Telemetry and success criteria

Instrument these, because every claim above is currently unmeasurable.

| Metric | Why it matters | Target |
|---|---|---|
| Time-of-death histogram | Locates the death valley and whether P1 moved it | no single 30 s bucket > 12% of deaths |
| Passive % in first 100 s (no coin/checkpoint/no tag) | D2's direct measure | < 25% of players per match |
| Bell-to-quit rate | Tells whether a modifier is hated | no rule > 1.5% above baseline |
| Spectate duration after elimination | The core retention proxy for D3 | median > 45 s (from ~0 today) |
| VIP BOX participation | Whether the stakes fix works | > 40% of eliminated players place a token |
| Average IT hold time | Whether IT feels like a role | 6–14 s; < 5 s means an unfair pass farm |
| Match length by mode | Whether 10 minutes is right on mobile | Survival median 8–11 min, < 4% of abandons before 3 min |
| D1/D7 return after a loss | The only metric that proves the loser-value fix | D1 after a top-10 loss within 20% of D1 after a win |
| Accolade payout rate | Ensures every match pays someone | > 60% of matches pay ≥ 1 accolade |

Fail-rules for the plan itself: if spectate duration does not improve after P3, VIP BOX and ghost chalk are cut and the effort moves to persona/bot story content. If bell-to-quit spikes on any rule, that rule is pulled from the pool before any other change ships.

---

## 7. Risk register

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| **Dual-source drift** (D7) ships another D1 | High | High | P0 adds a headless check that asserts the rule pool in `native/spec/game.gd` and `src/game/game.gd` match, and that no GDScript in `src/game` shadows a compiled native method without a named reason test. |
| Codegen regeneration breaks a hand-written fast path | Medium | High | `tools/native_codegen.py` output is diffed in the same commit; `simulation_fast.cpp`, `bot_fast.cpp`, `navigation_fast.cpp` are hand-written and reviewed whenever a `spec` class shape changes. |
| Snapshot budget exceeded by new fields | Medium | Medium | Everything is priced in §3.7 (+4 B header, ~2 B/actor); the `<1300 B` assert (`tests/gameplay_checks.gd:243`) is the gate, and the mask only widens if a third rule is truly added. |
| Determinism broken by new RNG (mutators, hazard rain, MINGLE sizes) | Medium | High | All new randomness draws from the existing seeded `rng` off `match_seed`; a headless replay check asserts two runs of the same seed agree on death order. |
| Mobile perf: MINGLE rooms + outlines + personas add draw calls | Medium | High | MultiMesh for outlines, a hard cap of 3 outlined entities, no per-frame allocation in the fast path, and a 720p phone budget check in P5. |
| MINGLE is unfun with bots (they cluster wrong, rule reads as noise) | Medium | Medium | It ships behind a single-rule sandbox toggle in Training first; the cancel-before-start guard (§4.5) removes it from the pool if a lobby cannot support it. |
| Vote mode ends matches early and flattens the arc | Medium | Low | Off by default, LAN-lobby only, 60% threshold, max twice, point-weighted split. |
| Bot personas read as mockery of classmates | Low | Medium | Archetypes are behaviour-named (SPRINTER/CAMPER), never trait-named; no real names, no personality slurs, one line of flavour per bot. |
| Scope: phases P1–P5 are large | High | Medium | Phases are independently shippable; P0+P1 alone fix the dead opening and the offline content, and P3 alone fixes the retention leak. |

## 8. Evidence ledger

URLs were captured in full where the worker output showed them. Entries marked *(domain)* were truncated in the worker report and must be re-resolved before being quoted externally.

**Games and social design.** G1 PUBG zone pacing — `https://pubg.com/news/10280` · G4 Fall Guys design — `https://en.wikipedia.org/wiki/Fall_Guys` *(domain)* · G5 Crab Game — `https://en.wikipedia.org/wiki/Crab_Game` *(domain)* · G6 Among Us voting/ghost — `amongus.fandom.com` · G7 Lethal Company — Steam/design coverage *(domain)* · G11 Mario runaway-leader — `oakleafgames.com` *(domain)* · G12 art of losing — `redharegames.com` *(domain)* · G13 Smash sudden death — `mariowiki` *(domain)* · G14 Riot bot AI tiers — `https://www.leagueoflegends.com/en-us/news/dev/dev-new-bot-ai-oh-my-coming-14-6/` · G15 Lichess skill matchmaking — `https://www.eurekalert.org/news-releases/1130401` · G16 handicapping study — `https://rke.abertay.ac.uk/files/102995841/Gordon_TowardsHandicappingForOnlineCompetitive_Published_2026.pdf` · G17 Fortnite hidden bots — `vice.com` *(domain)* · G18 LoL bot perception — `researchgate` *(domain)* · G19 CHI bot social actors — `dl.acm.org` *(domain)* · G20 War Robots auto-aim — `gamedeveloper.com` *(domain)* · G21 human-like bots more fun — `ro.ecu.edu.au` *(domain)* · G22 griefing and wellbeing — `sciencedirect` *(domain)* · G23 Apex ping system — `pcgamer.com` *(domain)* · G24 spectator UI — Chalmers thesis *(domain)* · G25 event feed / directed attention — `washington.edu` *(domain)* · G26 Android 48 dp targets — `developer.android.com` · G27 WCAG 2.3.1 flashes — `w3.org` · G28 colour universal design — `jfly.org` *(domain)* · G29 game accessibility guidelines — `gameaccessibilityguidelines.com` · G30 first-session length — `gamedeveloper.com` *(domain)*.

**Psychology.** P1 SDT and games — `https://doi.org/10.1007/s11031-006-9051-8` · P2 PENS — `https://selfdeterminationtheory.org/player-experience-of-needs-satisfaction-pens/` · P3 need frustration — `https://selfdeterminationtheory.org/wp-content/uploads/2024/01/2023_BallouDeterding_IJustWanted.pdf` · P4 Flow in games (Chen) — `https://www.jenovachen.com/flowingames/Flow_in_games_final.pdf` · P5 skill–challenge flow — `https://pmc.ncbi.nlm.nih.gov/articles/PMC8943660` · P6 peak–end rule — Wikipedia *(domain)* · P7 peak–end meta-analysis — journal coverage *(domain)* · P8 loss aversion — `thedecisionlab.com` *(domain)* · P9 endowment effect — `tinbergen.nl` *(domain)* · P10 endowment in games — ACM `3410404.3414250` *(domain)* · P11 sunk cost — `thedecisionlab.com` *(domain)* · P12 near-miss persistence — `PMC7214505` · P13 variable-ratio reinforcement — `frontiersin.org` *(domain)* · P15 juice — `semanticscholar.org` *(domain)* · P16 juice caveats — MIT `dkao` *(domain)* · P17 game feel — Wikipedia *(domain)* · P20 emotional contagion — `wharton.upenn.edu` *(domain)* · P21 procedural fairness — CHI PLAY *(domain)* · P22 retention benchmarks — `appagent.com` *(domain)*.

**Squid Game canon.** S1 games explained — `https://www.netflix.com/tudum/articles/squid-game-games-explained` · S2 prize per death, max pot — `https://en.wikipedia.org/wiki/Squid_Game` · S3 exit-vote clause 3 — `https://squid-game.fandom.com/wiki/Hell` · S4 lights-out special game — `https://en.wikipedia.org/wiki/Squid_Game_season_1` · S7 Front Man VIP stands — `squid-game.fandom.com` *(domain)* · S9 S2 vote tally — `dexerto.com` *(domain)* · S10 Mingle rules — `capitalfm.com` *(domain)* · S24 Hide and Seek seeker quota — `actionpedia` *(domain)*. Season 3 games (Six-Legged Pentathlon, Mingle, Sky Squid Game), The Challenge (prize share, allegiance chain, contract no-sharing) and Unleashed (party modes, ring-out, power-ups) were mined from Netflix Tudum, Dexerto, Screen Rant, Radio Times, The Wrap and Kit Yates' challenge-maths piece; full links were truncated in worker output and are listed by title, not invented.

## 9. Open questions, gaps, and deliberate cuts

**Gaps in the research that a human should close.** W1's "why it works psychologically" cells are interpretation, not sourced claims, and its `websearch` integration returned zero results so discovery ran through DuckDuckGo HTML — treat the games column as a lead list, not a citation set. No official animated Squid Game spin-off exists; that branch of the brief is empty rather than answered. The three `[FOLK]` psychology principles (rubber-banding, pity guards, leaderboard folklore) are marked and no proposal depends on them.

**Deliberate cuts.** No real-money store, no purchasable tokens, no Bell wagering, no loot-box odds change. No bigger lobbies (50 already stresses the snapshot budget). No third new bell rule (mask is full at 8 slots). No ranked mode while IT selection and rewards are being rewritten — ranked before P2/P0 would bake unfairness into a ladder.

**Two things worth deciding before implementation.** (1) Whether MINGLE or RELAY is the flagship: MINGLE is the show's most social rule but the most expensive to build; RELAY is cheaper and gives ACT III its cooperative beat. (2) Whether Survival stays at 10 minutes: the research on mobile session length and the 11-hour-proof churn evidence both point shorter, but the 3-act arc needs room — a 7-minute Survival with the same act ratios is my recommendation, and it is a one-line data change if P1 lands first.

*End of plan.*
