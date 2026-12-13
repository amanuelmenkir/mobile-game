# Vertical Slice Acceptance & Test Plan

## Status key
**Implemented in source** ≠ **runtime verified** ≠ **device verified**. Mark separately; do not treat a source-level inspection as a successful playtest.

## Functional acceptance scenarios
| ID | Test from fresh start | Expected result |
|---|---|---|
| F01 | Tap empty lower-floor destination | Assassin moves toward tap without joystick |
| F02 | Tap bell (x≈319) | Assassin approaches, bell rings, guard investigates |
| F03 | Tap alcove (x≈484) | Assassin becomes hidden; guard cannot detect while hidden |
| F04 | Tap ladder (x≈560) | Assassin transitions onto upper gallery; tap ladder again to descend |
| F05 | Tap seal (x≈737) | Seal shows FOUND and cannot be collected twice |
| F06 | Tap winch without seal, once across ledge | Provides locked feedback; does not open exit |
| F07 | Tap ledge (x≈846) after reaching upper gallery | Assassin traverses broken gap using hang transition |
| F08 | With seal, tap winch (x≈970) | Gate becomes OPEN |
| F09 | Tap chain (x≈1012), then exit (x≈1085) | Descend; completion overlay shows victory |
| F10 | Walk into lower patrolling guard's detection area | Gaoler spots and pursues the assassin, plays a defeat sequence on contact, and offers Retry |
| F11 | Tap portrait (x≈185) | Secret counter increases once only |
| F12 | Tap Hint; tap Reset | Context clue appears; reset restores initial state |
| F13 | Tap failed wrong-floor/object routes | Clear feedback, no game-breaking state |
| F14 | Restart/repeat level three times | No stuck action, softlock, or memory leak |

## Visual acceptance — not complete until art assets replaced
- [ ] Approved original assassin, gaoler, dungeon and props; reference comparisons show no recognizable copying.
- [ ] Real painted gouache/tempera impression (not merely vector rectangles).
- [ ] Matte textures, deliberate imperfection, subdued palette, balanced iPhone contrast.
- [ ] Separate background, midground, occlusion, prop and character runtime assets.
- [ ] Animation frames register convincingly and preserve painted texture.
- [ ] Distinct interactive affordances are legible without flashy markers.

## Mobile acceptance — requires hardware
- [ ] iPhone landscape export installs and launches without errors.
- [ ] All touch targets are reliably tappable on the smallest supported iPhone.
- [ ] Status bar/notch/home indicator do not cover information or targets.
- [ ] Direct touch and mouse presses trigger one action each (touch-to-mouse emulation is disabled).
- [ ] Correct safe area and aspect scaling on at least two iPhone sizes.
- [ ] Sustained 60 fps target on test devices (adjust based on scope), no large loading spikes.
- [ ] VoiceOver/accessibility contrast/tap support reviewed for production roadmap.

## Technical validation
- [x] Import and launch with Godot 4.7.2 headlessly on Windows.
- [x] Run F01–F14 in the Windows Godot runtime with synthetic mouse input.
- [ ] Run all F01–F14 on iPhone (touch).
- [ ] Confirm scripts and scenes version-controlled with no third-party licenses missing.

## Current report
- **Runtime verified:** Godot 4.7.2. F01–F14 and the dedicated stealth playthrough passed, including sight blockers, evasion, coordinated capture, all nine defeat frames, and mouse and synthetic touch Retry.
- **Pending:** Live visual review, production hand-painted art, iOS hardware and packaging tests, and device performance.
