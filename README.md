# LiteUI

A lightweight, clean UI for **World of Warcraft: Forever**. It restyles and declutters Blizzard's own interface instead of replacing it.

Forever already has Edit Mode, a Damage Meter, the Cooldown Manager and a swing timer. LiteUI duplicates none of them. Layout comes from Edit Mode, nameplates and raid-frame colors come from Blizzard's own settings, and LiteUI only adds the flat look and removes clutter.

## Look
- Flat 1px dark borders and a flat bar texture.
- Class-colored health on unit frames and tooltips.
- Cropped icons on action buttons and auras; debuff borders keep their dispel-type color.
- A square minimap with mouse-wheel zoom; the zoom and world-map buttons are hidden.
- Chat without button rails or edge art, and a flat edit box.
- No gryphons or end caps, and no bag-slot clutter (the backpack button stays).

## Why it's light
| Rule | Effect |
|---|---|
| No libraries, no media files | Blizzard's own font and `WHITE8X8` texture |
| No `OnUpdate` anywhere | No per-frame CPU use |
| `hooksecurefunc` / `HookScript` only | No Blizzard functions replaced, so taint risk stays low |
| One event frame, events unregistered after use | Almost nothing runs when idle |
| Disabled modules never initialise | A toggled-off module costs nothing |
| Skin each frame once (weak tables) | Re-skins are a table lookup |
| No fields written on Blizzard frames | All state lives in LiteUI's own weak tables |
| Settings via CVars | The client does the work after a one-time apply |

The memory target is under 250 KB. Check it with `/lui mem`.

## Install
1. Copy the `LiteUI` folder to `World of Warcraft/_forever_/Interface/AddOns/LiteUI`. The folder name must be `LiteUI`.
2. Start the game and log in. LiteUI offers its recommended settings once (a Yes/No prompt).
3. Optional: run `/lui layout` to create and activate the **LiteUI** Edit Mode layout, then `/reload`.

`LiteUI_Forever.toc` targets interface **16001**. `LiteUI.toc` is an identical fallback for clients that ignore the TOC suffix. If a patch bumps the interface number, update `## Interface:` in both files.

## Commands
```
/lui status              module states
/lui toggle <module>     actionbars | units | auras | tooltip | chat | minimap | declutter | movers | cvars   (then /reload)
/lui cvars               apply the settings preset
/lui layout              create + activate the "LiteUI" Edit Mode layout
/lui layout export       show an import string (Edit Mode > Import) to share the layout
/lui movers save on|off  keep dragged window positions across sessions (default: session only)
/lui movers reset        forget dragged positions
/lui mem                 memory use
/lui reset               restore defaults (then /reload)
```

## Modules
- **actionbars**: flat button borders, cropped icons, small outlined hotkeys, macro names hidden, end caps removed.
- **units**: flat health and power bars on player, target, focus, ToT, pet and party, class-colored health, flat cast bars with a border, flat compact party/raid frames.
- **auras**: cropped buff and debuff icons, a thin dispel-colored debuff outline, outlined timers.
- **tooltip**: flat dark tooltip, class-colored name, a thin flat health bar under the tooltip.
- **chat**: hides the chat button rail, menu, channel and voice buttons and the edge art; flat edit box; arrow keys move the cursor without Alt.
- **minimap**: square mask, 1px border, mouse-wheel zoom, borders and zoom buttons hidden. It provides `GetMinimapShape()` so minimap-button addons place their buttons correctly.
- **declutter**: hides the bag slots and key ring (the backpack button remains).
- **movers**: drag Character, Spellbook, Talents, Quest Log, Merchant, Professions, Auction House, Mail and other windows by their body. Protected windows are never moved in combat.
- **cvars**: a one-time prompt for the settings preset below.

## Settings preset (`/lui cvars`)
| Area | Settings |
|---|---|
| Nameplates | enemies on, friendly off, class colors, 41 yd range, screen-edge insets |
| Raid frames | class colors, pets hidden |
| Camera | max zoom distance, no auto-follow smoothing |
| Combat text | damage on, healing spam off |
| Quality of life | auto loot, instant quest text, auto quest tracking, tutorials off, numeric status text, class-colored chat names |
| Performance | death and glow full-screen effects off, background FPS cap of 30 |

Graphics quality is never changed. CVars this client doesn't have are skipped and counted.

## Edit Mode layout (`/lui layout`)
LiteUI copies your current layout to an account-wide layout named **LiteUI** and makes it active. In that copy:
- Action bars 1–3 are stacked at the bottom center.
- Player and target frames sit low on either side of center, and focus sits above target.
- The cast bar is above the bars.
- The Cooldown Manager (Essential and Utility) is centered above the bars.
- The Damage Meter is at the bottom right.

Any system this client doesn't expose is left where it was. You can fine-tune everything afterwards in Edit Mode, and the layout is stored by Blizzard, not by LiteUI.

## Testing checklist (in game)
- [ ] Turn on `/console scriptErrors 1`, `/reload`: no Lua errors.
- [ ] `/lui mem` reports under 250 KB.
- [ ] Open the spellbook and bags during combat, then leave combat: no "Interface action failed because of an AddOn" message.
- [ ] `/lui layout`, then `/reload`: the LiteUI layout is active in Edit Mode.
- [ ] `/lui toggle chat`, then `/reload`: the default chat look returns.

## Development
```
luacheck .          # 0 warnings expected (.luacheckrc lists every global used)
luac5.1 -p *.lua    # syntax check
```
Forever's API wasn't fully documented when this was written. Every Blizzard frame and function is guarded, and each skin target runs under `pcall` (`/lui debug` prints any failures), so a renamed frame only skips that one tweak.
