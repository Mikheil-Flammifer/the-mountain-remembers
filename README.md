# The Mountain Remembers

A third-person narrative adventure inspired by Georgia, especially Mtskheta-Mtianeti and its mountain landscapes. Xizane's search for Samdzivari is the heart of the project.

**Current build: a small movement prototype.** It provides a playable foundation for movement and camera feedback. The primitive courtyard and character are placeholders; authored animation, interchangeable equipment, dialogue, historical locations, and final art are future milestones.

## Open and play

Use **Godot 4.7.2 standard edition** with GDScript and the **Compatibility** renderer. The starting viewport is 1280 x 720. The prototype uses built-in meshes and materials and has no external plugin or asset dependencies.

On the author's Windows machine:

```powershell
Set-Location "D:\Portfolio\the-mountain-remembers"
git status --short
git pull --ff-only origin main
godot --editor --path . --rendering-method gl_compatibility
```

Close the running game and editor before pulling. If Git refuses because of local changes, preserve them and inspect the message before continuing. Press **F5** in Godot and click inside the game window if the cursor is free.

## Controls

| Input | Action |
|---|---|
| W / A / S / D | Move relative to the camera |
| Hold Shift | Run |
| Space | Jump while grounded |
| Move mouse | Orbit the camera |
| Mouse wheel | Zoom in or out |
| Escape | Release the cursor and stop movement input |
| Left-click in game | Capture the cursor and resume control |
| R | Return to the starting position and reset the camera |

Controls are based on physical key positions. Leaving the game window releases control; click again after returning. Gravity still operates while movement input is released. Falling below the course automatically returns the character to the start.

## What to test locally

1. Walk forward from the spawn and run along the clear central path. Try diagonal movement and quick changes in direction.
2. Walk up and down the central ramp and jump from the raised platform.
3. Try the low obstacles on the right. Higher obstacles intentionally require a different route; this controller does not automatically step up arbitrary ledges.
4. Walk through the doorway on the right and orbit the camera near its walls. The camera should pull inward when obstructed and extend again in open space.
5. Press Escape while moving, then click to resume. Test switching away from the game and returning.
6. Press R, and separately walk off the open edge behind the starting area to test recovery.
7. Report movement feel, camera behavior, and the displayed FPS, including whether you were running inside the editor or an exported build.

The HUD updates its FPS readout every half second. This is a quick diagnostic, not a benchmark of the finished game. No Windows/MX330 performance claim is made from headless checks.

## Code layout

| Path | Responsibility |
|---|---|
| `actors/player/player.tscn` | Reusable player scene with replaceable placeholder visuals |
| `actors/player/player.gd` | Collision-aware walking, running, jumping, turning, and recovery |
| `actors/player/third_person_camera.gd` | Mouse capture, orbit, zoom, and spring-arm setup |
| `scenes/main/main.tscn` | Authored courtyard, ramps, collision, lighting, and player instance |
| `ui/prototype_hud.tscn` | Controls and sampled FPS display |
| `tests/movement_smoke.gd` | Headless integration checks using the actual player and course |

World geometry is on collision layer 1. The player occupies layer 2 and collides with layer 1; the camera also tests layer 1 and excludes the player explicitly. The actor's visual facing is separate from its collision body and camera yaw.

The current visual body has no skeleton or limb animation. The next character milestone will replace `VisualRoot` with an authored rig while retaining the movement/camera foundation.

## Checks

From the repository root:

```powershell
godot_console --headless --path . --editor --import
godot_console --headless --path . --script res://tests/movement_smoke.gd
```

On Linux, use `godot` in place of `godot_console`. The smoke check exercises real physics behavior in the course and exits nonzero on failure. It does not render a window or establish visual quality or target-hardware performance.

## Project decisions

- [Working agreement and pull instructions](docs/WORKFLOW.md)
- [Playable milestones](docs/ROADMAP.md)
- [Technical and visual design brief](docs/technical/visual-performance-brief.md)
- [Engine version](docs/technical/godot-version.txt)
- [Prototype validation and remaining local checks](docs/technical/prototype-validation.md)
- [Instructions for future development agents](AGENTS.md)

The visual direction uses modular characters, simple geometry where appropriate, selective simulation, authored lighting, and image-based distant scenery. Dark Souls II-class hardware is a reference to validate. Stable 720p/30 FPS on a named low-end machine is a target, not a confirmed minimum specification.

Keep editable Blender and texture sources in `source_art/`, which Godot ignores. Export game-ready models as `.glb` into the runtime asset folders. Git LFS is configured for binary art/audio formats; `.godot/` and generated `builds/` are excluded from version control.
