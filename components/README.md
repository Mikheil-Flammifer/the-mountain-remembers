# Component layer (4)

All component scripts live here. Actors compose them as child nodes; actor controllers and gameplay systems decide when to invoke them. Scripts use a `*_component.gd` filename, a matching PascalCase `class_name`, typed inputs and signals for observers.

| Component | Responsibility |
| --- | --- |
| CharacterMovementComponent | Locomotion state, acceleration, collision-aware travel and jump timing for a CharacterBody3D |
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

## Movement and combat states

The shared movement component resolves its state after each slide. Ground contact starts with one tick of LANDING, then IDLE, WALKING or RUNNING according to actual travel and the caller's sprint intent. JUMPING and FALLING use vertical velocity. Resets invalidate contact until the next slide. Jump buffering and ledge grace remain local to movement.

Xizane composes a separate per-actor `gameplay/player_combat.gd` with his stats and sword. Guard takes priority over a new strike. A successful grounded strike takes priority over jumping. BLOCKING allows walking, while ATTACKING, RECOVERY and STAGGERED lock movement and quick items. The sword owns the strike phases and stats own guard and stamina. A broken guard or damage during windup or active frames causes 0.25 seconds of stagger. Opening a modal drops guard and cancels a strike. Teleporting resets both machines.

Run `godot --headless --fixed-fps 60 --script res://tests/player_fsm_smoke.gd` from the project root to check transitions and input conflicts.
