## UI lane: {{NAME}}

**Design:** {{DESIGN}}

### Build

- Follow `docs/UI_STYLE.md` and build with `UiKit` (`scripts/ui/ui_kit.gd`): palette,
  labels, buttons, boxes. Pages are `MenuPage`s; new ones can be `UiExtension`s
  (`docs/CONTENT_GUIDE.md`).
- Every screen must work at the five probe sizes, with mouse, keyboard and pad, and
  in every language length the page can show (long names, big numbers).
- Screenshots: `gdx -- --profile=<copy of tools/fixtures/profiles/level40.json> --shot=/tmp/{{LANE}}/x.png --shot-scene=<page> --shot-frames=300`
  (options at the top of `scripts/dev/screenshot.gd`).

### Done when

`python3 tools/dev/check.py ui boot` passes (the layout probe reports 0 problems on every
screen; the Arsenal probe passes), and you have looked at every changed page at full size
at 1600x900 and at the smallest probe size, with a fresh profile and a level-40 one.
