# Player vitals and progression

Health and stamina have compact, translucent backgrounds with muted red and green fills and current/maximum values. The equipment cluster has three circles, with the shield on the left, sword on the right, and the first carried consumable above. Names and key hints update with equipment, language, and remapping. Holding guard outlines the shield, and confirmed impacts briefly highlight its ring.

Left Arrow cycles shields and Right Arrow cycles swords. Earlier preference files using the old default 5/7 bindings adopt the arrows in memory when those keys are free. Custom bindings remain assigned. Saving settings records the keyboard version so deliberate later choices of 5 or 7 survive a restart.

To regenerate the portraits after editing an equipment model, export the actual Godot meshes and render them offline with Blender. The game uses the resulting textures directly.

```powershell
godot --headless --path . --script res://tools/export_equipment_preview.gd
blender --background --threads 2 --python tools/render_equipment_preview.py -- --input .godot/equipment_preview/poses.json --output assets/ui/equipment --hud-icons --samples 128 --resolution 224
```

## Player entity binding

The HUD, weapon details, and asset credits read the camera, vitals, and equipment through the player entity. Their **Player Path** setting defaults to a sibling named `Xizane`. Set it to the player instance when placing an overlay in another scene hierarchy.

## Provisional balance

Edit `data/characters/xizane.tres` to tune Xizane's health, stamina, strength multiplier, level gains, and stamina costs and recovery. The player scene assigns this `CharacterDefinition` to its `PlayerStats` node. Current health, stamina, and levels belong to each actor, so characters can share a definition and progress independently.

| Attribute | Level 1 | Effect per level |
| --- | --- | --- |
| Health | 100 HP | +15 maximum HP |
| Strength | 1.0 sword damage multiplier | +0.10 multiplier |
| Endurance | 100 stamina | +10 maximum stamina |

| Action | Stamina cost |
| --- | --- |
| Ground sprint with actual movement | 18 per second |
| Successful jump | 15 |
| Light sword attack | Set by the equipped weapon definition |
| Successful evasive step | 22 |
| Confirmed hit on a raised equipped shield | 20 on the current shields, set by each definition |
| Raising/holding shield without impact | 0 |
| Walking, standing, pushing into a wall | 0 |

Stamina regenerates steadily at 24 per second after 0.85 seconds without expenditure, including while holding the shield without a hit. Jumping costs stamina at takeoff, including when pressing the button up to 0.10 s after leaving a ledge or up to 0.12 s before landing. Insufficient stamina prevents jumping. Exhaustion falls back to walking; release the sprint request and recover at least 25 stamina before running again. No separate sprint drain while airborne or on the jump tick. The existing R/fall recovery resets position and camera, not attributes.

The courtyard rest point uses the normal interaction prompt and calls `PlayerStats.rest()` to restore a living player's current health and stamina to their current limits and clear exhaustion. The same seat can be used between practice rounds. Rest is session-local and leaves checkpoint and journal data intact.

A `ConsumableDefinition` sets the amount healed by a carried supply. The field dressing restores up to 35 HP when used with **C**. Its inventory entry is consumed only when a living player has health to recover, and its placed pickup receipt remains in the existing save.

Hold Q to guard (remappable in F1). The shield follows a blended left-arm pose over locomotion. Guarding prevents sprinting and holding the shield costs zero stamina. A confirmed shield contact passed to `player.receive_hit(damage, shield_contact, guard_cost)` can spend stamina when the shield is equipped, raised, and controls are active. If stamina is insufficient, the impact consumes the remainder and damage passes through. Unblocked hits reduce health.

Press **V** while grounded to make a short, committed step. Hold a direction to move with camera-relative steering or release movement keys to step backward. The step uses normal body collision. In the shield drill, move beyond the swing's reach or arc before impact. Author Xizane's speed, duration, and stamina cost in the character definition.

`ShieldDefinition` extends the shared equipment Resource. Set `guard_stamina_cost` on the shield's `.tres` in `items/definitions/`. When a hit supplies an explicit cost, it takes precedence over the equipment value. A legacy shield uses the standard cost. The three current shields all author a cost of 20 stamina.

The Mtskheta journal awards one training point for the first record of each authored discovery. Spend one point in **I → Attributes** to raise Health, Strength, or Endurance. Health and Endurance upgrades preserve missing vital points. The save stores attribute levels and discovery rewards. Current health and stamina are session-local.

## Hit detection

Add a `HurtboxComponent` area with a collision shape to a damageable scene. Assign its `HealthComponent` or bind a custom damage handler. Hurtboxes on the same recipient share one hit per window. Use the `recipient` field to identify the owner when hurtboxes are nested. The physics layer named **Hurtboxes** is separate from movement and interaction.

The light sword attack uses the equipped `WeaponDefinition` for reach, damage, and stamina cost. A valid swing spends stamina once. Its impact window follows a short wind-up and hits each eligible target at most once. Xizane's body hurtbox routes ordinary damage through `receive_hit`. Directional attacks can call `receive_attack_from(damage, source_position)`. It checks the player's visible facing and treats attacks within 60 degrees to either side as potential shield contact.

The courtyard shield drill uses the standard interaction prompt to start one practice swing. The opponent telegraphs the direction at wind-up. The impact checks distance, direction, height, and obstructions. A modal panel or a return to spawn cancels the drill. The drill leaves at least 1 HP and adds no save fields.

The courtyard sparring partner reuses the drill's committed swing and has a separate health component. The bout starts through the normal interaction prompt, and the opponent's hurtbox accepts hits from Xizane's sword during the bout. A retreat beyond the bout area, a modal, or a return to spawn ends the bout. The next bout starts with the partner's health refilled.

Each bout starts with a quick strike and alternates with a heavy strike. Both use the same facing, range, height, obstruction, and nonlethal checks as the drill. The heavy strike passes an explicit guard cost through the normal directional hit API. The overhead cues show the current controls in English or Georgian.

| Strike | Wind-up | Damage | Stamina to block | Recovery | Interrupted by a sword hit |
|---|---:|---:|---|---:|---|
| Quick | 0.90 s | 12 HP | Equipped shield cost | 0.65 s | Yes, during wind-up |
| Heavy | 1.35 s | 22 HP | 34 | 1.05 s | A winning hit ends the bout |

## Validation

Import the project, then:

```powershell
godot --headless --path . --script res://tests/player_stats_smoke.gd
godot --headless --path . --script res://tests/hitbox_smoke.gd
godot --headless --path . --script res://tests/sword_attack_smoke.gd
godot --headless --path . --script res://tests/shield_drill_smoke.gd
godot --headless --path . --script res://tests/quick_item_smoke.gd
godot --headless --path . --script res://tests/evade_smoke.gd
godot --headless --path . --script res://tests/sparring_smoke.gd
godot --headless --path . --script res://tests/movement_smoke.gd
godot --headless --path . --script res://tests/settings_smoke.gd
godot --headless --path . --script res://tests/localization_smoke.gd
```

Hold Shift while moving until stamina reaches zero, release Shift and recover, then run again. Press Space while grounded and hold Q with a shield equipped, including during recovery. Toggle shield and sword with 3 and 2, and cycle them with Left Arrow and Right Arrow. Confirm the icons, design names, guard ring, and remapped hints. Use F on the courtyard's wooden target to verify sword damage and stamina use. Toggle language using F8 and check the HUD at 1280 × 720 and fullscreen, including cathedral entry and exit.
