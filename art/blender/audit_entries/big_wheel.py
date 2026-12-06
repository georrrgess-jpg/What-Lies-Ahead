# Update 25: the Big Wheel. The magazine's axle stub seats in the receiver's hub port and its stand
# carries the wheel on its axle; the wheel turns between the stand's A-frames, each car hangs on its
# pin across the rims and its rider sits in it; the hologram wheel prints on the magazine's spot.
# Cars may brush their neighbours while they swing. The support hand holds the stand and flicks the rim.
WEAPONS.append("big_wheel")
CELLS["big_wheel"] = ["Cell", "MagHolo"]
JOINTS["big_wheel"] = ([("Mag", "Shell"), ("Mag", "Cell"), ("MagHolo", "Shell"), ("MagHolo", "Cell"), ("MagHolo", "Mag"), ("MagHolo", "Wheel"),
                        ("Wheel", "Mag"), ("Wheel", "Shell")]
                       + [(f"Lights{c}", q) for c in "ABC" for q in ("Wheel", "Mag", "MagHolo")]
                       + [(f"Car{i}", q) for i in range(18) for q in ("Wheel", "Mag", "MagHolo", "Shell")]
                       + [(f"Car{i}", f"Car{(i + 1) % 18}") for i in range(18)]
                       + [(f"Car{i}", f"Lights{c}") for i in range(18) for c in "ABC"]
                       + [(f"Rider{i}", q) for i in range(18) for q in (f"Car{i}", "Wheel", "MagHolo")])
HOLDS["big_wheel"] = [("ArmL", "Mag"), ("ArmL", "Wheel"), ("ArmL", "MagHolo")] + [("ArmL", f"Car{i}") for i in range(18)] \
    + [("ArmL", f"Lights{c}") for c in "ABC"]
