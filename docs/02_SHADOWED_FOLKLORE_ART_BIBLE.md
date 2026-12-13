# Shadowed Folklore — Art Bible
**Status:** Approved direction translated from the user-provided master specification. This is a permanent constraint.

## Art thesis
A forgotten European dark-fantasy picture book from the 1960s–1980s brought gently to life, **not** contemporary fantasy concept art with a paper texture overlay. Gouache, tempera, acrylic and occasional watercolor or fine pen-and-ink, with evident hand-made imperfections.

## Emotional tone
Melancholic, whimsical, peculiar, intimate, quietly unsettling, occasionally funny. Suggest folklore rather than deliver spectacle. Avoid cinematic spotlighting, heroic fantasy grandeur and exaggerated shiny effects.

## Palette (starting swatches, not mandatory literal pigments)
| Role | Hex | Application |
|---|---|---|
| Charcoal | `#282D32` | Architecture / shadow field |
| Moss | `#4A5547` | Clothes, aged vegetation |
| Dusty olive | `#6B7156` | Secondary environmental planes |
| Slate blue | `#677179` | Stone coolness / distant planes |
| Brown | `#746858` | Weathered wood and iron grime |
| Desaturated purple | `#68606C` | Select mysterious elements |
| Aged ochre | `#B39B6E` | Focal warmth / props |
| Bone ivory | `#DFD4B4` | Paper, clue accents, readable UI |
| Rust | `#A86E55` | Danger and painted accents |

Occasional burgundy, gray-blue, faded gold, dusty mauve/lavender. Avoid neon and dominant saturated accent colors. Contrast between interactables and backgrounds matters at phone scale.

## Material and rendering rules
**Required:** irregular edges and brush tracks, patchy pigment, matte nonuniform fill, quiet paper tooth, asymmetrical forms, imperfect but intelligible perspective, simplified shapes. **Forbidden:** glossy gradients, bloom, photorealism, sharp vector perfection, excess microdetail, artificial smoothness, repeated generic fantasy tropes, cloned characters or motifs from references.

## Character design language
- Distinctive silhouette first, facial detail second. Small-screen recognition at approximately 40–95 logical pixels high depending on camera framing.
- Plausible-but-unusual anatomy. Personality via gait, posture and clothing asymmetry.
- **Assassin concept:** a slender, practical dungeon infiltrator, bent silhouette, uneven layered travel garment, softly angular bonnet/hood, scuffed shoes, expressive visible eyes. No copied recognizable outfit, mask, emblem, or weapon design.
- **Gaoler concept:** broad rusted figure with a squat angular helmet, weary posture and an off-center lantern/hooked tool. No stock knight or plague doctor.
- Do not default to antlers, porcelain masks, cloaks, glowing eyes, plague beaks or rote creature anatomy across the wider game.

## Environment language
- 2D side view with gentle foreground/midground parallax only if it does not compromise hotspot mapping.
- Compositions serve puzzle readability: walkable edges, ladders, hiding recesses, traversable ledges, and distinct interactable anchors.
- Design levels as inhabitable paintings; small evidence of absent lives (scratch marks, worn steps, haphazard repairs), not generic fantasy clutter.
- Dungeon test environment: damp stone, faded ochre ironwork, uneven galleries, narrow alcove, cracked bell, broken wooden portrait, bone-seal niche, winch, and portcullis.

### Troll's Tollbridge readability benchmark

Group the valley into sky, overlapping cool hills and a quiet band of water. Let distant landmarks emerge through small hue shifts. Keep the strongest light-to-dark edges at character height on the playable plane. At the foreground edge, group reeds in irregular clumps below the lower route, leaving gaps over the river.

The upper route reads by its pale worn limestone lip. The lower route reads by a warm timber tread over a continuous dark support beam. Stop each edge at actual gaps. Pick out ladder rungs and the working ends of mechanisms with a few light ochre strokes. Keep broad pier faces quieter than the hands, sockets and moving parts in front of them.

Review the start, underbridge and landing views at landscape phone scale. Look for both routes, the ladder connections, and the raised or lowered span before reading a prompt. Keep painted landmarks and selective brush texture visible across the scroll.

## Animation
Limited-animation sensibility: 4–8 painted frames for walk as a starting budget, 2–4 for idles, bespoke short climb/hang/use. A slightly awkward painted look is desirable, **not** jitter from inconsistent anchor points. Avoid hyperfluid cartoon movement and rubbery squash-stretch.

## UI
Ink-like book typography, restrained panels on imperfect paper. Clear tap target should not require bright glows. Use short paper-colored text, gentle keyframe feedback, optional clue cue on long press later. Safe-area margins and actual iPhone small-screen legibility must be tested.

## Originality rule
Reference images are evidence of techniques/color/texture/visual simplicity only. Do not repeat recognizable characters, creatures, costumes, props, layouts, architectural arrangements, or scenes. Review similarity and redesign before shipping an asset.

## Asset review gates
1. Is it convincingly traditionally painted?
2. Does it share palette/pigment logic with accepted Shadowed Folklore assets?
3. Is every subject and composition new?
4. Does it deliberately retain simplicity and imperfection?
5. Is it legible at real iPhone size?
6. Is its matte/transparent layering useful in the actual level?
7. Does the animation preserve shape and foot/hand registration?
8. Is it free of excess digital polish or recycled motifs?

**Important status:** The first project's vector-drawn primitives and typography are diagnostic placeholders only. They are not evidence that final traditional-media visual consistency has passed review.
