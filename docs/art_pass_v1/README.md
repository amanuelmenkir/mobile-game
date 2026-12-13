# Hollow Gaol environment art pass v1

The handoff in `C:/Projects/shadowed_folklore_art_pass_v1` supplied the art direction, logical manifest, and a reference illustration. The reference contains baked-in actors and props and remains outside the game's imports. All 27 runtime environment textures are original procedural illustrations produced for this integration. They use no third-party image data.

## Placement and draw order

- `hollow_gaol_art.tscn` holds the masonry, recesses, platforms, floor, traversal objects, individual props, and ambient elements. Their positions use the existing 1152 × 648 logical canvas.
- World art uses Z -10, the existing actor visuals and guard feedback use Z 0, corner framing uses Z 1, and the overlay uses Z 2.
- Visual nodes have no input handlers or collision geometry. The dungeon script retains the existing hit rectangles, approach points, floors, and blockers. Gate, curtain, seal, winch and portrait artwork read existing state. The bell swing starts from the existing ring action.
- Candle cels, dust, water, the cloth, and the occasional rat are local presentation effects with no gameplay events. The WorldArt instance exposes Ambient Motion in the inspector.

## Asset source

From the project root, regenerate in place with Python 3 and Godot 4.7.2.

```powershell
python docs/art_pass_v1/paint_layers.py .godot/art-masters
godot --headless --script docs/art_pass_v1/rasterize.gd -- .godot/art-masters
godot --headless --editor --import
```

## Texture and visual clarity refinement (v2)

The same source commands now produce the v2 environment textures. Stone and wood use broader, irregular planes and sparse directional brush marks. Light is painted into the textures with cooler recessed surfaces and localized amber near the fixtures. The offline rasterizer adds a small amount of paper tooth. It does not resize or blur the input.

The assassin and gaoler SVG cels under `assets/characters` share the same restrained shadow, fold and highlight treatment. Frame names, animation timing, canvas dimensions, and ground pivots stay compatible with v1.

## Validation

```powershell
godot --headless --fixed-fps 60 --script res://tests/animation_playthrough.gd
godot --headless --fixed-fps 60 --script res://tests/animation_playthrough.gd -- --touch
godot --headless --fixed-fps 60 --script res://tests/stealth_playthrough.gd
godot --headless --fixed-fps 60 --script res://tests/art_pass_states.gd
```

Device safe areas, iOS performance and human art approval remain pending.
