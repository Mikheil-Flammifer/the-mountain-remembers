# First story interaction

The F5 courtyard uses `story/mtskheta_journal.tres` with no confirmed entries yet. It keeps the existing `user://story_progress_v1.json` save. Older prototype IDs are preserved without displaying the sighting, assigning a sketch objective or awarding new training points. Old inventory, training levels and checkpoints remain valid.

The rest of this guide describes the F6 development course in `scenes/main/main.tscn`. It uses `story/journal_catalog.tres` and writes to `user://course_progress_v1.json`. The first story test covers the wayfarer conversation and folded note in either order. The integration test also saves and reloads the three authored resources to verify that their discovery arrays survive serialization.

## Narrative status

The current prototype wayfarer's account, sketch branch, repeat greeting, and journal still describe a sighting of **Samdzivari in Mtskheta**. The author has superseded this as canon: Samdzivari was never in or near Mtskheta. The prototype wording remains **Story draft** pending a separately scoped update. The unsigned route sketch's ownership and narrative connection remain unconfirmed.

The confirmed opening is Xizane's monastic preparation, Dali's dream warning in his cell, his uncertainty about demonic temptation, and a merchant delivering Lelatuti's plea several days later. Dali does not order him to leave; the merchant never saw Samdzivari. Xizane chooses to search out of love. Exact dialogue and staging remain open. The new opening and later branching narrative are documented in [the opening record](../story/opening-canon.md) and [the narrative design](../story/narrative-design.md); they are not yet implemented in the courtyard.

The existing `witness_lead` and `folded_note` IDs remain unchanged in this documentation update. A later prototype revision must consider the meaning of saved discoveries, retain save compatibility, and update dialogue, journal, objectives, localization and tests together.

The courtyard is still a test course. Historical Mtskheta, architecture, costume, routes, and specific cultural details need separate research and author review before being presented as such.

## Components and data ownership

| Component | Responsibility |
|---|---|
| `Interactable` | Area target with ID, prompt, dialogue resource, focus point, and optional owning collision body |
| `InteractionComponent` | Local overlap cache, target selection, and fresh validation when E is pressed |
| `DialogueDefinition` | Shared conversation graph with typed nodes, choices, links, and discoveries |
| `story/story_session.gd` | One independent dialogue graph, repeat entry, current line, available choices and discoveries |
| `scenes/main/story_controller.gd` | The existing `StorySession` scene node, input routing, control lock, journal and UI bindings |
| `gameplay/training_ledger.gd` | Award each eligible clue once, reconcile older saves and spend points |
| `infrastructure/player_snapshot.gd` | Maintain the player fields written atomically with the journal |
| `StoryProgress` | Per-session discovery IDs, autosave timing, and journal status |
| `SaveService` | Journal format, validation, disk I/O, and backups |
| `JournalCatalog` | Authored journal entries and the assigned quest definition |
| `QuestDefinition` | Ordered objective rules and a fallback message |
| `StoryUI` | Prompt, objective, dialogue, journal, buttons, and reset confirmation |

The controller creates one dialogue session per conversation. Each step takes a copy of the current discovery IDs. The session filters choices before the controller displays the line and records its discoveries. Closing a greeting cannot award an unheard account. The journal keeps its existing save format and node name. Resetting the journal preserves training receipts, spent levels, equipment and the checkpoint.

There are no new global autoloads. Main-scene instances own their runtime state. The wayfarer reuses the player's humanoid and equipment component with hat and tunic, but has no weapons. Item, rig, and material definitions remain shared; animation and loadout state are independent.

## Authoring a stationary NPC

Create an inherited scene from `actors/npc/stationary_humanoid.tscn`. Set the starting equipment on `EquipmentComponent`. Show `NameLabel` when the NPC needs a visible name, and set `player_path` to the observer for proximity-based idle animation. To make the NPC talk, assign a unique interaction ID, prompt, and dialogue resource to `InteractionTarget`, then enable the target. `wayfarer.tscn` is the courtyard example.

## Selection and controls

The player's single detection area caches targets through enter/exit signals. Selection checks that local list at 10 Hz; it does not search the full scene every frame. A target must be within 2.7 m of the player's torso, inside an 80-degree half-angle from camera yaw, on screen, and visible along a world-layer ray. The player must be grounded with active controls. A small selection preference reduces switching between nearly equal targets.

Pressing E immediately rechecks the currently displayed target. A newly obstructed, distant, or behind-the-player target is rejected instead of opening a different interaction. The player's body and the target's own solid body are excluded from that target's line-of-sight query. Solid geometry is layer 1; player body is layer 2; interaction areas are layer 3 (bitmask 4).

E advances a dialogue node with no choices. Number keys 1–3 select displayed choices; Enter activates the focused button and Tab/arrows navigate. J opens/closes the journal, and Escape closes a story panel. J does not interrupt an active conversation. Reset confirmation owns its keyboard events until dismissed.

Story panels, settings, and the cathedral transition share the camera's gameplay gate. `CameraRig.try_block_controls(owner)` grants one claim at a time. `release_control_block(owner)` releases that owner's claim, and the gate also releases it when the owner leaves the scene tree. The camera clears held gameplay actions when opening and closing a modal. Player movement, jump, reset, equipment changes, orbit, and zoom remain blocked while a panel is open. Gravity and idle animation continue. Closing restores capture after one blocked physics step, only if it was active before the panel and the application has not lost focus. That extra step prevents a just-pressed closing choice from also changing equipment or jumping. The existing explicit click-to-resume behavior survives window focus changes.

