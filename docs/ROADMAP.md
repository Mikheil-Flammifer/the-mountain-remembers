# Playable milestones

The goal is a Georgian exploration-led narrative adventure. Each milestone should produce a small playable result and a clear local test, rather than start all ten chapters simultaneously.

## 0. Shared project — established

The author uploaded the initial Godot scaffold in commit `6a3fd1def25375f843fae7b1e41e048a0c78eb19`. GitHub is the shared source of truth; the assistant pushes changes and the author pulls them.

## 1. Movement and camera — first prototype

Deliver a reusable third-person actor and a small course with flat ground, walls, a doorway, a slope, a platform, and recovery after a fall. Include walking, running, jumping, mouse orbit, camera collision, release/re-capture, and a visible FPS sample.

The prototype now includes the author's requested camera follow rectangle: small screen-space movements hold the view, larger movements trigger damped following, and 3D depth has a separate allowance. F3 exposes the rectangle and torso focus for tuning. See [camera behavior](technical/camera-follow.md).

Acceptance: movement is camera-relative, diagonal travel is not faster, the actor lands and climbs the intended slope, releasing controls stops unintended movement, and camera behavior is acceptable around walls. Use the headless integration check for physics behavior and the author's Windows machine for visual/input feedback. A successful primitive scene is not proof of performance in the finished game.

## 2. Modular character and animation

Agree one humanoid skeleton and export convention. Replace the placeholder visuals with a simple authored body and basic idle/walk/run animation. Demonstrate a hat, sword, and shield as attachments and one compatible skinned garment. Hide covered body regions and test the combinations for clipping.

Acceptance: items can change without replacing movement or camera code; skin deformation stays correct; equipment adds no unnecessary rigid bodies. This is a small outfit demonstration, not a full inventory or crafting system.

## 3. One narrative interaction

Add an interactable object and one conversation with an NPC, using data-driven dialogue. Show a clue about Samdzivari and retain that discovery across a save/load. Any new story wording remains a proposal until the author confirms it.

Acceptance: the player approaches, sees a prompt, interacts, learns something, and can resume without losing progress. Input correctly switches between movement and dialogue.

## 4. Compact Mtskheta opening

Build one short street, a market/courtyard, a river viewpoint, and a clearly readable route toward Jvari. Establish the reason Xizane is searching from Mtskheta. Use placeholders and a small architectural kit while the route and story beats are tuned.

Acceptance: a new player can follow the opening without a developer explaining where to go. Real landmarks and historical details need research; do not present the prototype course as an accurate reconstruction.

## 5. Representative visual and performance pass

Replace selected placeholders with stone/wood/cloth materials, authored lighting, and one distant mountain panorama or proxy. Compare image scenery with low-poly geometry from the same camera route. Introduce mesh LOD, grouped repeated decoration, and quality options only where measurements identify useful savings.

Acceptance: an exported Windows build is tested at 1280 x 720, with CPU, GPU, RAM, driver, and settings recorded. Evaluate frame-time spikes, memory, shadows, and transparency. The low target is stable 30 FPS on an explicitly named reference machine; Dark Souls II requirements are a reference, not an achieved guarantee.

## 6. Expand the journey

Only after the opening works, extend into the next connected area. The author's chapter list is Mtskheta; Jvari and Dali's vision; the road north; lower Khevsureti; Sakhare; the bridge and Khevari; deeper Khevsureti; the high mountains; the high village; and the spring epilogue. Scene loading, distance proxies, and reuse should support the journey without loading every chapter at once.

## Current priorities

First collect movement/camera feedback from the author's MX330 development machine. Then establish the modular actor's scale, rig, and first few equipment pieces. Expensive effects, combat breadth, full cloth, crafting, a seamless world, and detailed models of every landmark are outside the current milestone.
