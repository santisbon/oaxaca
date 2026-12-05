<!-- Generated from packages/flowtunes/README.md.in by scripts/render.py. Edit the .in file, not this one. -->
# flowtunes

flowtunes, an Omarchy v4.6.0 app offered in the Install menu, packaged for Oaxaca's repository. The package keeps the name omacom/flowtunes uses, as docs/1 - policy.md section 4 says for third-party software Oaxaca's build repository builds from source.

| Path | What |
|---|---|
| `upstream` | the tag tarball's URL and SHA-256 (the one Omarchy's recipe records), and `RELEASES=omacom/flowtunes` for `make upstream-check` |
| `debian/rules` | builds with CMake, runs the tests offscreen, and installs through flowtunes's own install rules without their second copy of the licence |
