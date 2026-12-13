# The Hollow Gaol environmental refinement and guidance

The environment still shares the original 1152 × 648 gameplay canvas. The painted layers use larger masonry and floor courses, varied arch blocks and timber spans, quieter dressing, and more distinct iron and stone at the exit. The renderer samples local flames, light, cloth, dust, water and the occasional rat on separate visual layers. Winch spokes and chain movement follow the same lift height as the portcullis bars. Retry closes the gate in the art layer while gameplay restores the closed gate immediately.

Objective definitions register progression IDs on the Objectives node. The gameplay HUD keeps these states private. The DiscoveryNotifications scene listens to completed progression events and displays configured DiscoveryEvent resources. Register an event by its progression ID and supply a short message and an illustrated icon. A card fades out after its configured duration. Pending cards are prioritized and each ID is presented at most once per attempt. The notification queue clears on capture, victory, and reset.

Tutorial step definitions live on the Tutorial node. Offer a step at a relevant gameplay event. Guidance shows one prompt at a time, and a briefly queued prompt can be replaced by a more recent event. The tutorial saves shown and practiced steps separately from inventory and level progression in user://tutorial.cfg. The first gate opening teaches how to leave through the newly open passage. Settings can disable prompts or clear lesson history to replay guidance. Reset and Retry clear the current prompt and preserve tutorial history.

The original project opens directly into The Hollow Gaol. Settings is in the level HUD. No main-menu or pause-menu scene was present in this checkout.

Rebuild the painted assets with the commands in docs/art_pass_v1/README.md. Use tests/objective_tutorial_playthrough.gd to exercise the objective and tutorial lifecycle, settings persistence, gate animation and its separation from collision, and mouse and simulated touch input.
