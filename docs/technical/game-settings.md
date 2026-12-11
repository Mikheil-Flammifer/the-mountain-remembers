# Game settings

Press F1 in the main game or standalone Jvari/Svetitskhoveli exterior preview. F1 or Escape closes the settings overlay; Escape cancels a pending key capture first. Closing without Apply & save discards the draft. A settings panel cannot stack over dialogue, journal or confirmation; close the story panel first.

## Options and defaults

- Display: windowed, VSync on, unlimited FPS (30/60/120 also available).
- Camera: normal X and Y, 100% orbit and wheel zoom speed (25–300%).
- Audio defaults to 100% for Master, Music, Sound Effects and Ambience. Zero mutes the corresponding bus. Music, SFX and Ambience route through Master in the default layout.
- Keyboard: physical-key bindings for all 17 gameplay actions (movement, run, jump, interact, journal, reset, equipment toggle and style cycle). Click a binding and press a single physical key. An occupied key is swapped with the selected action's former key. Non-key InputMap events are preserved. F1, Escape, F3, F7, F8 and F9 are reserved for settings, cursor/back, debug, weapon parts, language and attribution. Dialogue options remain on physical 1–3 and take precedence over remapped gameplay keys during a choice.

The dark stone-and-muted-gold overlay reuses the existing English/Georgian font and translation catalog. It uses the camera's modal control gate, not a global tree pause: walking, jump, equipment, orbit, zoom and story modal opening are blocked; gravity and idle animation continue. Closing restores the previous capture state after the existing one-step delay, unless the window lost focus. Click the game to resume after focus loss.

## Persistence

The GameSettings autoload captures project InputMap defaults, validates loaded values, and applies settings to the window, camera and InputMap. It delegates mixer levels to `infrastructure/audio_service.gd`, which recreates missing buses and sends their output to Master. Existing buses retain their routes. The preferences file is `user://game_settings.cfg`; language remains in `user://settings.cfg` and discoveries in `user://story_progress_v1.json`. Opening or canceling does not write. Apply & save writes validated preferences then applies them. Invalid or conflicting saved key layouts fall back to all default keys; unreadable files are not overwritten. Reset to defaults is staged until applied. Headless startup deliberately uses project defaults so other smoke checks are not affected by a user's preferences.

## Local verification

```powershell
godot_console --headless --path . --editor --import
godot_console --headless --path . --script res://tests/settings_smoke.gd
godot_console --headless --path . --script res://tests/story_smoke.gd
godot_console --headless --path . --script res://tests/localization_smoke.gd
godot_console --headless --path . --script res://tests/camera_follow_smoke.gd
godot_console --headless --path . --script res://tests/movement_smoke.gd
```

Manual Windows checks: open F1, rebind forward from W to Up and to an occupied key, verify both assignments and the HUD; cancel a change, save another, restart; check X and Y independently and camera/zoom speeds; apply fullscreen/windowed and FPS/VSync in a standalone game window (the embedded editor may override window mode); check all volume sliders and bus routing as sounds are added; switch to Georgian with F8 outside settings and reopen; confirm the journal/dialogue cannot overlap the settings panel, and F1 works from the Jvari preview. Verify that holding a key while closing settings does not leak into movement. These are verification steps, not measured performance claims.
