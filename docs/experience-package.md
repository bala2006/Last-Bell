# First experience package

The opening uses the existing cyan checkpoints. During the first 60 seconds,
each player can claim one even at full health and keep a 15 Bell bonus. TAG and
the first 26-second bell remain active. Opening checkpoints refill after three
seconds so the objective remains available to the whole lobby.

IT selection favors players with fewer past assignments, then older exposure,
and uses the match seed to break ties. Transfers count as exposure. A player
cannot lose another TAG point or award another tag bonus within ten seconds of
their last charged tag. IT still transfers and its shared timer never resets.
The return-to-tagger restriction lasts 3.5 seconds.

Players retain collected Bells, placement and tag bonuses. Ten seconds of ranked
play earns ten participation Bells. Each unique elimination adds 100 match-funded
Bells to a separate winner's pool. Training still caps collected rewards at 30.
Every fourth bell lifts a hazard and gives survivors below eight points one point.

The elimination panel offers immediate offline replay, results, and spectating.
Replay settles the result once and reuses the loaded arena. A room host can start
another round after completion without dropping the room. Clients wait for the
host or explicitly leave. Reward animation never locks replay.

## Runtime ownership

Native actor/spec methods own gameplay and transient state. The live game facade
owns start, settlement and replay. Pickups own checkpoint collection; MatchState
keeps the 15-point cap. HUD and results consume authoritative values. No second
experience controller or reward RPC lifecycle is introduced.

The shared snapshot body is encoded once. The network patches a fixed recipient
trailer for each connected human, preserving the same sequence. The common header
adds the prize pool, TAG clock, break and bell count. Before applying a packet,
the parser checks its complete variable tail and recipient. It restores personal
stats and elimination order before notifications or settlement.

| Recipient trailer field | Encoding | Bytes |
|---|---|---:|
| Slot | u8 | 1 |
| Earned Bells | u32, saturated | 4 |
| Tags, power uses, potato passes, red rounds | Four u16, saturated | 8 |
| Combo, combo seconds in tenths | Two u8, saturated | 2 |
| Best combo, survived TAG rounds | Two u16, saturated | 4 |
| Opening claimed, penalty identifier | Two u8 | 2 |

Worst case with 50 actors, 49 eliminations and all ten checkpoint records is
1293 bytes. Snapshots require the new format on both peers.

## Design synthesis

Candidate B was the base for checkpoint eligibility and room replay ownership.
Candidate A supplied exposure-count rotation, reset coverage and the personal
snapshot boundary. The independent judge preferred B and endorsed a shared body
with a patched trailer over either full per-peer encoding or a separate economic
RPC. The trailer keeps final state and earnings in one reliable final packet.
Broad movement prediction replacement and new major rules were deferred to keep
this package focused. Remote jump-hold ownership and client acceleration were
corrected where their existing paths differed.

## Verification

Run `tools/verify_experience.ps1` with the Godot executable path. It runs reward
and gameplay tests, the focused experience checks, touch controls, and a real
two-process LAN session. Test processes suppress profile writes. Visual captures
exercise the opening, warnings, elimination and results on desktop and touch.

Verified on 2026-10-15: Windows and Android native builds passed, along with 26
unit tests, 89 gameplay checks, 29 experience checks, 25 control checks, 16 LAN
checks and eight rendered captures. Existing resource warnings at process exit
also occur in the baseline. Phone installation and device performance were not
part of this verification.
