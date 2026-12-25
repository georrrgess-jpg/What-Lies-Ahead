# The Cold Reading: the lid turns on its hinge at the front of the chamber, the deck and its
# brass follower stand in the chamber under it, and the trigger hangs in the frame. Its
# hologram parts are the reload's cards (Riffle0..8Holo).
WEAPONS.append("cold_reading")
CELLS["cold_reading"] = ["Cell", "Riffle0Holo"]
JOINTS["cold_reading"] = ([("Lid", "Shell"), ("Cell", "Shell"), ("Trigger", "Shell")]
                          + [(f"Card{i}", q) for i in range(9) for q in ("Shell", "Cell", "Lid")]
                          + [(f"Card{i}", f"Card{i + 1}") for i in range(8)])
