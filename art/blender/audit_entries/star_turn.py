# The Star Turn: an orrery rifle (art/blender/build_weapons_star_turn.py). The armillary sits in the cage
# ahead of the grip: the sun (Cell) with the three gimbal rings (RingA/B/C) turning round it and the six
# planets riding them, each with a hologram twin the reload builds; planet 1 carries its own moonlet.
# Whatever way the rings turn, they stay inside the sphere of the outer ring's planets (0.062 m round the
# sun, 0.05 m above the bore): under the top bar, so far under SightPoint, and ahead of the right thumb.
WEAPONS.append("star_turn")
CELLS["star_turn"] = ["Cell"]
# Parts that sit on or in each other by design: each planet on its ring's sleeve (0 and 3 on RingA, 1 and 4
# on RingB, 2 and 5 on RingC), the moonlet's wire round planet 1, the zodiac collar on the barrel's root
# with its lit tiles in its windows, the clasp on its pin on the left arc, the moon ball in its socket and
# the trigger in its slot.
JOINTS["star_turn"] = ([(f"Planet{k}", ("RingA", "RingB", "RingC")[k % 3]) for k in range(6)]
                       + [("Moonlet", "Planet1"), ("Moonlet", "RingB"), ("Zodiac", "Shell"), ("Latch", "Shell"), ("MoonBall", "Shell"),
                          ("Trigger", "Shell")]
                       + [(f"ZodiacLit{k}", "Zodiac") for k in range(12)])
