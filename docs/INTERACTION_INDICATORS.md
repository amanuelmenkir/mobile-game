# Authoring interaction indicators

Instance `scenes/interaction_indicator.tscn` directly under the level. Connect its `query` signal to the level. While input is available, call `context(player_feet, selected_action_id)` with level-space coordinates and the accepted navigation intent. Returning without calling `context` suppresses authored markers during capture, menus, or traversal.

For an existing prop or NPC, add a Marker2D with `scripts/interaction_prompt_target.gd` at its real input hotspot. Assign an InteractionPrompt resource with a unique target ID, action, optional icon, priority, radius, and trigger. Set its approach offset to the nearby standing position. Bind its availability to the same state that enables the interaction. A marker inherits its moving parent's transform and visibility. The indicator can also take candidates directly from a chapter's existing object table using `offer`. Its Profiles array applies per-ID overrides to those candidates.

Forward world taps through `resolve_tap` after modal and input-lock checks. A bubble tap resolves to the object's ordinary hotspot. The existing chapter input handler owns navigation and the resulting action. Mandatory and optional objects can use the same icons without exposing item names. Use Selection for secrets that should first be noticed in the environment.
