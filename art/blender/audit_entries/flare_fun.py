# The Flare Fun: the barrel turns on its hinge between the frame's cheeks, the
# shell sits in the barrel, the latch on the frame's flank, the left hand
# holds the barrel.
WEAPONS.append("flare_fun")
JOINTS["flare_fun"] = [("Barrel", "Shell"), ("Round", "Barrel"), ("Cell", "Barrel"), ("Latch", "Shell"), ("Hammer", "Shell"),
                       ("Trigger", "Shell"), ("IronSightFront", "Barrel"), ("IronSightRear", "Shell")]
HOLDS["flare_fun"] = [("ArmL", "Barrel")]
