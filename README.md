# \# SHADOWED FOLKLORE — The Hollow Gaol

# An original iOS-first, 2D touch adventure proof-of-concept in Godot 4.x/GDScript.

# 

# \## Open and play

# 1\. Download and unzip this project.

# 2\. Install a current stable \*\*Godot 4.x (standard, not .NET)\*\* editor from https://godotengine.org/download/.

# 3\. In Godot Project Manager choose \*\*Import\*\*, select `project.godot`, then open.

# 4\. Press \*\*F6\*\* with `scenes/level\_01.tscn` open or \*\*F5\*\* to play the project.

# 5\. Click/tap lower passage to walk; tap props to interact. \*\*R\*\* resets; \*\*H\*\* shows a hint. Use HUD Hint and Reset on touch.

# 

# \## Intended walkthrough

# Tap \*\*portrait\*\* at left for optional secret. Tap \*\*bell\*\* to draw guard west (optional). Tap \*\*ladder\*\* around x560 to climb. Tap \*\*bone seal\*\* around x737. Tap \*\*broken ledge\*\* at x846 to hang-traverse to the other side. Tap \*\*winch\*\* at x970 to open the portcullis. Tap \*\*vertical chain\*\* x1012 to descend. Tap \*\*EXIT\*\* at x1085 to finish. Tap the dark \*\*HIDE\*\* recess x484 for stealth (optional). The guard patrols below. If caught, the assassin returns to the entrance.

# 

# \## Character sprites

# 

# The assassin and gaoler use original temporary SVG pose frames. To install final art, replace the textures in each character's `assets/characters/<character>/sprite\_frames.tres` and preserve the animation names. The assassin uses `idle`, `walk`, `climb`, `hang`, and `hide`. The gaoler uses `idle` and `walk`. Draw right-facing poses. The visual scene mirrors them for leftward movement and plays the climb loop in reverse for descent.

# 

# The temporary frames use a 100×110 transparent canvas with a ground anchor at (50, 104). The hanging poses place their gripping hands near y=34, with the visual scene applying the hanging offset. For production frames at a different resolution, set the sprite scale and offset in `scenes/character\_visual.tscn` to preserve the same on-screen registration. Set playback rates in the SpriteFrames resources.

# 

# \## Desktop validation

# 

# Run the Godot mouse-input playthrough from the project root after importing the assets.

# 

# ```sh

# godot --headless --editor --import

# godot --headless --fixed-fps 60 --script res://tests/animation\_playthrough.gd

# ```

# 

# The playthrough covers F01–F14 and checks frame advancement, direction changes, and traversal poses. Production art approval and iPhone testing remain pending.

# 

# \## Project structure

# \- `scenes/level\_01.tscn`: entry scene

# \- `scripts/character.gd`: movement/transition state

# \- `scripts/guard.gd`: patrol/alert/distracted state

# \- `scripts/dungeon\_level.gd`: orchestration, hotspots, placeholder drawing, UI

# \- `docs/`: design, art, production pipeline, QA plan

# \- `assets/`: staging area for layered runtime assets

# 

# \## Next Codex tasks

# 1\. Run F01–F14 on iPhone with touch input.

# 2\. Refactor hotspots into reusable `Interactable2D` and movement into node/edge path graph while preserving identical behavior.

# 3\. Replace `\_draw()` placeholder artwork with painted layered textures and registered sprite animations using the Art Bible and Asset Pipeline.

# 4\. Add device safe-area handling and run hardware profiling, then iOS export via macOS/Xcode.

# 

# Official Godot iOS export documentation: https://docs.godotengine.org/en/stable/tutorials/export/exporting\_for\_ios.html. Godot's iOS export workflow requires macOS and Xcode.



