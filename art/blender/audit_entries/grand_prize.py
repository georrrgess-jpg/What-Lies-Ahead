# The Grand Prize: the slide runs on the frame under the rib, the magazine (and its
# hologram) sit in the grip, the rosette hangs from the lanyard ring, the bulbs in the barrel.
WEAPONS.append("grand_prize")
CELLS["grand_prize"] = ["Cell", "CellHolo"]
JOINTS["grand_prize"] = [("Slide", "Shell"), ("Mag", "Shell"), ("CellHolo", "Shell"), ("CellHolo", "Mag"), ("Ribbon", "Shell"),
                         ("Trigger", "Shell"), ("Cell", "Shell")]
HOLDS["grand_prize"] = [("ArmL", "Mag"), ("ArmL", "CellHolo"), ("ArmL", "Slide")]
