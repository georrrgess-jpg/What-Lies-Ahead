# Update 30: the Light Fantastic. The mirror ball turns on its spindle inside the chrome cage under
# the barrel (its bright rows are parts of the ball, and the hologram ball builds on the same spot);
# the cage's lower half-ring hinges on the fixed cage and closes round the ball. Each moving head
# tilts in its yoke and each yoke pans on the fan truss; a head's two lenses (colour, white) share
# its barrel. The equaliser's lit segments sit in its bezel on the flank.
WEAPONS.append("light_fantastic")
CELLS["light_fantastic"] = ["Cell", "BallHolo"]
JOINTS["light_fantastic"] = ([("Ball", "Shell"), ("Ball", "CageDoor"), ("BallHolo", "Ball"), ("BallHolo", "Shell"), ("BallHolo", "CageDoor"),
                              ("CageDoor", "Shell"), ("Cell", "Ball"), ("Cell", "BallHolo")]
                             + [(f"BallRow{k}", q) for k in range(9) for q in ("Ball", "BallHolo", "Shell", "CageDoor")]
                             + [(f"BallRow{k}", f"BallRow{k + 1}") for k in range(8)]
                             + [(f"Yoke{i}", q) for i in range(5) for q in ("Shell", f"Head{i}", f"Lens{i}", f"LensW{i}")]
                             + [(f"Head{i}", q) for i in range(5) for q in ("Shell", f"Lens{i}", f"LensW{i}")]
                             + [(f"Lens{i}", f"LensW{i}") for i in range(5)]
                             + [(f"Head{i}", f"Head{i + 1}") for i in range(4)]
                             + [(f"Yoke{i}", f"Yoke{i + 1}") for i in range(4)]
                             + [(f"Eq{b}{s}", "Shell") for b in range(5) for s in range(6)])
# The palm and its fingers carry the ball (hologram, then mirror) into the cage.
HOLDS["light_fantastic"] = [(arm, ball) for arm in ["ArmL", "ArmLHand"] + [f"ArmL{f}{k}" for f in ("Index", "Middle", "Ring", "Pinky", "Thumb")
                                                                             for k in (1, 2, 3)]
                            for ball in ["BallHolo", "Ball"] + [f"BallRow{k}" for k in range(9)]]
