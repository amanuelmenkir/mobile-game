# Shadowed Folklore — Game Design Document
**Version:** 0.1 proof-of-concept | **Target:** iPhone / iOS, landscape | **Engine:** Godot 4.x + GDScript

## High concept
A quiet, strange 2D point-and-click stealth adventure played as a sequence of intimate, hand-illustrated environments. Players observe routines, touch to move, traverse structures, hide, use objects, and solve compact environmental puzzles. The experience is mischievous, melancholy, and occasionally unsettling. Entirely original IP. *Tiny Thief* informs the accessible interaction grammar only; no characters, puzzles, visual compositions, names or maps are copied.

## Design pillars
1. **Read before acting:** Each scene provides understandable visual clues, predictable NPC routines and consequences.
2. **One finger, rich outcomes:** Touch object → character approaches → context-sensitive action. No virtual joystick.
3. **Short interconnected puzzles:** An objective plus one or two optional discoveries per compact scene.
4. **Soft stealth:** Readable detection, safe hiding, quick reset. Avoid lengthy punishments.
5. **Storybook alive:** Limited-animation, matte illustrations with subtle ambient movement; art never obstructs tappable landmarks.

## Audience and session
Casual/adventure players, approximately 5–12 minutes per handcrafted level. Single-player, offline, no ads or monetization in prototype.

## MVP level: The Hollow Gaol
**Premise:** An unnamed, original assassin infiltrates a weathered dungeon to steal the gaoler's bone seal and open the eastern portcullis.

**Objective:** Obtain the seal from the upper western gallery, carry it across the broken span, use it to unlock the winch, descend, and leave through the eastern exit.

**Spatial layout:** Single side-on room, fixed 1152×648 logical canvas, two gallery segments at y≈304 and lower walkable passage at y≈521. Ladder at x≈560, chasm between x≈843 and x≈905, horizontal hanging traverse, descent chain at x≈1012, exit x≈1080. A guard patrols lower x≈670–885. Bell x≈319 diverts him; alcove x≈484 hides the assassin. Hidden portrait x≈192 is optional.

**Core interactions:**
- Tap lower path / upper gallery: approach touched x coordinate.
- Tap bell: approach and ring; guard investigates for a bounded period.
- Tap alcove: enter a concealed state; tap elsewhere to emerge.
- Tap ladder: climb or descend between passage and gallery.
- Tap seal: collect one inventory object.
- Tap broken ledge: traverse gap by hanging from underside.
- Tap winch: only works after collecting the seal; opens exit gate.
- Tap chain: descend to the exit corridor.
- Tap gate: complete if open; otherwise get feedback.
- Tap portrait: reveal one optional secret.

**Guard behavior:** The gaoler patrols the lower passage and investigates the bell. Directional sight is blocked by solid geometry, elevation, and concealment. On spotting the assassin, the gaoler pauses briefly, then pursues on foot. Losing sight sends the gaoler to the last seen position before returning to patrol. A close capture plays a coordinated defeat sequence and opens Retry, which resets all progress.

**Puzzle dependencies:** collect seal → activate winch → escape. Bell, hiding and secret are optional in this first vertical slice, but implemented and testable. Later levels should include obstacles that explicitly demand stealth. Avoid claiming these are mandatory puzzle steps.

## Controls & feedback
- Single tap = move/interact; no double-tap or dragging required.
- Large invisible touch targets around small illustrations (minimum target *design goal* 44×44 iOS points at native sizing; must verify after device scaling).
- Minimal contextual text feedback on successful/failed actions.
- Top HUD shows seal, gate, secret; Hint and Reset buttons.
- Mouse clicks supported for Windows iteration. Touch input is accepted directly on devices.
- Landscape only in prototype; revisit portrait after usability tests.

## Collectible discovery and story continuity

Every required item, optional curiosity, rescue and story reward needs a physical origin and a reason to be there. Give each a visible starting place, a plausible container or a character who carries it. Establish the clue before the thief acts on it. Inspecting a distant object can explain a use or unlock a decision. It must never make an unrelated pickup appear elsewhere.

Show the cause of each reveal. Move the cover, open the container, drop the fastening or show the handoff. A quick second tap may queue an action while a cover moves. Wait until the object is exposed before showing a pickup prompt or starting the reach. Keep the object in place until hand contact, then follow it into the satchel or its destination. Match artwork, hit area, prompt, narration, inventory and results. Award rescues on reaching safety. Preserve committed finds on capture and restore their original locations on replay.

### Current chapter inventory

- **Hollow Gaol.** The prisoner’s portrait hangs on the cell wall. The bone seal rests in the gallery niche, fits the winch and carries the bridge carving seen after escape. The raccoon shelters on the gallery.
- **Troll’s Tollbridge.** The cooper keeps a cup on the counter and a spare cog behind the barrel. The empty socket explains the cog in either discovery order. A loose livery button, a bird whistle on the service walk and a lost toll penny complete the curios. The wave cuts identify the bell compartment. The cleat lifts the rescue net. The keeper’s purse contains the landing key and first map fragment.
- **Goblin Camp.** Honey from the table baits the saucer. The bees draw the cook away from the second map fragment already on the table. Parting the abandoned nest exposes a willow whistle. The raccoon retreats into the brush.
- **Bandit’s Windmill.** The wheat brooch fastens the flour sack until the drop dislodges it. The same mechanism lowers the visible compass sling. The needle and the two scraps guide the next journey. The raccoon escapes through the fence.

For each new chapter, add its sources and clues to this inventory. Exercise early inspection, reveal, pickup, repeated triggers, capture and replay in the level. Check both discovery orders where possible and verify that optional omissions keep the next comic coherent.

## Systems architecture
- `dungeon_level.gd`: orchestration, input hotspots, object state, rendering and UI of *this first demonstration level*. **Split this script before shipping** as scope grows.
- `character.gd`: movable character state and traversal transitions.
- `guard.gd`: enemy patrol, investigation, detection.
- Future reusable types: `Interactable2D`, `NavigationGraph2D`, `PuzzleState`, `Inventory`, `LevelResource`, `SaveService`, `DialogueController`, `AudioManager`.
- Scene identity and state should be serialized through Resources; no network/backend needed for MVP.

## Risks and tradeoffs
- Current path movement is an authored one-dimensional lane, not full pathfinding. Good for proof of mechanics, insufficient for intersecting multi-floor level graphs. Next refactor: node-edge route graph + action approach coordinates.
- The current generated silhouette/environment graphics are temporary **code-drawn placeholders**, not approved hand-painted assets.
- Sight blockers use authored rectangles in the prototype. Review the blocker layout when integrating the painted environment.
- iPhone screenshots and touch ergonomics are unverified until a device build.

## Out of scope
Multiple levels, dialogue trees, combat, complex inventory combinations, procedural generation, multiplayer, cloud accounts, monetization, App Store submission.

## Definition of done
See `04_ACCEPTANCE_AND_TEST_PLAN.md` for functional, art, device and packaging criteria.

All ladders use alternating rung contacts upward and a quick two-rail slide downward. One tap commits the trip through landing. See [Player movement on ladders](PLAYER_MOVEMENT.md).