This gate is necessary because [Godot's Input state](https://docs.godotengine.org/en/stable/classes/class_input.html) is independent of whether a GUI consumed an event. Handling a number-key dialogue choice alone would not prevent the player from polling that same key as an equipment action.

The camera publishes the gate state through its scene-scoped `EventBus`. The weapon details and asset credits panels hide while dialogue, the journal, settings, or a cathedral transition holds the lock. They restore their prior visibility when it releases.

## Picking up equipment

Place `items/world_pickups/equipment_pickup.tscn` in a scene that routes the player's Interact action. Assign an equipment definition and position the visual and interaction focus. The pickup uses the same reach, visibility, and modal checks as other targets. A successful interaction equips the item in its slot and removes the pickup from the running scene.

Give an authored pickup a unique `pickup_id` to remember its collection across restarts. The shared item ID identifies the gear in inventory, while the pickup ID identifies that particular world placement. Pickups with an empty ID stay session-local. The main scene resolves equipment from the player's authored lists and its placed pickup definitions.

Press **I** to browse starting and collected equipment by category. Select a card to inspect its portrait, description, and equip action when supported. Ordinary `ItemDefinition` resources appear under **Items**. The inventory takes the same gameplay control lock as the journal.

## Authoring another conversation

Use a `.tres` with `data/dialogue_definition.gd` and assign it to an `Interactable`. Open the existing examples under `data/dialogues/` to see their `dialogue_nodes` in the Godot Inspector. Each string key identifies a `DialogueNode`. Set `speaker` and `text`, then supply either a `next` node ID or up to three `DialogueChoice` resources. Each choice has `text`, `next`, and an optional `requires` discovery ID. An empty link closes the conversation. The node's `discoveries` list awards those IDs when its text is shown.

Use `repeat_discovery` and `repeat_entry` to select a return greeting after a discovery has been earned. Include an unconditional reply when using conditional choices. Dialogue is validated before opening, and each session owns its active node and filtered choices. Add new English speaker names, lines, and choices to `localization/messages.csv` with their Georgian translations.

Add journal wording to `story/journal_catalog.tres`. Unknown saved discovery IDs survive load/save even if this build has no matching journal text.

## Authoring journal objectives

Edit `data/quests/mtskheta_discoveries.tres` in the Godot Inspector to change the courtyard objectives. Each `QuestObjective` lists the discovery IDs required to show its text. The first rule whose requirements are all met supplies the objective. Put rules with more specific requirements first when multiple rules can match. The definition's fallback supplies the starting text.

Use the same discovery IDs that dialogue awards and add the exact English objective text to `localization/messages.csv` with its Georgian translation. `StoryProgress` owns the player's discoveries and `StoryUI` translates the selected text when displaying it.

Add a discovery ID to the scene's `StoryProgress.training_discoveries` list to award one training point the first time that discovery is recorded.

## Persistence

The main scene saves discoveries, equipment, inventory, collected pickup IDs, training, and Xizane's checkpoint in `user://story_progress_v1.json`. The filename stays the same for existing installations. Entering Svetitskhoveli saves its west porch as the next launch location. The game uses the original courtyard spawn before reaching that checkpoint and whenever **R** is pressed.

Version 5 adds training levels and a record of which discoveries awarded points. Versions 1 through 4 still load. The main scene recognizes previously recorded eligible discoveries and makes their points available when the save is loaded. The first autosave of an older file copies it to `.before-v5.bak`. Save status and **Retry save** are available in the journal.

Writes use a sibling temporary file, flush and close it, back up an existing file, then perform a checked rename. Ordinary successful updates keep the previous file as `.bak`. This reduces partial-write exposure but is not a guarantee against all filesystem or power failures. See [Godot FileAccess](https://docs.godotengine.org/en/stable/classes/class_fileaccess.html) for file handling behavior.

A missing file starts an empty journal with the authored equipment. Malformed, oversized, unreadable, or unsupported-version data is preserved and blocks autosave. Discoveries and equipment changes can still be used in the current session. **Reset journal** requires confirmation and archives the previous file under a unique `.before-reset-<process>-<time>.bak` name. It keeps earned training points and upgrades, so rediscovering a clue cannot award its point again. After a temporary write failure, **Retry save** writes the current in-memory progress.

## Cost and scope

Target selection is limited to cached nearby areas; save work is event-driven; dialogue has no per-frame text animation. The stationary NPC polls distance every half second and advances its idle rig only within 18 m. The note is several simple meshes on a primitive bench. No AI navigation, extra dynamic lights, cloth simulation, or per-item rigid bodies are introduced.

These are cost-conscious choices, not measured performance guarantees. The author's MX330 machine remains the place to check actual readability, frame times, and Compatibility rendering.

## Verification

`tests/story_progress_smoke.gd` exercises real filesystem persistence, idempotence, backup/reset behavior, malformed/newer/oversized files, preserved unknown IDs, and write failures. `tests/story_smoke.gd` exercises the real main scene, E/J/Escape/choice events, both discovery orders, cancellation, repeat dialogue, input gating, capture restoration, and selection obstruction. Both use isolated temporary user-data folders and leave the normal journal untouched.

`tests/attribute_training_smoke.gd` checks training from the real clue interactions through the inventory buttons, save reload, and rediscovery after a journal reset.

Headless checks verify behavior and computed UI bounds. The author should still check on Windows: prompt reach, readable text and buttons, returning to play after closing panels, tabbing away and back, and discoveries surviving a full restart.

The cathedral portal adds non-dialogue Interactable targets. In the main scene, the story controller routes input and presents prompts. Only targets with a dialogue definition start a conversation. The standalone preview uses `ui/preview_interaction.gd` for the same action and localized prompt. The portal listens to the interaction signal in either scene. A scene-local controller handles entry/exit, temporarily owning the same modal gate. No discovery is awarded by traversal. See [cathedral interior](svetitskhoveli-interior.md).
