# Character clarity v3

The source refinement keeps the assassin's bonnet, collar and repaired coat and the gaoler's low helmet, warm coat and lantern. Near limbs receive a narrow ink edge beneath the painted brush mark. Faces have separate matte cheek and mouth shapes. The gaoler's visor is cooler than his clothing, and alert and attack frames receive a tighter brow. The moss coat uses deeper shadows and lighter cloth planes; boot and trouser values separate the feet at game scale.

No runtime post-processing or environment change is required. All character cels retain the existing source dimensions and origins. Both SpriteFrames resources, the scene tree, the actor transforms and gameplay scripts are unchanged.

Rebuild the motion atlases with `python docs/paint_motion_v2.py`. For referenced stand-alone SVG cels, run `python docs/character_clarity_v3.py`. The fitted assassin model applies the same paint treatment when rebuilding stand-alone cels. The refinement uses specific pigment and paint-shape edits, with a source marker to prevent reapplying them.

These remain original drawn SVG prototype cels. The source can support controlled shape and value, but the pigment surfaces and repeated limbs do not reproduce physical gouache or tempera. A production paint pass would repaint those surfaces on the same anchors, with device testing to check final readability.
