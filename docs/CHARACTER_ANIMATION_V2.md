# Character animation v2 audit

The existing level moves the character root in scene space and uses a consistent 100×110 actor canvas, with soles registered to the gameplay ground. The artwork is not fundamentally unusable, but its locomotion poses lack consistent world-space contact.

- Free-running walk and chase clips are timed in seconds independently of root travel. One pose may travel several pixels during a planted foot hold. The guard also reuses identical walk cels at investigation and patrol speeds.
- The player eases only near destinations and changes direction immediately. Start and stop clips use separate distance windows and discard the previous gait phase. The guard uses instantaneous lane speed changes.
- Ladder phase already uses rung spacing, but no correction keeps a hand registered between cels. The held-foot pattern barely follows the rungs. Ledge travel already uses paired anchors without teleportation, but the four hanging cels do not define a stable, alternating stance hand.
- Interactions already have frame-index contact callbacks. Several cels and transitions use equal holds, including anticipation and recovery, and the winch lever's easing and the operator's hands can diverge during the follow-through.
- The AnimationPlayer currently manages pose offset and tint. Keep this presentation separate from guard vision, floor anchors, and puzzles.

## Implementation and rebuild

The assassin and gaoler use a distance-driven gait with a continuous phase, including across the walk start/stop aliases. Decorative contact offsets hold the supporting foot between authored cels. The actor root retains the original scene-space position used by navigation and guard vision. On reversals the assassin brakes before mirroring; the gait remaps its support phase when the facing changes. Short settling cels close the stride before idle. The gaoler's visible facing still follows the same direction as his cone.

The ladder and ledge keep the existing route and handoff anchors. Their new cels hold a support hand between samples. Event-driven object interactions retain their contact frame definitions and now use authored anticipation and follow-through weights. The winch pull holds match the lever's turn more closely. The guard's capture handoff and the existing defeat cels are retained, with weighted attack and grab timing at the original impact event.

From the project root, run `python docs/paint_motion_v2.py` and import in Godot to rebuild the transparent cel atlases and gait clips. Each cel uses the established 100×110 canvas. Walk stride distances are 88 and 64 logical pixels for the assassin and gaoler, respectively. The gaoler's run stride is 104 pixels. Keep those authored distances matched to the art whenever the gait atlases are replaced.

These are original temporary SVG cels. Production hand-painted cels can reuse the cadence, contact conventions, and scene coordinates. Native-resolution desktop comparison reels use the same scripted inputs and scenario setup on both versions. iPhone hardware testing remains separate.

## Anatomy registration

Head stabilization uses rotation around a collar joint inside the torso transform. Sleeves and legs use shoulders and hips from that same torso pivot, while the world-facing hand and foot contacts remain at their authored positions. The suspended cels lift the shoulders and expose the dangling knees beneath the coat. The 136 referenced individual cels use overlapping collar paint. The shared AnimationPlayer handles tint only. The contact offset node is the sole temporary translation on top of the gameplay anchor.

For reference-marked cels, run `python docs/paint_motion_v2.py --guides <output>` and `python docs/register_character_collars.py --guides <output>`. Gold marks the head, orange the neck, cyan the shoulder, green the hips, and pink and lavender the feet. The marker cels are review assets kept outside the game.
