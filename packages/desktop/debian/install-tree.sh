#!/bin/bash
# Generated from packages/desktop/debian/install-tree.sh.in by scripts/render.py. Edit the .in file, not this one.
# install-tree.sh <renamed tree>: lay the renamed Omarchy tree out into the four binary
# packages' staging directories (debian/<package>/). It follows Omarchy's own two recipes
# (omarchy and omarchy-settings in omacom/omarchy-pkgs) file for file, with these differences:
# the fonts go under /usr/share/fonts/truetype/<id>/ (Debian's layout); the Wayland session
# file goes to /usr/share/wayland-sessions (not /usr/local); bash's /etc/skel/.bashrc stays Ubuntu's and
# a /etc/skel/.bash_aliases, which that file sources, pulls in Omarchy's shell defaults; there is no etc-overrides directory, because the
# files it carried are either the distro's own (os-release), not applicable on Ubuntu
# (faillock, nsswitch) or carried to a later step (cups, plymouthd.conf); SDDM's Wayland
# greeter file is not here (the session package has it); migrations/ is shipped as the branch
# carries it, which since 2026-10-11 is branch oaxaca's own migrations only (its README).
set -euo pipefail
R=${1:?renamed tree}
id=oaxaca
share=usr/share/$id
tools=debian/$id-tools
shell=debian/$id-shell
themes=debian/$id-themes
config=debian/$id-config

