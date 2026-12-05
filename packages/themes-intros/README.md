<!-- Generated from packages/themes-intros/README.md.in by scripts/render.py. Edit the .in file, not this one. -->
# oaxaca-themes-intros

The intro videos OWE plays when a theme is selected, one or more per theme, installed under `/usr/share/oaxaca/themes/<theme>/backgrounds/intros/`. Omarchy v4.6.0 moved them out of its tree into this repository, so `oaxaca-themes` no longer ships them. Packaged for Oaxaca's repository from [omacom/omarchy-themes-intros](https://github.com/omacom/omarchy-themes-intros).

| Path | What |
|---|---|
| `upstream` | the tag tarball's URL and SHA-256 |
| `debian/rules` | installs each `<theme>/<file>` under the theme's `backgrounds/intros/` folder, as Omarchy's recipe does |
