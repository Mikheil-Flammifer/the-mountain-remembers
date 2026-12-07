# Player vitals and progression

Author-requested HUD milestone. The HUD uses the Living Fresco palette (aged bronze, ivory, red ochre, olive) with simple vector medallions and no imported icon textures. The objective panel is shifted below the vitals; the previous large prototype hints are available with F3. Equipment slots are display-only, use the actual EquipmentComponent state, distinguish the two current sword and shield variants, and show the live keyboard bindings. The upper slot is reserved, not an equipped item.

## Provisional balance

| Attribute | Level 1 | Effect per level |
| --- | --- | --- |
| Health | 100 HP | +15 maximum HP |
| Strength | 1.0 future damage multiplier | +0.10 multiplier |
| Endurance | 100 stamina | +10 maximum stamina |

All three levels are independent and start at 1. Health changes through apply_damage()/heal(); stamina drains at 18 per second while sprinting and actually moving, and regenerates at 24 per second after 0.85 seconds without expenditure. Exhaustion falls back to walking; release the sprint request and recover at least 25 stamina before running again. Idle, blocked movement and modal controls do not consume stamina. Jump behavior is unchanged. The existing R/fall recovery resets position and camera, not attributes.

PlayerStats is an actor-local component. A later progression service can authorize upgrade_stat(&"health"), upgrade_stat(&"strength") or upgrade_stat(&"endurance"). Health and endurance upgrades preserve missing vital points. A depleted-health event is available for a later death system. No combat, free upgrade shortcut, XP economy, level cap, or save format is assumed. Levels and vitals are session-only for now.

## Validation

Run an editor import, then:

```powershell
godot --headless --path . --script res://tests/player_stats_smoke.gd
godot --headless --path . --script res://tests/movement_smoke.gd
godot --headless --path . --script res://tests/localization_smoke.gd
```

In the main scene and standalone previews, hold Shift while moving until stamina reaches zero, release Shift and recover, then sprint again. Toggle/cycle shield and sword and check the medallions, including remapped key hints. Switch language using F8; inspect objective and HUD separation at 1280 x 720 and fullscreen. F3 should still show/hide the camera zone and diagnostic controls. Check UI readability on the author's actual machine. No runtime screenshot or hardware benchmark is claimed.
