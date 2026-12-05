<!-- Generated from packages/folio/README.md.in by scripts/render.py. Edit the .in file, not this one. -->
# folio

folio, the file manager that replaces Nautilus in Omarchy v4.6.0, packaged for Oaxaca's repository. The package keeps the name omacom/folio uses, as docs/1 - policy.md section 4 says for third-party software Oaxaca's build repository builds from source.

| Path | What |
|---|---|
| `upstream` | the tag tarball's URL and SHA-256 (the one Omarchy's recipe records), and `RELEASES=omacom/folio` for `make upstream-check` |
| `debian/rules` | builds with CMake, runs the tests offscreen, and installs through folio's own install rules without their second copy of the licence |
