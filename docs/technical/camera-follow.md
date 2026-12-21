# Camera follow zone

Implemented December 7, 2026, for Godot 4.7.2 and the current movement prototype.

## The requested behavior

The author described an invisible screen rectangle: small player movements inside it leave the view still, and reaching its left/right boundaries starts following. This is a camera dead zone, also called a drag region. Godot's Camera2D documents related drag margins, but this project uses a custom implementation with Camera3D because the view can orbit in three dimensions. This does not claim to reproduce Hollow Knight's internal camera code. [1]

The rectangle is a framing rule. It is not a collider and does not restrict the player's movement. The existing capsule still handles walking, walls, ramps, and jumping.

## Current behavior

| Situation | Camera response |
|---|---|
| Small sideways/vertical focus movement inside the zone | Hold the follow pivot |
| Focus moves beyond a rectangle edge | Gradually translate the pivot toward that edge |
| Player stops | Settle near the edge; do not automatically center the player |
| Player moves toward/away from the camera | Follow depth beyond a separate slack allowance |
| Mouse moves or wheel turns | Keep the existing direct orbit and zoom controls |
| Follow lag encounters world geometry | Reduce or discard lag to favor clearance/visibility |
| Reset, fall recovery, or a large teleport | Recenter immediately instead of traveling across the map |

The focus is the upper-torso point, initially 1.35 m above the actor's origin. The whole character silhouette is not confined to the rectangle. Because following is damped, the dot can remain slightly outside the boundary while moving or settling. This is a soft zone, not a hard screen limit.

The view may move with the focus dot inside the box when depth following, manual orbit, zoom, or collision correction requires it. A 2D rectangle alone cannot preserve a useful viewing distance in a free 3D camera.

## Courtyard and conversation framing

The fresh Mtskheta view places the west gate on the left and the monk and priest on the right. Xizane faces the monk. **R** restores this composition. Checkpoint returns and the Jvari preview keep their own facing.

On a successful interaction with a stationary humanoid, `StorySession/ConversationCamera` frames the actors from the side. It checks clearance at the lens and sightlines to both faces using the spring arm's collision mask. If both sides are obstructed, the exploration camera stays active. The shot uses one viewport and runs its placement queries once on entry. Only the visuals turn toward one another. Closing dialogue restores their facing, the name label and the exploration camera. The F6 course exercises the conversation with the wayfarer. The F5 clergy have no authored interactions yet.

## Initial Inspector settings

Select `Xizane/CameraRig` in the player scene or the playable scene instance.

| Property | Default | Effect |
|---|---|---|
| `dead_zone_enabled` | `true` | Disable to return to direct positional following |
| `dead_zone_size` | `(0.12, 0.16)` | Full rectangle width/height as fractions of the viewport |
| `follow_response` | `10.0` | Larger values catch up faster; smaller values feel looser |
| `depth_slack` | `0.35 m` | Allowed focus-to-pivot displacement along camera depth |
| `teleport_snap_distance` | `3.0 m` | Consecutive focus displacement that triggers a snap |

These are starting values for local play testing. A wider box reduces small pans but lets Xizane move farther from the center. Strong damping can feel detached from input; a very small box can transmit every small movement into the view. Tune one property at a time in the actual course.

## Implementation

`CameraRig` remains owned by the player scene, but uses `top_level` so the player's transform does not automatically drag it. It stores the original local focus offset and reads the actor's current world-space focus each physics tick.

The camera projects that point into viewport coordinates and clamps it to the rectangle. It projects the clamped screen point back into the world at the **same view-space depth**, then follows the difference. Camera3D's `unproject_position()` and `project_position()` supply these conversions. [2]

The follow fraction for a physics tick of length `delta` is:

```gdscript
1.0 - exp(-follow_response * delta)
```

This avoids using a fixed lerp fraction that changes its response merely because the update interval changes. It does not enable render interpolation or prove smooth rendering at every refresh rate. Physics interpolation remains a separate decision for the prototype.

Depth correction uses the focus-to-pivot displacement projected along the camera's depth axis. It does not compare the requested spring length with the actual collision-shortened camera distance, so follow lag does not fight zoom or normal wall retraction.

Physics priorities explicitly run character movement, then follow, then the SpringArm3D collision sweep. The player is excluded from camera queries. The extra lag-safety check uses a cached sphere/query and a cached visibility-ray query, with no extra rigid bodies or scene-wide searches. Shape casts do not detect shapes already overlapping the starting shape, so an initial-overlap check discards lag in that case. [3]

The visibility check considers the requested full boom length, including space that a compressed arm may extend into later in the same tick. A shorter check using the previous collision distance allowed a one-tick occlusion after a quick orbit; a normal-speed corner regression now covers that case. This is a conservative prototype aid, not a guarantee that every corner and abrupt orbit is visually perfect. Test both arm compression and extension around authored geometry. Collision corrections are immediate; damping must not slowly carry the camera through a wall.

This feature adds vector math and a small fixed set of collision queries for the one player camera. It does not improve GPU frame rate, add cloth simulation, or change character animation. Its cost and perceived feel still need evaluation in the Windows build.

## F3 diagnostic

F3 toggles the rectangle and torso focus dot. Turquoise means inside, amber means outside, and gray means the follow zone has been disabled in the Inspector. The overlay ignores mouse input, caches its camera reference, and does not process each frame while hidden. Its coordinates are converted from the camera viewport into the UI canvas so the display can scale with the window.

## Validation and local play test

`tests/conversation_camera_smoke.gd` checks the F5 approach, projected face positions, rear approach, obstruction fallback and view restoration. `tests/camera_follow_smoke.gd` checks in-zone holding, damped horizontal/vertical following, depth slack, recentering after reset/teleport, and camera sphere clearance/target visibility along a route around the course's camera corner. `tests/movement_smoke.gd` checks the original movement and spring-arm behavior for regressions. See [recorded results](prototype-validation.md).

On Windows, test short A/D taps and longer runs with F3 on. Try jumps and the ramp; the view should not copy every tiny height change. Then orbit and zoom near the doorway and wall corners, especially while the spring arm extends after an obstruction. Resize the window. Report whether the box feels too wide, too narrow, too slow, or too abrupt. Headless checks cannot judge those visual qualities or establish MX330 performance.

## Primary documentation

1. Camera2D drag margins: https://docs.godotengine.org/en/stable/classes/class_camera2d.html
2. Camera3D projection methods: https://docs.godotengine.org/en/stable/classes/class_camera3d.html
3. PhysicsDirectSpaceState3D shape casts: https://docs.godotengine.org/en/stable/classes/class_physicsdirectspacestate3d.html
4. SpringArm3D collision behavior: https://docs.godotengine.org/en/stable/classes/class_springarm3d.html
5. Node physics processing priority: https://docs.godotengine.org/en/stable/classes/class_node.html
