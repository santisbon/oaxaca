<!-- Generated from packages/qtengine/README.md.in by scripts/render.py. Edit the .in file, not this one. -->
# qtengine

qtengine, the Qt platform theme Omarchy v4.6.0 colours Qt applications with, packaged for Oaxaca's repository. The package keeps the name qtengine's own project uses, as the policy says for third-party software we build from source, and holds the Qt 6 half of Omarchy's recipe only.

| Path | What |
|---|---|
| `upstream` | the tag tarball's URL and SHA-256 (the one Omarchy's recipe records), and `RELEASES=kossLAN/qtengine` for `make upstream-check` |
| `debian/rules` | builds the Qt 6 plugins with CMake into Ubuntu's Qt 6 plugin folder, and the library they share into a private folder they find through their RUNPATH |
