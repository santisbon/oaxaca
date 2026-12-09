<!-- Generated from packages/local-ai/README.md.in by scripts/render.py. Edit the .in file, not this one. -->
# local-ai

Omarchy's local-model engine, `omarchy-local-ai`, packaged for Oaxaca's repository as `oaxaca-local-ai`: the engine and recipe catalog behind the agents panel's local models in Omarchy v4.6.0. It takes the distro's prefix because it is Omarchy's own software and the desktop calls it by the distro's name.

| Path | What |
|---|---|
| `upstream` | the tag tarball's URL and SHA-256, and `RELEASES=omacom/omarchy-local-ai` for `make upstream-check` |
| `debian/rename-engine` | gives the engine the distro's names at build time, keeping the names `port/rename.sh` in `santisbon/omarchy` keeps (`OMARCHY_*` variables, `org.omarchy.*` labels, Omarchy's addresses) and the catalog's `tier` value; fails on any other "omarchy" left |
| `debian/patches/gpu-memory-modprobe.patch` | raises an integrated GPU's memory cap through `/etc/modprobe.d` and `update-initramfs` instead of a Limine drop-in, matching `omarchy-apply-gpu-memory` in `santisbon/omarchy` |
| `debian/patches/catalog-vram-gib.patch` | adds `vram_gib`, the VRAM a variant needs on a discrete GPU, to each row of the engine's recipe list (`list.json`), where `memory_gib` is the whole footprint, for Fantasi's fit check against free VRAM |
| `debian/rules` | renames a copy of the engine, runs the catalog check Omarchy's recipe runs, and installs the engine with its catalog under `/usr/share/oaxaca-local-ai`, linked as `/usr/bin/oaxaca-local-ai` |
