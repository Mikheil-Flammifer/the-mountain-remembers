# Movement and camera prototype validation

Checked December 7, 2026, using `4.7.2.stable.official.ed1daf0bf` in the Linux development environment.

## Automated checks performed

- Headless editor import: completed with exit 0.
- Player and camera GDScript parsing: completed with exit 0.
- Main scene startup for 120 iterations: completed with exit 0.
- Actual-course movement integration check: completed with exit 0.
- Camera follow integration check: completed with exit 0.
- A synthetic F3 input/resize check confirmed overlay toggling, camera-reference resolution, unchanged mouse capture, and disabled frame processing while hidden.
- Git whitespace/diff check: clean.

Final integration command:

```sh
godot --headless --path . --script res://tests/movement_smoke.gd
```

Output:

```text
Camera sphere sweep: blocked=2.27 m, clear=4.50 m, intended=4.50 m
Measured displacement over 36 physics ticks: walk=1.66 m, sprint=2.51 m, diagonal=1.66 m
PASS: movement integration smoke (spawn, walk, sprint, diagonal speed, jump/landing, released controls, ramp, wall, camera sweep, fall recovery).
```

The equal-interval distances include acceleration from rest. They are behavioral checks, not a hardware performance benchmark.

Camera follow command:

```sh
godot --headless --path . --script res://tests/camera_follow_smoke.gd
```

Camera measurements:

```text
Camera corner route: max lag=0.89 m, shortest arm=3.30 m, sphere overlaps=0, blocked views=0
Camera rapid orbit: initial arm=0.57 m, sphere overlaps=0, blocked views=0
Camera follow: inside drift=0.00000 m, lateral follow=0.89 m, settled excess=0.01 px, remaining depth=0.350 m
PASS: camera follow smoke (in-zone hold, damped lateral/vertical follow, depth slack, reset/teleport, corner clearance, rapid orbit).
```

The camera test holds the player's movement script still and applies controlled transform changes while the real camera and physics world continue processing. Lateral follow is measured after a 1.5 m target displacement; the camera moves 0.89 m and retains the rest as framing slack. The corner route uses 85 small movement steps around the actual courtyard's camera walls. These measurements verify the requested hold/follow distinction and the tested collision route, not every possible level/camera combination.

The rapid-orbit case starts with a compressed arm, advances the player by nine 0.08 m steps, and injects a 45-degree mouse turn. Checking only the previous arm distance originally permitted one frame of wall occlusion as the arm extended; checking the requested full boom fixed that reproduction. The regression checks both camera clearance and the final focus-to-camera sightline on each of six subsequent ticks.

## What this verifies

The actual main scene instantiates correctly. The player settles on its collision floor, moves with the configured input actions, runs faster than it walks, and does not gain diagonal speed. Jumping leaves the floor and lands. Releasing controls disables movement, jump, and reset input. The player walks up the authored ramp, is blocked by the north wall, and recovers from falling below the course. The camera's sphere sweep retracts near an obstruction and extends again when the obstruction is removed.

Small lateral/vertical changes within the follow rectangle hold the camera pivot still. Larger changes trigger damped following and settle near the rectangle's edge. Independent depth following converges to its configured allowance. Reset and large teleports recenter the detached pivot. Along the tested corner route, the camera's clearance sphere has no world overlaps and the focus-to-camera ray remains clear.

## What still needs the author's Windows play test

The checks above do not render frames. They do not verify perceived mouse sensitivity, camera composition, clipping of every visible corner, HUD appearance, focus behavior in Godot's embedded game window, or performance on the author's GeForce MX330.

Run the prototype at 1280 x 720. Test the controls, doorway, ramp, camera near walls, Escape/click, window focus, and reset. Use F3 to inspect short movements within the follow rectangle, longer runs beyond it, jumps, camera orbit, and zoom. Check camera extension after leaving an obstruction and overlay alignment after resizing the window. Report camera feel and the FPS sample together with the run mode (editor or exported game). A representative art scene and an exported build are needed before setting minimum hardware requirements.
