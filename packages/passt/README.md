<!-- Generated from packages/passt/README.md.in by scripts/render.py. Edit the .in file, not this one. -->
# passt

passt, the user-mode networking program that rootless Podman runs as `pasta` to give containers their network, rebuilt for Oaxaca from Ubuntu's `passt 0.0~git20260728.f8df3f1-1ubuntu0.1` (universe, `-updates` pocket: Debian's `0.0~git20260728.f8df3f1-1` plus Ubuntu's patch that adds `attach_disconnected` to the passt and pasta AppArmor profiles, Launchpad bug 2165771) with one patch to the pasta AppArmor profile, `contrib/apparmor/usr.bin.pasta`, which the package installs as `/etc/apparmor.d/usr.bin.pasta`.

Why: Oaxaca's local models run in rootless Podman containers (`oaxaca-local-ai`). Podman runs one `pasta` process for the rootless network namespace those containers share, and when the last of those containers is removed, `podman rm` stops that `pasta` process with SIGTERM. The `apparmor` package's `/etc/apparmor.d/podman` puts Podman in a profile named `podman` (flags `unconfined`, but under the label `podman`, not `unconfined`), and Ubuntu's pasta profile has no `signal` rule, so AppArmor denies the signal (`apparmor="DENIED" operation="signal" profile="pasta" ... signal=term peer="podman"`, 2026-12-08). `podman rm` then exits 125 with "rootless netns: kill network process: permission denied", and the model's systemd user unit, whose `ExecStop=` runs `podman rm`, ends in the failed state each time a model stops, which `fumon` (`uwsm`'s failed-unit monitor) shows as a "Failed unit detected" notification. Launchpad bug 2154379 tracks this in Ubuntu's `apparmor`, `passt` and `podman`, with no fix released on 2026-12-08.

The patch, `debian/patches/pasta-signal-from-podman.patch`, adds one rule to the pasta profile: `signal (receive) set=(term) peer=podman,`. The pasta profile has no `include if exists <local/...>` line (Launchpad bug 2165739), so a local addition cannot go under `/etc/apparmor.d/local/`, and editing `/etc/apparmor.d/usr.bin.pasta` on each machine would change a conffile that `passt`'s next upgrade asks about. The package's postinst (from `dh_apparmor`) reloads the profile on upgrade.

The package keeps Ubuntu's source and binary names and the version `0.0~git20260728.f8df3f1-1ubuntu0.1oaxaca1`, the policy's row for third-party software rebuilt from an Ubuntu source package: apt prefers that version over Ubuntu's and drops it for Ubuntu's next upload, which `make upstream-check` reports.

| Path | What |
|---|---|
| `upstream` | the URL and SHA-256 of Ubuntu's `.dsc`; `scripts/build.sh` downloads the source package into `build/dsc/passt/`, unpacks it, and lays this `debian/` over Ubuntu's |
| `debian/changelog.in` | our entry, put on top of Ubuntu's changelog at build time |
| `debian/patches/series` | the one line, which `scripts/build.sh` appends to Ubuntu's series (Ubuntu's one patch, `lp2165771-apparmor-Add-attach_disconnected-flag-to-passt-profi.patch`, applies first) |
| `debian/patches/pasta-signal-from-podman.patch` | the `signal` rule, with DEP-3 headers naming the Launchpad bug |

No fork of passt: the orig tarball and `debian/` stay Ubuntu's apart from the files above.
