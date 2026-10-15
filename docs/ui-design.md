# Last Bell UI

The interface keeps the established home control stack, live character preview, shop and locker grids, corner HUD, and two-column results. Rich purple panels, warm white text, gold primary actions and colored gameplay icons match the outlined schoolyard. Smaller text has no automatic thick outline. Ordinary leaderboard rows have no accent border; the player's row is highlighted and pinned below the scroll area.

The ranks screen gives player names more width and separates the offline bot league from rank tiers. Friends has distinct join and host cards, with optional network settings. Results keep replay available while rewards animate, hide the shared wallet bar, and distinguish a continuing match from final standings. Pause scrolls its rule recap when many rules are active.

Touch controls use the same gameplay actions as keyboard input:

| Position | Action | Diameter at 720 logical pixels high |
|---|---|---:|
| Bottom right, largest | Attack, push, knockback and tag | 132 |
| Above attack | Normal jump | 96 |
| Upper left of attack | First equipped power, Dash by default | 88 |
| Lower left of attack | Second equipped power, Big Jump by default | 88 |

The positions scale with the viewport and respect horizontal safe areas. Changing the equipped powers in Locker keeps those slots functional. Big Jump is the display name of the existing `pogo` power; save IDs, cooldowns and gameplay remain compatible.

Shared helper logic and HUD/touch implementations live in `native/spec`. `src/ui/ui_kit.gd` mirrors palette constants used by live screens. Regenerate with `tools/native_codegen.py` and rebuild both native platforms after changing the native specifications. Do not replace the live adapters wholesale.

Run the full gameplay, touch, LAN and rendered-screen checks with:

```powershell
.\tools\verify_experience.ps1 -Godot 'C:\path\to\Godot.exe' -Visual -Ui
```

The UI fixture runs separately from the editor preview and suppresses profile saves. It captures menus, category/settings tabs, selection details, a six-rule pause, standings, touch gameplay and results at 1280x720 and 1600x740. It records captures and viewport violations under `.audit/ui-redesign/visual`. Screenshot checks supplement the gameplay and input suites; they do not establish phone performance.
