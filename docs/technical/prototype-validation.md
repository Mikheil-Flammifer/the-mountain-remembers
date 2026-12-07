# Movement prototype validation

Checked December 7, 2026, using `4.7.2.stable.official.ed1daf0bf` in the Linux development environment.

## Automated checks performed

- Headless editor import: completed with exit 0.
- Player and camera GDScript parsing: completed with exit 0.
- Main scene startup for 120 iterations: completed with exit 0.
- Actual-course movement integration check: completed with exit 0.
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

## What this verifies

The actual main scene instantiates correctly. The player settles on its collision floor, moves with the configured input actions, runs faster than it walks, and does not gain diagonal speed. Jumping leaves the floor and lands. Releasing controls disables movement, jump, and reset input. The player walks up the authored ramp, is blocked by the north wall, and recovers from falling below the course. The camera's sphere sweep retracts near an obstruction and extends again when the obstruction is removed.

## What still needs the author's Windows play test

The checks above do not render frames. They do not verify perceived mouse sensitivity, camera composition, clipping of every visible corner, HUD appearance, focus behavior in Godot's embedded game window, or performance on the author's GeForce MX330.

Run the prototype at 1280 x 720. Test the controls, doorway, ramp, camera near walls, Escape/click, window focus, and reset. Report the FPS sample together with the run mode (editor or exported game). A representative art scene and an exported build are needed before setting minimum hardware requirements.
