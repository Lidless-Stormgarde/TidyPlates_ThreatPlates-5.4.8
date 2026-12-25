# Tidy Plates: Threat Plates 5.4.8

Threat reactive nameplates for Mists of Pandaria 5.4.8, made for the **Stormgarde** private server. (The WotLK 3.3.5a version lives at [Lidless-Grimfall](https://github.com/Lidless-Grimfall/TidyPlates_ThreatPlates-3.3.5a-Remastered_Grimfall).)

Everything that is needed is in this repository:

| Folder | What it is |
| --- | --- |
| `TidyPlates` | The nameplate engine (6.14.Beta2). **Required.** |
| `TidyPlatesWidgets` | Widget library of the engine. **Required.** |
| `TidyPlates_ThreatPlates` | Threat Plates, the addon itself. |

## Installation

1. Copy **all three** folders into `Interface\AddOns\`. If you already have `TidyPlates` and `TidyPlatesWidgets`, replace them with the ones from here.
2. Restart the game (a `/reload` is not enough for new files).
3. Make sure all three are **enabled** in the AddOns list. Threat Plates becomes the Tidy Plates theme automatically.
4. Type `/tptp` for the options. The **Help** tab explains the warnings and the settings.

The other Tidy Plates folders (`TidyPlatesHub`, `TidyPlates_Graphite`, `TidyPlates_Grey`, `TidyPlates_Neon`, `TidyPlates_Quatre`) are not needed. The current Threat Plates for the official Classic clients does not work on this client.

## Features

### Role
Threat warnings follow your role:

| Role | Warning on the nameplate |
| --- | --- |
| **Tank** | Mobs **not attacking you** turn red, get bigger and get a glowing frame. Mobs on another known tank are not a warning. |
| **DPS** / **Healer** | Normal while your threat is low; **orange** and slightly bigger when it gets high; **red, big and glowing** when the mob attacks you. |

The role is **automatic** by default: it follows your specialization (DPS below level 10). You can also pick one by hand: Role tab, minimap button or chat command.

### On enemy nameplates
- **Who is the mob attacking**: a line like `> Gorbak [T]`, with the role of the player: `[T]` tank (green), `[D]` DPS (orange), `[H]` healer (red). Group members with this addon share their role automatically.
- **Your DoTs / debuffs** with the time left, plus **crowd control from anyone**, marked with a glow.
- **Threat %** above the health bar for your target, mouseover and focus.
- **Quest mobs**: a yellow **!** with your progress (3/10). Kill objectives come from the quest log; if the objective is not called after the mob (*Attitudes Adjusted: 2/8*), the mob comes from the quest text ("...of 8 Defiant Trolls") or from its tooltip. Mobs that drop quest items come from the quest text, from the name of the item (*Wildmane Cat Pelt*: Wildmane Cat), from the mob's tooltip or from loot. A mark guessed from the item name is confirmed or removed by the mob's tooltip.
- **Castbars** on every enemy nameplate (can be limited to your target).
- **Enemy healers**, **dispellable buff arrow**, and optional **execute line** and **cast highlight**.
- **Class colors** for enemy players.

### On friendly nameplates
- Players in their class color, or in one color. The game does not tell the class of friendly players on the nameplate, so it is learned when you target, mouse over or group with them; until then they are light blue.
- **Mark bots**: friendly "players" with a text in their name (`(*)` by default, as on Stormgarde) get their own color, dark blue by default. Works while friendly class colors are off.
- **Friendly NPCs** sit a bit lower, so the nameplate does not cover the game's **?** and **!** over quest givers. Adjustable.
- **Service icons** and titles (flight master, innkeeper, trainer, vendor...), learned on the first mouseover.
- Optional: your HoTs and short buffs, and crowd control on group members.
- Name only mode for players and / or NPCs.

### Speech bubbles
The bubbles of say, yell and party are drawn above the nameplates, so the text can be read in a crowd. They stay below the windows.

### Class colors
`/tptp` → Nameplate Settings → **Class Colors** shows which color is which class, and every color can be changed.

### Nameplate keys
Remembered per character, changeable in Key Bindings → Threat Plates. They are assigned once per character; a key that was used for something else is reported in chat.

| Key | Toggles |
| --- | --- |
| V | enemy nameplates |
| Shift+V | friendly players |
| Alt+V | friendly NPCs |
| Ctrl+V | everything off / on |

### Minimap button
Shows your role. Left click: DPS, middle click: Tank, right click: Healer, Alt+left click: automatic, Alt+right click: options, drag: move it.

## Chat commands

| Command | Action |
| --- | --- |
| `/tptp` | Open the options |
| `/tptprole auto\|tank\|dps\|heal` | Set your role (no argument: show the current role) |
| `/tptptank`, `/tptpdps`, `/tptpheal` | Set your role |
| `/tptptoggle` | Switch between Tank and DPS |
| `/tptpol` | Toggle overlapping nameplates |
| `/tptpquest` | Why does the target have (or not have) a quest mark |
| `/tptpverbose` | Chat messages of the addon on / off |
| `/tptpdebug` | Threat data of your target's nameplate (for bug reports) |

## Limits of the 5.4.8 client

- A mob's target is known only for mobs targeted by you or a group member (or your focus / mouseover).
- On mobs you are not targeting, the time left of a DoT is shown only if that spell was already seen on one of your targets since login or `/reload`.
- When a nameplate is moved, its clickable area stays at the game's place.

## Changes to the included Tidy Plates

Only one line: a leftover debug message in `TidyPlatesCore.lua` that filled the chat in combat is switched off. `TidyPlatesWidgets` is unchanged.

## Tested

Played on Stormgarde with a low level character. Group, dungeon, raid and battleground features were ported from the 3.3.5a version and tested in simulation only; reports are welcome.

## Credits

- **Tidy Plates**: Binbwen and Friends
- **Threat Plates**: original author **Suicidal Katt** ([WoWInterface](https://www.wowinterface.com/portal.php?&id=593)); the 3.3.5a edition this one is based on was backported by **Kader**
- Grimfall and Stormgarde editions: **Lidless**

## Feedback

Bugs, ideas and questions: please open an **issue** in this repository.
