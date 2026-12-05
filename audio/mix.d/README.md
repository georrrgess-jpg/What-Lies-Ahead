# Mix fragments

A new sound pack gives its sounds categories and trims in its own small
`SoundMix` file here (`<pack>.tres`) instead of editing `audio/mix.tres`, so
parallel lanes never conflict. `SoundMix.merged()` (scripts/data/sound_mix.gd)
merges every file here over the main table at startup, in name order; the
audio tools (`tools/audio_mix_report.py`, `tools/sound_audit.py`) do the same.

```
[gd_resource type="Resource" script_class="SoundMix" load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/data/sound_mix.gd" id="1"]

[resource]
script = ExtResource("1")
sound_category = Dictionary[StringName, StringName]({
&"mylauncher_": &"weapon"
})
sound_trim_db = Dictionary[StringName, float]({
&"mylauncher_fire": -1.5
})
```

`tools/dev/clone.py weapon ...` writes a starter fragment.
