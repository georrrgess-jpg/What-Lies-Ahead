# Weapon audit entries

One file per new weapon, `<weapon_id>.py`, read by `art/blender/audit_weapons.py`
after its own registry (so the shared file is never edited and parallel lanes
never conflict). It runs with that module's names in scope:

```python
# art/blender/audit_entries/my_launcher.py
WEAPONS.append("my_launcher")
CELLS["my_launcher"] = ["Cell", "DrumHolo"]          # meshes allowed to glow/overlap as cells
JOINTS["my_launcher"] = [("Drum", "Shell")]          # parts that touch by design (hinges, seats)
HOLDS["my_launcher"] = [("ArmL", "Handle")]          # hand parts that hold a part
SIGHT_TUBE["my_launcher"] = 0.03                     # only for weapons whose body rises beside the sight line
```

`tools/dev/clone.py weapon ...` writes a starter file here.
