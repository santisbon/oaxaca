<!-- Generated from packages/crun/README.md.in by scripts/render.py. Edit the .in file, not this one. -->
# crun

crun 1.31, the OCI runtime (the program that creates and starts each container) that Podman runs Oaxaca's local models with, rebuilt for Oaxaca from Debian's source package `crun 1.31-1` (testing and unstable) without changes. `stonking` has `crun 1.21-1ubuntu3`.

Why: a local model's container runs with a read-only root filesystem (`ReadOnly=true` in the Podman unit `oaxaca-local-ai` writes), and on an NVIDIA GPU, Podman adds the hooks that `/var/run/cdi/nvidia.yaml` lists. That file is the CDI spec Ubuntu's `nvidia-cdi-refresh.service` writes with `nvidia-ctk cdi generate`. One of those hooks, `nvidia-cdi-hook create-symlinks`, writes symlinks into the container's root filesystem. crun before 1.26 makes the root filesystem read-only before it runs the `createContainer` hooks, so the hook failed ("failed to create parent dir of link in root: mkdirat .../usr/lib/x86_64-linux-gnu/gbm: read-only file system", 2026-12-07) and no local model started on an NVIDIA GPU. crun 1.26 runs those hooks first (containers/crun#1925, "linux: run createContainer hooks before making root RO"). Omarchy runs on Arch, whose crun is current, so Omarchy does not hit this failure.

Ubuntu's crun 1.21-1ubuntu3 differs from Debian's 1.21-1 by one patch, which crun 1.31 already contains (containers/crun#1817, "crun: print version even with invalid rundir"), and by an arm64-only test skip; Oaxaca builds amd64 only.

The package keeps Debian's source and binary names and the version `1.31-1oaxaca1` (the policy's row for third-party software rebuilt from a Debian or Ubuntu source package), which apt prefers over `stonking`'s 1.21.

| Path | What |
|---|---|
| `upstream` | the URL and SHA-256 of Debian's `.dsc`, which `scripts/build.sh` downloads into `build/dsc/crun/`, unpacks, and lays this `debian/` over; and `UBUNTU_BASE=`, `stonking`'s crun version, which `make upstream-check` compares with Ubuntu's newer uploads |
| `debian/changelog.in` | our entry, put on top of Debian's changelog at build time |

No fork of crun: the orig tarball and `debian/` stay Debian's apart from the changelog entry.
