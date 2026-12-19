# Adding equipment for Xizane

## Create a definition

Duplicate the nearest item in `items/definitions/` as a new .tres in Godot. Give it a unique, permanent `item_id`. Saved loadouts refer to that ID. Set its name, description, icon and visual scene, and update the English and Georgian catalogs. Keep the existing item's ID and shared resources intact.

| Item | Template | Slot | Relevant settings |
| --- | --- | --- | --- |
| Sword | georgian_curved_sword.tres | right_hand | Damage, stamina cost, reach and three strike durations in seconds |
| Shield | khevsur_shield_riveted.tres | left_hand | Stamina cost per blocked impact |
| Coat | khevsur_warrior_mail.tres | garment | Body coverage, skinned mesh, armor metadata |
| Tunic | khevsur_male_tunic.tres | garment | Body coverage and skinned mesh |
| Headwear | khevsur_mail_coif.tres | head | Head attachment and armor metadata |

Follow [the rig convention](modular-humanoid.md) for sockets and skinning. A garment replaces the previous garment. Protection and weight remain metadata. The existing light strike uses a sword sweep. Ranged weapons, separate armor layers and new attack motions require additional gameplay or rig work.

## Choose how it becomes available

- For preview cycling, append the resource to `variants` in [xizane_equipment.tres](../../data/characters/xizane_equipment.tres). The item's slot determines the key. Within a slot, list order determines cycle order. An invalid ID, duplicate, missing visual or unknown slot disables the preview list and logs an error.
- For starting gear, set the corresponding entry in [xizane.tres](../../data/characters/xizane.tres). Use the same resource in both lists when applicable.
- For a pickup, assign the definition to a placed pickup with a unique pickup ID. Keep pickup-only gear out of preview cycling. Preview choices can be worn without acquiring them and do not grant inventory ownership.

## Observe gameplay

Connect to the individual actor's signals. Read the initial state when connecting after spawn.

- `EquipmentComponent.slot_changed(slot, previous, current)` fires after a successful change and coverage refresh. Empty sides are null. A failed or redundant equip does not emit. Combat observes this signal to cancel a replaced weapon or drop a removed shield.
- `equipment_changed` still refreshes existing inventory, HUD and save observers.
- `PlayerStatsComponent.damage_taken(amount)` reports actual HP lost through apply_damage. Healing and successful blocks do not emit. Use `shield_impact(blocked)` for guard feedback.

Keep mutable values such as durability, ownership and cooldowns on the actor. Shared definitions are read-only during play. When making a temporary catalog in code, duplicate the variants array as well.

Run `godot --headless --fixed-fps 60 --script res://tests/equipment_events_smoke.gd` to exercise new weapon and coat definitions, signal delivery and timing.
