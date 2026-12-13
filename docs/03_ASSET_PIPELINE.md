# Asset Pipeline — From Storybook Painting to Godot
**Goal:** original, matte, layered 2D assets, reproducible and mobile-ready.

## Folder contract (future asset library)
```
assets/
  source/              # layered originals (.kra/.psd/.ora), NOT imported to Godot
  backgrounds/         # flattened opaque painted backdrop .webp/.png
  midground/           # optional depth layer .png
  foreground/          # transparent occlusion .png
  characters/assassin/ # sprites or aligned animation frames
  characters/gaoler/
  props/               # transparent interactables
  ui/                  # paper panels, typography, icons
  audio/               # ambience, SFX
```
All named originals belong in `source/` with supporting rights/provenance records. Only runtime assets in Godot's imported `assets/` tree; source masters can also be held outside the imported project to keep iOS builds small.

## Resolution and coordinate policy
- Reference logical canvas: **1152×648**, landscape 16:9. Godot stretch `canvas_items` and viewport scaling. Important content inside an inset **72 px horizontal / 42 px vertical** from logical canvas edges until notched-device safe areas have been tested.
- Large backgrounds: start at 2304×1296 (2× logical canvas); downsample/texture-scale after profiling. Do not promise 2× will be ideal for all iPhones.
- Major character: painted master at about 2× on-screen intended size; example on-screen height 70 px → source 140 px. Keep identical pivots across frames.
- Tappable area: use separate `Area2D`/`CollisionShape2D` hit geometry; art silhouettes must NOT control tapping precision. Target ≥44×44 iOS points after actual device scaling; verify, don't assume logical pixels match points.
- Keep sprites' physics and hotspot anchors in a shared coordinate manifest (origin/pivot, feet anchor, interact approach point, occlusion order).

## Asset workflow
1. **Brief:** define narrative function, silhouette, palette, size, layer, interactions, originality constraints.
2. **Concepts:** invent independent designs; compare only technique against references, never transplant their motifs.
3. **Approve:** look at original-size phone mockup and grayscale/silhouette for readability.
4. **Paint/source:** actual human-made scans or generated painterly elements prepared into layers, retaining matte imperfections. No artificial sharpening or overpainting to “fix” intentional asymmetry.
5. **Separate:** transparent foreground, props, sprites; reconstruct clean paint hidden under moving props if required. Preserve edge softness / avoid white halos.
6. **Register:** consistent frame canvas + foot/hand pivots; fixed pixels-per-unit and layer order. Export RGBA PNG for sprites; test WebP for opaque backgrounds with visually lossless settings.
7. **Integrate:** Godot Sprite2D/AnimatedSprite2D, explicit interaction anchors, collision and walk graph independent from bitmaps.
8. **QA:** iPhone-scale preview, texture memory test, interaction hit size, frame registration, visual consistency, provenance record.

## Naming conventions
`lvl01_bg_stonewall_v01.png`, `lvl01_prop_bell_idle_v01.png`, `chr_assassin_walk_right_00.png`, `chr_gaoler_idle_00.png`. Use stable IDs (`bell`, `hide`, `ladder`, `seal`, `ledge`, `winch`, `drop`, `gate`, `secret`) for integration so visual swaps do not break puzzle logic.

## Example manifest
```json
{
  "id": "lvl01_prop_bell",
  "image": "assets/props/lvl01_prop_bell_idle_v01.png",
  "canvas": [1152, 648],
  "position": [319, 469],
  "pivot": "bottom_center",
  "interaction_id": "bell",
  "approach_x": 315,
  "layer": "interactable",
  "design_reference": "Shadowed Folklore Art Bible v0.1"
}
```

## Pending before art lock
Actual supplied visual reference images must be revisited per asset batch; the available text specification is sufficient for the art direction but **not** to approve individual characters. Illustrations should remain original and subject to user approval. Capture one approved baseline scene and sprite sheet before expanding art production.

## Pipeline and engine integration plan
Replace `_draw()`-based placeholder scene imagery with Godot nodes loaded from imported PNG/WebP layers. Do not bake moving objects, detection feedback, dialogue, or UI into the background. Move per-object hotspots into reusable `Interactable2D` scenes and migrate scripted lane navigation to a graph of walk, ladder, hang, and drop links. Keep separate logic, presentation, and data layers.

## Illustrated character construction

Give each figure one identifying outer contour at play size. The assassin's broken hood tip and scuffed bag hang away from a narrow body. The gaoler carries more width across the helmet brim and quilted chest. Reserve the strongest edge around the nose, gripping hand or planted toe. Use broad, low-contrast paint for folded cloth and a few worn highlights on leather and metal. Keep both trouser legs within the same fabric palette.

The four transparent painted head and coat masters in `docs/costume_parts` were created with ImageGen and registered to the existing pose rig. Run the motion, item and satchel generators first, then run `python docs/illustrated_costumes.py` from the project root. This last pass fits the master to each source coat, carries the head with its authored transform and shapes the sleeves and trousers around their joint coordinates. The final SVGs embed the paint once per source sheet. Runtime uses the imported textures and existing animation resources. To revise a master, regenerate from the unpainted pose sources before applying the finishing pass.

The camp cook is a whole transparent figure. The tollkeeper uses a separate upper body over moving legs, and the windmill lookout uses a bust in the window. Preserve the existing footprint or crop registration when replacing those images. Review at native play size against both a dark interior and a lit exterior, including mirrored profiles, overlapping hands and satchel, the lowest crouch, and extended ladder contacts.
