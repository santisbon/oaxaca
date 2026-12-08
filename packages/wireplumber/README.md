<!-- Generated from packages/wireplumber/README.md.in by scripts/render.py. Edit the .in file, not this one. -->
# wireplumber

WirePlumber, the PipeWire session manager that creates nodes for audio and video devices and links each playing stream to an output, rebuilt for Oaxaca from Ubuntu's `wireplumber 0.5.17-1ubuntu1` (main) with one patch from WirePlumber's upstream.

Why: WirePlumber's device monitors create a PipeWire node for each device in Lua hooks (`create-node.lua` under `/usr/share/wireplumber/scripts/monitors/bluez/`, `libcamera/` and `v4l2/`). In 0.5.17 those hooks call `node:activate(...)` on the result of `LocalNode()` or `Node()` without checking it, and both return `nil` when the factory fails. On 2026-12-08, turning Bluetooth off on a phone connected over Bluetooth made the bluez hook's node creation fail (`wp-node: failed to create node from factory 'adapter'`, then `create-node.lua"]:43: attempt to index a nil value (local 'node')`), and from then on WirePlumber linked no new audio stream: a player's stream stayed suspended with no ports and played nothing until `systemctl --user restart wireplumber.service`.

The patch, `debian/patches/monitors-check-node-creation-failure.patch`, is WirePlumber's upstream commit `7c3bf214` ("monitors: Check for node creation failure in the create-node hooks", in 0.5.18 and later), unchanged: each of the three hooks ends its step with an error when node creation returns `nil`.

The package keeps Ubuntu's source and binary names and the version `0.5.17-1ubuntu1oaxaca1`, the policy's row for third-party software rebuilt from an Ubuntu source package: apt prefers that version over Ubuntu's and drops it for Ubuntu's next upload, which `make upstream-check` reports.

| Path | What |
|---|---|
| `upstream` | the URL and SHA-256 of Ubuntu's `.dsc`; `scripts/build.sh` downloads the source package into `build/dsc/wireplumber/`, unpacks it, and lays this `debian/` over Ubuntu's |
| `debian/changelog.in` | our entry, put on top of Ubuntu's changelog at build time |
| `debian/patches/series` | the one line, appended to Ubuntu's series of two patches |
| `debian/patches/monitors-check-node-creation-failure.patch` | upstream's commit, with DEP-3 headers |

No fork of WirePlumber: the orig tarball and `debian/` stay Ubuntu's apart from the files above.
