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
3. Accept the **organise your UI?** prompt (or run `/lui setup` any time). Chat is organised right away.
4. A second popup holds the **LiteUI layout** string, already selected. Do the one paste Blizzard requires:
   **Ctrl+C → Esc → Edit Mode → Layout dropdown → Import → Ctrl+V → name it `LiteUI` → Import → Save**, then `/reload`.

   *Why a paste?* Blizzard owns Edit Mode layouts. A layout saved directly by an addon gets overwritten by Edit Mode's own copy, and touching Edit Mode's internals would taint your action bars. Importing is Blizzard's own path, so the layout persists like one you made yourself.

`LiteUI_Forever.toc` targets interface **16001**. `LiteUI.toc` is an identical fallback for clients that ignore the TOC suffix. If a patch bumps the interface number, update `## Interface:` in both files.

## Commands
```
/lui setup               organise everything: bars, frames, meters + chat tabs (asks first)
/lui bars                bars/frames only: shows the Edit Mode import string (same as /lui layout)
/lui threat              show/hide a sample threat window to check placement
/lui chat                reset chat to the LiteUI tabs
/lui status              module states
/lui toggle <module>     actionbars | units | auras | tooltip | chat | minimap | declutter | movers | meters | threat | fade | xpbars | cvars   (then /reload)
/lui cvars               apply the settings preset
/lui layout              create + activate the "LiteUI" Edit Mode layout
/lui movers save on|off  keep dragged window positions across sessions (default: session only)
/lui movers reset        forget dragged positions
/lui mem                 memory use
/lui errors              anything that failed to style (send this if something looks off)
/lui inspect             name of the frame under the mouse (for bug reports)
/lui dump <Frame|editmode>  save a frame's / the layout's structure to SavedVariables/LiteUI.lua (for bug reports)
/lui reset               restore defaults (then /reload)
```

## Modules
- **actionbars**: flat button borders, cropped icons, small outlined hotkeys, macro names hidden, end caps removed.
- **units**: flat health and power bars on player, target, focus, ToT, pet and party, class-colored health, flat cast bars with a border, flat compact party/raid frames.
- **auras**: cropped buff and debuff icons, a thin dispel-colored debuff outline, outlined timers.
- **tooltip**: flat dark tooltip, class-colored name, a thin flat health bar under the tooltip.
- **chat**: hides the chat button rail, menu, channel and voice buttons and the edge art; flat edit box; arrow keys move the cursor without Alt.
- **minimap**: square map with a 1px border and no backdrop box. Zone text and clock sit inside the map edges, there's mouse-wheel zoom, and the round art and zoom buttons are hidden. Addon minimap buttons stay invisible until you hover the map. `GetMinimapShape()` returns "SQUARE" so minimap-button addons place their buttons correctly.
- **meters**: the built-in damage meter gets the same flat look as everything else (border, flat bars, one font). It also catches meter windows created after login.
- **threat**: Forever's meter has no threat mode, so LiteUI adds a small threat window. It sits directly above the damage meter at the same width and style, and shows the top 5 on your target: class colored, tank marked with `>`, your own name in white. It's event-driven (at most 4 updates a second) and only visible with an attackable target while you're in combat or in a group.
- **declutter**: hides the key ring.
- **fade**: the micro menu and bag buttons are invisible until you mouse over them. They stay visible while your backpack is open, and keybinds work as normal. Only alpha changes, so it is safe in combat.
- **xpbars**: XP and reputation become thin (6 px) flat bars matching bar 1's width, keeping Blizzard's colors. Text appears on hover.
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

## Setup (`/lui setup`)
**Frames**: an account-wide Edit Mode layout named **LiteUI**, built from your current layout and made active.

| Frame | Position |
|---|---|
| Action bars 1–3 | stacked 3 × 12 at bottom center; empty slots hidden; bar art and page arrows off |
| Action bars 4–5 | vertical, side by side at the right edge |
| Action bar 6 | 4th row of the stack, above bar 3 |
| Action bars 7–8 | where they were, with empty slots hidden |
| Stance (druid forms) | centered just above the bar stack |
| Pet bar | to the left of the stance bar |
| XP / reputation | thin flat bars directly under bar 1 (XP bottom, rep above); text on hover |
| Micro menu + bags | compact row in the bottom-right corner, **invisible until you hover it** |
| Cooldown Manager | above the bars (Essential, then Utility) |
| Cast bar | above the cooldowns |
| Swing timer (built-in) | main hand / off hand / ranged stacked just above the cast bar |
| Buffs / debuffs | a block left of the minimap: buffs on top, debuffs under them |
| Quest tracker | under the minimap and Questie tracker line |
| Player / target | either side of the cast bar; focus above target |
| Chat | bottom left, 400 × 190 |
| Damage meter | bottom right, above the micro/bag row, left of bars 4–5 (extra meter windows stack above at the same size) |
| Threat (LiteUI) | directly above the damage meter at its width |

Anything this client doesn't expose is left where it was. You can fine-tune afterwards in Edit Mode; Blizzard stores the layout. Setup also turns off the *Always Show Action Bars* setting, so bars without abilities don't show empty slot grids.

**Chat**: runs Blizzard's *Reset Chat Windows*, then builds these tabs:

| Tab | Shows |
|---|---|
| General | normal chat, whispers and guild; loot/XP spam and Trade/LFG removed |
| Combat Log | Blizzard's combat log |
| Whispers | whispers and Battle.net whispers |
| Guild | guild, officer, guild achievements |
| Trade | Trade and LookingForGroup channels |
| Loot | loot, money, currency, skill-ups, XP, reputation |

Resetting removes custom tabs, so re-add any you need (e.g. an RP tab) afterwards.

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
