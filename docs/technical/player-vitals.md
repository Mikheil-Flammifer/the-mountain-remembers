# Player vitals and progression

Author-requested HUD milestone. The Living Fresco HUD now has a restrained dark backplate, enamel-style red/olive meters with animated fills, engraved bronze circular medallions, and four distinct illustrated item icons. The original player equipment source records guide the icon artwork: the large riveted steel shield has its ringed bands and stepped central boss plate, the smaller dark shield has four reinforcing plates; the curved and straight swords have different blade silhouettes, guards and grips. These are authored SVG illustrations of the current game designs, not exact rendered mesh thumbnails or historical reconstructions. All five small 192-pixel SVG assets are imported by Godot. Each item definition owns its icon reference; the HUD uses the actual equipped item. Unequipped slots are subdued, while raised guard and confirmed impacts have distinct ring highlights. Short names, current remapped keys, and both languages are supported. The upper slot stays reserved.

## Provisional balance

| Attribute | Level 1 | Effect per level |
| --- | --- | --- |
| Health | 100 HP | +15 maximum HP |
| Strength | 1.0 future damage multiplier | +0.10 multiplier |
| Endurance | 100 stamina | +10 maximum stamina |

| Action | Stamina cost |
| --- | --- |
| Ground sprint with actual movement | 18 per second |
| Successful grounded jump | 15 |
| Confirmed hit on a raised equipped shield | 20 by default, adjustable per future impact |
| Raising/holding shield without impact | 0 |
| Walking, standing, pushing into a wall | 0 |

Stamina regenerates steadily at 24 per second after 0.85 seconds without expenditure, including while holding the shield without a hit. Insufficient stamina prevents jumping. Exhaustion falls back to walking; release the sprint request and recover at least 25 stamina before running again. No separate sprint drain while airborne or on the jump tick. The existing R/fall recovery resets position and camera, not attributes.

Hold Q to guard (remappable in F1). The shield follows a blended left-arm pose over locomotion; guarding prevents sprinting, but does not consume stamina. The guard pose is a first authored approximation and needs in-game visual/clipping review. Future hit-detection code must call player.receive_hit(damage, shield_contact, guard_cost) once per actual hit. Only a confirmed shield contact with an equipped, raised shield and active controls can spend stamina to block damage. If guard stamina is insufficient, the impact consumes the remainder and damage passes through. Unblocked hits reduce health without spending stamina. There is no enemy, hitbox system, automatic collision damage, or attack animation yet. The test calls the impact API explicitly.

PlayerStats is actor-local. A later progression service can authorize upgrade_stat(&"health"), upgrade_stat(&"strength") or upgrade_stat(&"endurance"). Health and endurance upgrades preserve missing vital points. A depleted-health event is available for a later death system. No combat economy, free upgrade shortcut, XP economy, level cap, or save format is assumed. Levels and vitals are session-only.

## Validation

Import the project, then:

```powershell
godot --headless --path . --script res://tests/player_stats_smoke.gd
godot --headless --path . --script res://tests/movement_smoke.gd
godot --headless --path . --script res://tests/settings_smoke.gd
godot --headless --path . --script res://tests/localization_smoke.gd
```

Hold Shift while moving until stamina reaches zero, release Shift and recover, then run again. Press Space while grounded; hold Q with a shield equipped, including during recovery. Toggle/cycle shield and sword (3/5 and 2/7); confirm the individual icons, actual design names, guard ring, and live remapped hints. Toggle language using F8; inspect the arm pose, shield placement, HUD and objective separation at 1280 x 720 and fullscreen, including cathedral entry/exit. The smoke test injects confirmed and unconfirmed hits to verify costs without introducing a combat target into the story. No runtime screenshot, engine test result, or hardware benchmark is claimed until the relevant check is actually run.
