# The Loop-de-Loop: a coaster SMG (art/blender/build_weapons_loop_de_loop.py).
WEAPONS.append("loop_de_loop")
CELLS["loop_de_loop"] = ["Cell"]
# Parts that sit on or in each other by design: the loop on its hinge and the
# straights it joins, its bulbs in their sockets, the pip's hoop clipped to
# the loop, the carts on the rails (and the rider's cart parked on the entry
# straight), the trigger in its housing.
JOINTS["loop_de_loop"] = ([("Track", "Shell"), ("Trigger", "Shell"), ("RiderCart", "Track"), ("RiderCart", "Shell"),
                           ("IronSightFront", "Track"), ("IronSightRear", "Shell")]
                          + [(f"Bulb{i}", "Track") for i in range(32)]
                          + [(f"Cart{i}", "Track") for i in range(16)] + [(f"Cart{i}", "Shell") for i in range(16)]
                          + [(f"Cart{i}", f"Cart{i + 1}") for i in range(15)])
# The loop is the sight: it rises round the eye line, so only a tube round the
# line (inside the train riding the loop) must be clear.
SIGHT_TUBE["loop_de_loop"] = 0.025
