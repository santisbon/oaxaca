<!-- Generated from packages/fantasi/README.md.in by scripts/render.py. Edit the .in file, not this one. -->
# fantasi

fantasi, an Omarchy v4.6.0 app offered in the Install menu, packaged for Oaxaca's repository. The package keeps the name omacom/fantasi uses, as docs/1 - policy.md section 4 says for third-party software Oaxaca's build repository builds from source.

| Path | What |
|---|---|
| `upstream` | the tag tarball's URL and SHA-256 (the one Omarchy's recipe records), and `RELEASES=omacom/fantasi` for `make upstream-check` |
| `debian/patches/test-wait-for-engine-line.patch` | makes a test wait for the stand-in engine's download line, which can come after the line of the refresh fantasi runs at startup |
| `debian/patches/needs-vram-gib.patch` | on a discrete GPU, compares a model's `vram_gib` from the engine's recipe list with free VRAM, not its whole footprint (`memory_gib`), so a model that keeps its weights in RAM can start on a card smaller than that footprint |
| `debian/rules` | builds with CMake, runs the tests offscreen, and installs through fantasi's own install rules without their second copy of the licence |
