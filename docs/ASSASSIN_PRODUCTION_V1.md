# Assassin model and cel specification

**Status:** model candidate for review. The runtime artwork is original SVG prototype illustration. Human approval and a dedicated gouache/tempera repaint remain separate production milestones.

The compact infiltrator wears a low, asymmetrical moss bonnet with an ochre catch below the ear, a short overlapping collar, a mended weathered coat with a side fastener, charcoal leggings, and blunt scuffed shoes. Use muted moss, charcoal, weathered brown and ochre. Keep the ear-side catch and stitched hem consistent when the pose changes. The head may rock around the collar and the shoulder and hip anchors follow the same torso pivot.

| Reference feature | Neutral construction in logical pixels |
| --- | --- |
| Standing silhouette | About 92 px high at native scale |
| Hood | About 36 px wide, apex near y −92 |
| Neck and shoulders | Collar joint near (1, −62), standing shoulders y −56 |
| Coat and hips | Shoulder width about 28 px, hip reference y −31 |
| Arms and hands | Approximately 25–33 px reach, 4–5 px hand mark |
| Legs and feet | Hip to ground about 31 px, painted shoes about 15 px |
| Foot origin | (50, 104) from the top left of each transparent 100×110 runtime cel |

For a 256×256 painted master, work at 2× the logical scale and register feet at (128, 240). Crop the 200×220 rectangle at (28, 32) and export it to a 100×110 runtime cel, with the origin still (50, 104). Preserve transparent margins and avoid tight per-frame trimming. Draw facing right. Godot mirrors each cel about its common pivot. Use 88 logical pixels per full walk cycle, 46 pixels over two 23-pixel ladder rungs, and 30 pixels per handover cycle on the ledge. Preserve authored contact cel indices and per-cel durations on replacement.

The native model sheet shows standing, walk contact, ladder contact and a fixed-grip hang. The playable preview is `scenes/assassin_animation_preview.tscn`. It exposes every registered clip and lets reviewers step cels and mirror the character. It is separate from the dungeon and does not change gameplay. Source rebuild from the project root:

1. Run `python docs/paint_motion_v2.py` to rebuild the travel atlases and update SpriteFrames.
2. Run `python docs/fit_assassin_model.py` to apply the shared costume to any original-format interaction cels that have not been fitted.
3. Import in Godot 4.7.2. Hold gameplay and contact events constant while painting replacements.

The production repaint still needs transparent per-cel artwork for idle, gait, climbing, hanging and landing, environmental actions, and defeat. Keep the matte swatches, contact timing and identity from this model. Current staged actions use the new common bonnet and trim over the original authored interaction silhouettes.
