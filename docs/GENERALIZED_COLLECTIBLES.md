# Collectibles in The Hollow Gaol

Register a CollectibleDefinition resource in the level's Collectibles node. Set its unique ID, world Sprite2D path relative to WorldArt, hit area, approach position, floor, and facing. Use item_scale and hand_offset to match the original item at the contact cel. Test alignment while the item is still on its mount.

Every collectible uses the satchel. Choose a reach and handling variant for small, medium, flat, or framed items. Set insertion_scale below 1.0 if the item needs to shrink as it passes through the pouch opening. A custom recipe can provide unique poses and use the shared hand_contact, item_stored, and inventory commit cues. Optional inspection cels can be added to the standard sequence.

The Collectibles node owns the transaction. A contact cel displays the item in the hand and removes its world copy. The insertion cel conceals it behind the front of the bag. Closure commits it to inventory and clears the hand texture. Interruptions before commit restore the world sprite. Reset restores all world items and clears the level inventory.

Run python docs/satchel_pose_source.py and then python docs/paint_motion_v2.py from the project directory to rebuild the pose keys and SpriteFrames. Replacement art should retain the canvas, foot origin, grip registration, and contact events.
