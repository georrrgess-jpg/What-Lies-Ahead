# The Kaleidoscope: the tube screws into the collar on the shell and its jewels sit on its faces;
# the cartridge drum (and its hologram) turns on the axle in the frame's window, each marble in
# the drum; the trigger hangs in the frame, the front sight on the collar.
WEAPONS.append("kaleidoscope")
CELLS["kaleidoscope"] = ["Cell", "CellHolo"]
JOINTS["kaleidoscope"] = ([("Tube", "Shell"), ("Cell", "Shell"), ("CellHolo", "Shell"), ("CellHolo", "Cell"), ("Trigger", "Shell"),
                           ("IronSightFront", "Shell"), ("IronSightRear", "Shell")]
                          + [(f"Facet{i}", "Tube") for i in range(6)]
                          + [(f"Marble{i}", q) for i in range(5) for q in ("Cell", "CellHolo", "Shell")])
