# Player movement on ladders

A single press on a ladder or its contextual arrow walks the assassin to the approach and commits the traversal. Selecting reachable ground below routes through an available ladder and continues walking after landing. Players may change their destination during the approach. Once the hands engage, movement input resumes after release.

Use a fresh instance of `scripts/ladder_contact_motion.gd` per traversal. Set the geometry in level coordinates before calling `begin(1)` at the foot or `begin(-1)` at the head. Supply the ladder center, upper platform and ground heights, rail half-width, rung offset and spacing, and the landing x coordinates. Advance once per simulation tick, use its root as the feet position, and pass that same sample to the shared ladder actor. Change floors when playback finishes.

Ascent alternates opposing hands and boots on the rungs. Descent grips both side rails, accelerates into a slide with tucked boots, then settles and releases on the lower landing. The motion controller owns climb speed, slide speed, grip time and settle time. Every playable ladder and the animation study use this contract. Chains and rotating sails have their own traversal.

Regression coverage includes the shared ladder, animation study, tollbridge motion and universal ladder playthroughs.
