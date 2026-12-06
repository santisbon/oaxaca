<!-- Generated from packages/live/README.md.in by scripts/render.py. Edit the .in file, not this one. -->
# oaxaca-live

The live session of the installation ISO (roadmap step 7). Installed only in the ISO's
live layer (`casper/filesystem.live.squashfs`), which the installer never copies to the disk,
so the installed system never has it (docs/7, choice 55).

Files:

- `casper-bottom/16_autologin`: installed as `/usr/share/initramfs-tools/scripts/casper-bottom/16oaxaca_autologin`, a casper script that runs in the initramfs after casper's `15autologin` and fills in the session name casper leaves empty in `/etc/sddm.conf`.
- `casper-bottom/26_liveuser`: installed as `/usr/share/initramfs-tools/scripts/casper-bottom/26oaxaca_liveuser`, runs after casper's `25adduser`, adds the live user to `video` (the group the session package's backlight udev rule grants write access to the backlights; user-setup's default groups lack it) (2026-10-11).
- `casper-bottom/27_keyring`: installed as `/usr/share/initramfs-tools/scripts/casper-bottom/27oaxaca_keyring`, runs after casper's `25adduser` and gives the live user the passwordless default keyring Omarchy gives every user (`~/.local/share/keyrings/Default_keyring.keyring` and `default`). The live user has no login password, so no login keyring is created, and the first program storing a secret, Chromium started by the browser prewarm unit, prompted for a new keyring's password over the installer (docs/7, choice 65).
- `20-apparmor.conf`: installed as `/etc/sysctl.d/20-apparmor.conf`, sets `kernel.apparmor_restrict_unprivileged_userns = 0` in the live session. Ubuntu's `apparmor.service` skips a live medium, so no AppArmor profile is loaded, and the restriction from `/usr/lib/sysctl.d/10-apparmor.conf` would refuse Chromium's sandbox its user namespace; Chromium then aborts at every start (docs/7, choice 65).
- `live-boot-test`, `live-boot-test.service`, `live-boot-test.timer`: the guest half of `scripts/iso-boot-test.sh`, inert unless the kernel command line carries `oaxaca.boottest`.
