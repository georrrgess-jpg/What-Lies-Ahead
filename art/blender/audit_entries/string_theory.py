# The String Theory (string_theory) is a melee weapon and is not added to WEAPONS:
# audit_weapons.py checks a gun's contract (REQUIRED: Shell, ArmL, Decal, the iron
# sights, SightPoint, a Cell...), none of which a melee model has, so listing it here
# would fail the audit for every weapon. No other melee weapon is listed either.
# Its hand is checked where the cable leaves the fist with the four-angle hands sheet
# (python3 tools/dev/check.py weapon=string_theory) and the stills of
# scripts/dev/string_theory_shots.gd.
