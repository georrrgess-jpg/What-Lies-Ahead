# The Hot Rod: a loop-lever rifle (art/blender/build_weapons_hot_rod.py).
WEAPONS.append("hot_rod")
CELLS["hot_rod"] = ["Cell"]
# Parts that sit on or in each other by design: the lever on its pin and
# through the trigger slot, the bolt and hammer in the receiver, the gate on
# its hinge, the needle on its gauge, the rounds in the port and the gate.
JOINTS["hot_rod"] = [("Lever", "Shell"), ("Lever", "Trigger"), ("Trigger", "Shell"), ("Hammer", "Shell"), ("Bolt", "Shell"),
                     ("Bolt", "Hammer"), ("Gate", "Shell"), ("Needle", "Shell"), ("Needle", "Cell"), ("Cell", "Shell"),
                     ("Casing", "Shell"), ("Casing", "Bolt"), ("LoadRound", "Shell"), ("LoadRound", "Gate")]
# The right hand holds the lever's wrapped bar; the left carries the round it loads.
HOLDS["hot_rod"] = [("ArmR", "Lever"), ("ArmL", "LoadRound")]
