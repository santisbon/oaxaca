<!-- Generated from packages/themes-backgrounds/README.md.in by scripts/render.py. Edit the .in file, not this one. -->
# oaxaca-themes-backgrounds

The still backgrounds of each theme, installed under `/usr/share/oaxaca/themes/<theme>/backgrounds/`. Omarchy v4.6.0 moved them out of its tree into this repository, so `oaxaca-themes` no longer ships them. Files whose name contains "omarchy" (any case) are left out: the same rule `port/rename.sh` in `santisbon/omarchy` applies to `themes/*/backgrounds/`, for Omarchy's branded wallpapers. Packaged for Oaxaca's repository from [omacom/omarchy-themes-backgrounds](https://github.com/omacom/omarchy-themes-backgrounds).

| Path | What |
|---|---|
| `upstream` | the tag tarball's URL and SHA-256 |
| `debian/rules` | installs each `<theme>/<file>` under the theme's `backgrounds/` folder, as Omarchy's recipe does |