# ---- tools: the commands, the install tree, the version
install -d "$tools/usr/bin" "$tools/$share/bin"
for f in "$R"/bin/*; do
  [[ -f $f ]] || continue
  b=$(basename "$f")
  install -D -m 0755 "$f" "$tools/usr/bin/$b"
  ln -s "/usr/bin/$b" "$tools/$share/bin/$b"
done
# Ubuntu names these two binaries fdfind and batcat (name clashes in Debian's archive).
ln -s fdfind "$tools/usr/bin/fd"
ln -s batcat "$tools/usr/bin/bat"
# Omarchy's names for what plugins and themes written for Omarchy call (docs/6, choice 86):
# omarchy-<name> for every <id>-<name> command, omarchy for the <id> dispatcher, and
# /usr/share/omarchy for /usr/share/<id>. port/rename.sh fails the build when a file of the
# port itself still says omarchy-<name>, so nothing shipped depends on these links.
upstream=omarchy
for f in "$tools"/usr/bin/"$id"-*; do
  b=$(basename "$f")
  ln -s "$b" "$tools/usr/bin/$upstream-${b#"$id"-}"
done
ln -s "$id" "$tools/usr/bin/$upstream"
ln -s "$id" "$tools/usr/share/$upstream"
# Stand-ins for Arch's package tools, at the end of PATH (default/bash/env-bootstrap): each name
# runs <id>-arch-standin, which explains that the distro uses apt (docs/6, choice 86).
install -d "$tools/usr/lib/$id/arch-standins"
for tool in pacman yay paru makepkg; do
  ln -s "/usr/bin/$id-arch-standin" "$tools/usr/lib/$id/arch-standins/$tool"
done
cp -a "$R/install" "$tools/$share/install"
install -D -m 0644 "$R/version" "$tools/$share/version"
# The migrations directory always exists in the package, so omarchy-migrate-notify.service's
# ConditionPathIsDirectory holds and the runner has a fixed place to look, even with no migration yet.
install -d "$tools/$share/migrations"
for f in "$R"/migrations/*.sh; do
  [[ -f $f ]] && install -m 0644 "$f" "$tools/$share/migrations/"
done

# ---- shell: the Quickshell tree and the icon font
install -d "$shell/$share"
cp -a "$R/shell" "$shell/$share/shell"
install -D -m 0644 "$R/default/fonts/$id/$id.ttf" "$shell/usr/share/fonts/truetype/$id/$id.ttf"

# ---- themes: the bundles and the templates
install -d "$themes/$share/default"
cp -a "$R/themes" "$themes/$share/themes"
cp -a "$R/default/themed" "$themes/$share/default/themed"

# ---- config: defaults, skel, system files
# /etc/skel/.config seeds new users; /usr/share/<id>/config is what existing users resync from.
install -d "$config/etc/skel/.config" "$config/$share/config" "$config/$share/default"
cp -a "$R/config/." "$config/etc/skel/.config/"
cp -a "$R/config/." "$config/$share/config/"
cp -a "$R/default/." "$config/$share/default/"
rm -rf "$config/$share/default/themed" "$config/$share/default/fonts"
# Ubuntu's skel .bashrc sources ~/.bash_aliases when present; that is where the shell defaults hook in.
install -D -m 0644 "$R/default/bash_aliases" "$config/etc/skel/.bash_aliases"
# /etc drop-ins the package owns outright.
install -d "$config/etc"
cp -a "$R/etc/." "$config/etc/"
mv "$config/etc/sddm.conf.d/10-theme.conf" "$config/etc/sddm.conf.d/10-$id-theme.conf"
# tmpfiles.d entries belong under /usr/lib (lintian: misplaced-systemd-tmpfiles); Omarchy keeps them in etc/.
install -d "$config/usr/lib/tmpfiles.d"
mv "$config"/etc/tmpfiles.d/*.conf "$config/usr/lib/tmpfiles.d/"
rmdir "$config/etc/tmpfiles.d"
# udev rules a package ships belong under /usr/lib (lintian: udev-rule-in-etc), so that a rule in
# /etc stays the administrator's to override.
install -d "$config/usr/lib/udev/rules.d"
mv "$config"/etc/udev/rules.d/* "$config/usr/lib/udev/rules.d/"
rm -r "$config/etc/udev"
install -D -m 0644 debian/extra/apt-periodic.conf "$config/etc/apt/apt.conf.d/20$id-periodic"
# Makes the Debian Chromium launcher read ~/.config/chromium-flags.conf (the file says why).
install -D -m 0644 debian/extra/chromium-user-flags "$config/etc/chromium.d/zz-$id-user-flags"
# Package-owned defaults at their XDG and systemd locations; user files override them.
install -D -m 0644 "$R/default/uwsm/env.d/10-$id" "$config/usr/share/uwsm/env.d/10-$id"
install -D -m 0644 "$R/default/environment.d/10-$id-fcitx.conf" "$config/usr/lib/environment.d/10-$id-fcitx.conf"
install -D -m 0644 "$R/default/fontconfig/conf.avail/50-$id.conf" "$config/usr/share/fontconfig/conf.avail/50-$id.conf"
install -d "$config/etc/fonts/conf.d"
# Linked as 51-, after 50-user.conf, not 50- as Omarchy does: the rule replaces the generic
# "monospace" with JetBrains Mono, and fontconfig applies conf.d in name order, so before
# 50-user.conf it ran first and the user's Style > Font choice in ~/.config/fontconfig/fonts.conf,
# which tests for "monospace", never matched (fc-match monospace stayed JetBrains Mono whatever
# was chosen, 2026-10-16). After it, the user's font is prepended first and wins.
ln -s "/usr/share/fontconfig/conf.avail/50-$id.conf" "$config/etc/fonts/conf.d/51-$id.conf"
install -D -m 0644 "$R/default/xdg-terminal-exec/hyprland-xdg-terminals.list" "$config/usr/share/xdg-terminal-exec/hyprland-xdg-terminals.list"
install -D -m 0644 "$R/default/applications/mimeapps.list" "$config/usr/share/applications/mimeapps.list"
install -d "$config/usr/lib/systemd/user" "$config/usr/lib/systemd/system-sleep"
# The user units Omarchy's recipe installs system-wide. Not the speaker tuning one: that unit is
# copied into a user's ~/.config/systemd/user by "<id>-audio-tuning on", and only on a laptop a
# tuning matches; installed here it would be started by its WantedBy and loop on a missing config.
# Not the camera relay and guard either: their ExecStart lines are placeholders for the relay's and
# the guard's programs, which "<id>-camera-tuning" fills in before it copies the two units into the
# user's ~/.config/systemd/user.
for unit in "$R"/default/systemd/user/*.service; do
  case $(basename "$unit") in
  "$id-speaker-tuning.service" | "$id-camera-relay.service" | "$id-camera-guard.service") continue ;;
  esac
  install -m 0644 "$unit" "$config/usr/lib/systemd/user/"
done
# The user timers too, as Omarchy's recipe installs the clock resync timer: first run enables
# <id>-clock-resync.timer, which starts <id>-clock-resync.service when the clock jumps.
for unit in "$R"/default/systemd/user/*.timer; do
  install -m 0644 "$unit" "$config/usr/lib/systemd/user/"
done
# WirePlumber waits, at most five seconds, for SoundWire audio peripherals to finish enumerating,
# so laptops such as the HP ZBook Ultra G3a keep their HiFi profile; it returns at once where there
# is no SoundWire bus. Omarchy's camera-access wait, for Snapdragon laptops only, is not installed.
install -D -m 0644 "$R/default/systemd/user/wireplumber.service.d/20-$id-soundwire.conf" "$config/usr/lib/systemd/user/wireplumber.service.d/20-$id-soundwire.conf"
# The pam-auth-update profiles the FIDO2 and fingerprint setups enable, both off by default:
# FIDO2 (libpam-u2f ships none) and fingerprint with the lid-closed gate (docs/6, choice 53).
install -D -m 0644 "$R/default/pam-configs/$id-u2f" "$config/usr/share/pam-configs/$id-u2f"
install -D -m 0644 "$R/default/pam-configs/$id-fprintd" "$config/usr/share/pam-configs/$id-fprintd"
# The polkit rule that lets Setup > DNS set NetworkManager's global DNS without a password, for
# the users network-manager's own rule trusts with connections (docs/6, choice 54).
install -D -m 0644 "$R/default/polkit-1/rules.d/$id-global-dns.rules" "$config/usr/share/polkit-1/rules.d/50-$id-global-dns.rules"
# The udev rule that hides snapd's start-up check image from udisks2, so the session's udiskie
# does not ask for an administrator's password to mount it whenever snapd starts. Numbered
# before udisks2's own 80-udisks2.rules, which sets UDISKS_IGNORE for other devices.
install -D -m 0644 "$R/default/udev/rules.d/$id-snapd-syscheck.rules" "$config/usr/lib/udev/rules.d/79-$id-snapd-syscheck.rules"
install -m 0755 "$R/default/systemd/system-sleep/unmount-fuse" "$config/usr/lib/systemd/system-sleep/unmount-fuse"
# The intel-lpmd wake-boost sleep hook: it acts only where intel_lpmd runs, on the CPU models
# whose lpmd config confines work to the LP-E cores, and does nothing elsewhere.
install -m 0755 "$R/default/systemd/system-sleep/$id-intel-lpmd-wake-boost" "$config/usr/lib/systemd/system-sleep/$id-intel-lpmd-wake-boost"
# The sleep-stats hook records battery energy and sleep residency across each suspend for the
# power panel's last-sleep drain ($id-battery-status reads what it writes).
install -m 0755 "$R/default/systemd/system-sleep/$id-sleep-stats" "$config/usr/lib/systemd/system-sleep/$id-sleep-stats"
# ALSA UCM profile for the HP ZBook Ultra G3a's speakers and microphones, which the installed
# alsa-ucm-conf has none for (its own file names, so no path is shared with that package). The
# tree's MediaTek and Qualcomm profiles are for ARM machines and are not installed.
install -d "$config/usr/share/alsa/ucm2/AMD/amd-soundwire" "$config/usr/share/alsa/ucm2/conf.d/amd-soundwire"
cp -a "$R/default/alsa/ucm2/AMD/amd-soundwire/." "$config/usr/share/alsa/ucm2/AMD/amd-soundwire/"
cp -a "$R/default/alsa/ucm2/conf.d/amd-soundwire/." "$config/usr/share/alsa/ucm2/conf.d/amd-soundwire/"
# systemd-oomd's scope (docs/6, choice 45): only the user's apps (app.slice) are kill candidates,
# and the user manager, which Ubuntu's systemd-oomd marks, is set back to auto.
install -D -m 0644 "$R/default/systemd/user/app.slice.d/10-oomd.conf" "$config/usr/lib/systemd/user/app.slice.d/10-oomd.conf"
install -D -m 0644 "$R/default/systemd/system/user@.service.d/20-$id-oomd.conf" "$config/usr/lib/systemd/system/user@.service.d/20-$id-oomd.conf"
# The shutdown screen (docs/6, choice 144): the unit that holds graphical sessions until Plymouth
# has the displays, pulled in by the SDDM drop-in and the user@.service drop-in in /etc; the
# rebuilt plymouth package's shutdown units run the handoff script it waits for.
install -D -m 0644 "$R/default/systemd/system/$id-shutdown-splash.service" "$config/usr/lib/systemd/system/$id-shutdown-splash.service"
install -D -m 0644 "$R/default/systemd/system/sddm.service.d/20-$id-shutdown-splash.conf" "$config/usr/lib/systemd/system/sddm.service.d/20-$id-shutdown-splash.conf"
# Blueman's applet waits for the shell's notification server, so a device that connects at login
# gives a notification instead of Blueman's fallback dialog, which has no buttons and never times
# out (docs/6, choice 116).
install -D -m 0644 "$R/default/systemd/user/app-blueman@autostart.service.d/10-wait-notifications.conf" "$config/usr/lib/systemd/user/app-blueman@autostart.service.d/10-wait-notifications.conf"
# Mullvad's window program waits for the shell's tray, so it does not miss adding its icon at login
# (docs/6, choice 132). The source file has no backslash in its name; only the unit's name needs it.
install -D -m 0644 "$R/default/systemd/user/mullvad-wait-tray.conf" "$config/usr/lib/systemd/user/app-mullvad\\x2dvpn@autostart.service.d/10-wait-tray.conf"
# Application launchers: the resync copy only. Omarchy also seeds them through /etc/skel, but
# dpkg's conffile list cannot hold names with spaces ("Google Maps.desktop"), and the first
# login copies them into the home anyway (<id>-refresh-applications, run by <id>-provision-user).
install -d "$config/$share/applications"
cp "$R"/applications/*.desktop "$config/$share/applications/"
for size in 256x256 48x48 scalable; do
  install -d "$config/usr/share/icons/hicolor/$size/apps"
  cp "$R/icons/$size/"* "$config/usr/share/icons/hicolor/$size/apps/" 2>/dev/null || true
done
# SDDM theme, the Wayland session, the Plymouth theme (files only; the image step turns it on).
install -d "$config/usr/share/sddm/themes" "$config/usr/share/plymouth/themes/$id"
cp -a "$R/default/sddm/$id" "$config/usr/share/sddm/themes/$id"
find "$config/usr/share/sddm/themes/$id" -type d -exec chmod 0755 {} +
find "$config/usr/share/sddm/themes/$id" -type f -exec chmod 0644 {} +
install -D -m 0644 "$R/default/wayland-sessions/$id.desktop" "$config/usr/share/wayland-sessions/$id.desktop"
cp -a "$R/default/plymouth/." "$config/usr/share/plymouth/themes/$id/"
find "$config/usr/share/plymouth/themes/$id" -type d -exec chmod 0755 {} +
find "$config/usr/share/plymouth/themes/$id" -type f -exec chmod 0644 {} +
# Branding (placeholders, see README.md): the resync copies, the icon-theme lookups for
# os-release's LOGO, and the per-user seeds.
for f in logo.txt logo.svg icon.txt icon.png; do
  install -D -m 0644 "$R/$f" "$config/$share/$f"
done
install -D -m 0644 "$R/icon.png" "$config/usr/share/pixmaps/$id.png"
install -D -m 0644 "$R/icon.png" "$config/usr/share/icons/hicolor/256x256/apps/$id.png"
install -D -m 0644 "$R/logo.txt" "$config/etc/skel/.config/$id/branding/screensaver.txt"
install -D -m 0644 "$R/icon.txt" "$config/etc/skel/.config/$id/branding/about.txt"
# Static per-user defaults outside ~/.config.
install -D -m 0644 "$R/default/hypr/toggles/flags.lua" "$config/etc/skel/.local/state/$id/toggles/hypr/flags.lua"
install -D -m 0644 "$R/default/nautilus-python/extensions/transcode.py" "$config/etc/skel/.local/share/nautilus-python/extensions/transcode.py"
# Files' "Send via LocalSend": the extension offers itself only when a localsend command (the
# localsend package, a dependency of the desktop) or LocalSend's Flatpak is installed.
install -D -m 0644 "$R/default/nautilus-python/extensions/localsend.py" "$config/etc/skel/.local/share/nautilus-python/extensions/localsend.py"
install -D -m 0644 "$R/default/tensaku/state.toml" "$config/etc/skel/.local/state/tensaku/state.toml"
