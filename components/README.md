# Component layer (4)

All component scripts live here. Actors compose them as child nodes; actor controllers and gameplay systems decide when to invoke them. Scripts use a `*_component.gd` filename, a matching PascalCase `class_name`, typed inputs and signals for observers.

| Component | Responsibility |
| --- | --- |
| CharacterMovementComponent | Acceleration, collision-aware travel and jump timing for a CharacterBody3D |
| HealthComponent | Per-instance health, capacity, damage, healing and depletion |
| StaminaComponent | Per-instance stamina, spending and delayed recovery |
| HitboxComponent | Explicit impact windows and one hit per recipient per window |
| HurtboxComponent | Damage routing to an owning receiver or health component |
| EquipmentComponent | Per-actor loadout, attachment instances and mesh coverage; uses the humanoid socket interface |
| InteractionComponent | Local target detection, range, visibility and control-gate checks; requires the actor body and camera rig |
| PlayerStatsComponent | Player-specific training levels, guard, sprint and jump costs; composes HealthComponent and StaminaComponent |

## Ownership

- `data/` and `items/` provide shared definitions. Components keep mutable state on each actor instance.
- `actors/` owns assembled entity scenes and their controllers. A player, NPC or enemy reuses components from this directory without copying scripts.
- `gameplay/` owns action and progression rules that coordinate components. The component layer does not own quests, input menus, saving, or scene transitions.
- `ui/` reads component state and signals. Localized loadout summaries and other presentation text stay in the UI.
- Preserve existing scene node names, resource UIDs, save IDs, and signal contracts when moving or renaming scripts. PlayerStats remains the existing scene node name.

## Validation

After importing in Godot, run these headless tests from the project root (use an isolated user-data directory for tests that save settings or story progress).

- `tests/player_stats_smoke.gd`: actual player component assembly, vitals, equipment and HUD.
- `tests/enemy_entity_smoke.gd`: shared components and independent live actors.
- `tests/movement_smoke.gd`, `tests/hitbox_smoke.gd`, `tests/sword_attack_smoke.gd`: movement and impacts.
- `tests/story_smoke.gd`, `tests/localization_smoke.gd`: interaction and presentation integration.
