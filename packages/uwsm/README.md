<!-- Generated from packages/uwsm/README.md.in by scripts/render.py. Edit the .in file, not this one. -->
# uwsm

uwsm, the Universal Wayland Session Manager that starts the Hyprland session under systemd, rebuilt for Oaxaca from Ubuntu's `uwsm 0.26.6+ds-1` (universe, synced unchanged from Debian) with one patch to `fumon`, the failed-unit monitor `uwsm` ships: `/usr/bin/fumon`, built from `scripts/fumon.sh` and run by the systemd user unit `fumon.service`, which uwsm's `/usr/lib/systemd/user-preset/80-fumon.preset` enables. `fumon` watches the systemd user manager over D-Bus and sends a desktop notification when a user unit enters the failed state ("Failed unit detected") and when it leaves it ("Unit recovered").

Why: Oaxaca's local models run in rootless Podman containers (`oaxaca-local-ai`), and their units set a startup health check (`HealthStartupCmd=`, probing every 2 seconds until the model answers). Podman runs each probe in a transient systemd user unit named after the container: the container's 64-hex-digit ID, `-startup` for the startup probe, and `-` with a random hex number (`hcUnitName` in Podman's `libpod/healthcheck_linux.go`, v5.8.6). The first probe runs before the model listens and exits 1, so that unit fails on every model start and recovers on the next probe that passes: on 2026-12-08 each Flowtunes run showed "Failed unit detected" and then "Unit recovered" for `<container ID>-startup-<hex>.service`.

The patch, `debian/patches/fumon-skip-podman-healthchecks.patch`, adds one function to `scripts/fumon.sh`, `is_podman_healthcheck`, which matches those unit names, and skips them in the check `fumon` makes when it starts and in its main loop. Probe results stay in the journal and in Podman's health status for the container. A unit name that starts with a digit reaches `fumon`'s main loop escaped from its D-Bus object path as `_3<digit>`, which the function also matches.

The package keeps Ubuntu's source and binary names and the version `0.26.6+ds-1oaxaca1`, the policy's row for third-party software rebuilt from an Ubuntu source package: apt prefers that version over Ubuntu's and drops it for Ubuntu's next upload, which `make upstream-check` reports.

| Path | What |
|---|---|
| `upstream` | the URL and SHA-256 of Ubuntu's `.dsc`; `scripts/build.sh` downloads the source package into `build/dsc/uwsm/`, unpacks it, and lays this `debian/` over Ubuntu's |
| `debian/changelog.in` | our entry, put on top of Ubuntu's changelog at build time |
| `debian/patches/series` | the one line, appended to Debian's series of two patches |
| `debian/patches/fumon-skip-podman-healthchecks.patch` | the `fumon` change, with DEP-3 headers |

No fork of uwsm: the orig tarball and `debian/` stay Ubuntu's apart from the files above.
