# Settlement and battles game (working title)

A top-down 3D settlement builder with squad battles and a 4-player PvP "Blitz" mode, made with Godot 4 and GDScript.

## How to run

Open this folder in Godot 4 and press **F5** (Play). The game starts in `scenes/Main.tscn`.

## Folder layout

| Folder    | What goes here |
|-----------|----------------|
| `logic/`  | Game rules: economy, building, combat, and the game state. Plain GDScript with no visuals, so it can be tested on its own. |
| `data/`   | Definitions of units, buildings and resources, saved as Godot Resource files (`.tres`). Change a number here instead of in code. |
| `scenes/` | Godot scenes (`.tscn`) for everything you see in the 3D world. `Main.tscn` is the starting scene. |
| `ui/`     | Menus, buttons, the HUD and other on-screen interface. |
| `tests/`  | Automated tests that check the game logic works correctly. |

The `.gitkeep` files only make sure git keeps empty folders. They can be deleted once a folder has real files in it.
