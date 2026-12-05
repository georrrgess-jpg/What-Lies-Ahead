# Balance report plugins

`tools/balance_report.py` models most weapons from their data alone. A weapon
whose mode changes the maths (a charge, a spin-up, splash, a mark) gets its own
file here, `<weapon_id>.py`, instead of a branch in the shared report, so
parallel lanes never edit the same file. Every function is optional; each gets
the weapon's parsed data `w`, its arguments and the report module `br` (for its
helpers: `br.falloff(w, d)`, `br.gd_consts(path)`, `br.script_consts(...)`):

```python
# tools/balance_plugins/my_launcher.py
def pull(w, e, d, head, br):
    """Damage of one trigger pull on enemy e at d metres and the pull's length (s),
    or None to use the default model."""
    c = br.gd_consts("scripts/weapons/modes/my_launcher_mode.gd")
    return w["damage"] * br.falloff(w, d) + c["SPLASH"], w["fire_interval"] + w["charge_time"]

def crowd(w, d, br):
    """Damage one pull spreads over a pack of four (or None for the default)."""
    return None

def notes(w, br):
    """A line printed under the tables (or None)."""
    return "splash 40 within 2 m"
```

`tools/dev/clone.py weapon ...` writes a starter file here.
