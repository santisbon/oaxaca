#!/usr/bin/env bash
# rootfs-create.sh: build the root filesystem tarball (roadmap steps 3 and 4).
#
# Anatomy: this script runs mmdebstrap once, in unshare mode (no root privileges). mmdebstrap
# downloads the minbase variant of Ubuntu's archive (apt, dpkg and the Essential and
# Priority: required packages), then installs the .deb files from build/ that make the
# system ours, chosen by PROFILE:
#   base     <id>-archive-keyring, <id>-apt-source, <id>-base (step 3): the base metapackage's
#            dependency list pulls in the kernel, shim, GRUB, systemd, AppArmor, NetworkManager
#            and PipeWire from the Ubuntu archive.
#   session  the base profile plus <id>-nvidia and <id>-session (step 4): Mesa, Hyprland,
#            Xwayland, uwsm, SDDM, the desktop portals and ubuntu-drivers.
#   desktop  the session profile plus the Omarchy port (step 6): <id>-desktop and the four
#            packages built with it, <id>-fonts, the theme asset packages, <id>-local-ai, and the
#            third-party packages it depends on (asdcontrol, hyprland-preview-share-picker, folio,
#            qtengine); the metapackage's
#            dependency list then pulls the applications from the Ubuntu archive.
# apt installs Recommends, as on a stock Ubuntu, except xdg-desktop-portal-gnome (it would bring
# GNOME Shell and gdm3) and sudo-rs (it would take over /usr/bin/sudo): a setup hook puts the base
# package's pins (packages/base/apt-blocked-recommends.pref) in place before apt resolves
# anything, since the base package's own copy lands only when the base package installs; a
# customize hook removes the build copy and fails the build if any of gnome-shell, gdm3, the
# GNOME portal or sudo-rs got in anyway. Hooks then set the hostname, the locale, the time zone, apt's sources file and the resolver
# symlink. The manifest is written inside the chroot and fetched with mmdebstrap's "download"
# hook, because a plain redirect from a hook to a file under the home directory is denied in
# unshare mode. The result is build/rootfs/<id>-<version>-<arch>-<profile>.tar plus a
# .manifest listing every installed package. No bootloader is written to any disk: that is
# the image step (roadmap step 7).
# With SOURCE=published, our packages come from the published apt repository (APT_URL in
# distro.conf) instead of build/: the system an installed machine has before its next update.
# The result is then build/rootfs/<id>-<version>-<arch>-<profile>-published.tar, which
# rootfs-boot-test.sh's UPGRADE=1 mode boots and upgrades to build/ inside the running session.
#
# Usage: scripts/rootfs-create.sh
# Env:   PROFILE                 base | session | desktop | live (default live, the newest layer: the
#                                desktop plus casper and the installer, what the ISO is made from)
#        UBUNTU_MIRROR           default http://archive.ubuntu.com/ubuntu
#        UBUNTU_SECURITY_MIRROR  default http://security.ubuntu.com/ubuntu
#        ROOTFS_COMPONENTS       default "main restricted universe multiverse" (multiverse: nvtop,
#                                intel-media-va-driver-non-free, steam-installer)
#        SOURCE                  build (default: our packages from build/) | published (from APT_URL)
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck source=/dev/null
source "$here/distro.conf"
# mmdebstrap builds its chroot in $TMPDIR, or in /tmp when TMPDIR is unset (mmdebstrap(1),
# "tar"). Where /tmp is a tmpfs, that chroot is held in RAM: on 2026-11-09 a desktop root
# filesystem build had 7.4 GiB in /tmp when this workstation ran out of memory, with Steam and a
# web browser holding most of it, and systemd-oomd killed the terminal the release ran in. /var/tmp is on disk, outside the home
# directory (whose mode 0750 the user namespace cannot enter).
export TMPDIR=/var/tmp
# The hook commands below run under sh with mmdebstrap's environment, so what they need is exported.
export DISTRO_ID
# A LOCPATH in the host's environment reaches the maintainer scripts inside the chroot, and glibc
# ignores /usr/lib/locale/locale-archive whenever LOCPATH is set, so the locales package's check of
# its freshly generated en_US.UTF-8 fails. Some shells set it (this was found under Claude Code).
unset LOCPATH

arch=amd64
profile=${PROFILE:-live}
extra_hooks=()
browser=0
case $profile in
  base) parts="archive-keyring apt-source base"; debs="" ;;
  session) parts="archive-keyring apt-source base hybrid-backlight nvidia session"; debs="quickshell" ;;
  # plymouth, libplymouth5 and plymouth-label are our rebuild of Ubuntu's Plymouth with one
  # upstream patch (packages/plymouth: the script plugin no longer crashes without a console
  # viewer); the three depend on each other at the exact version, so they travel together.
  # plymouth-theme-ubuntu-text, from the same rebuild, goes in with them: plymouth recommends
  # "plymouth-theme-ubuntu-text | plymouth-theme", and Ubuntu's plymouth-theme-ubuntu-text
  # depends on Ubuntu's plymouth at its exact version, so without our .deb apt took the next
  # package providing plymouth-theme, plymouth-theme-hamara, and the DejaVu fonts it depends on
  # (the image from the published repository has plymouth-theme-ubuntu-text).
  # crun, passt, uwsm and wireplumber are our rebuilds of packages the base series also has
  # (packages/crun, packages/passt, packages/uwsm, packages/wireplumber; docs/6 choices 153 to
  # 156). podman pulls in crun and passt by name, the session package depends on uwsm, and
  # the base package's pipewire-audio pulls in wireplumber, which depends on libwireplumber-0.5-0
  # at its exact version; mmdebstrap's apt sees only the archive and the .debs given here, so
  # without their .debs the image gets the base series' packages. Every package rebuilt in place
  # of an archive package goes on this list; the manifest check after mmdebstrap fails the build
  # when one is missing.
  desktop) parts="archive-keyring apt-source base hybrid-backlight nvidia session fonts desktop tools shell themes config"
           debs="quickshell asdcontrol hyprland-preview-share-picker folio qtengine $DISTRO_ID-local-ai $DISTRO_ID-themes-intros $DISTRO_ID-themes-loops $DISTRO_ID-themes-backgrounds localsend ttfx $DISTRO_ID-hyprland-titlebars owe disktree gliff $DISTRO_ID-speedtest plymouth libplymouth5 plymouth-label plymouth-theme-ubuntu-text crun passt uwsm wireplumber libwireplumber-0.5-0"
           browser=1 ;;
  # live: the desktop plus casper's live session and the installer, the tree the ISO's squashfs
  # is made from (scripts/iso-create.sh). The initramfs is rebuilt at the end so that casper's
  # hooks, installed in the same run as the kernel, are in the image the ISO boots.
  # calamares, calamares-data, libcalamares3.3 and libcalamaresui3.3 are our rebuild of Ubuntu's
  # Calamares with one patch (packages/calamares: Replace mode no longer crashes when encryption
  # is confirmed after a partition was chosen); they depend on each other at the exact version.
  live) parts="archive-keyring apt-source base hybrid-backlight nvidia session fonts desktop tools shell themes config live installer"
        debs="quickshell asdcontrol hyprland-preview-share-picker folio qtengine $DISTRO_ID-local-ai $DISTRO_ID-themes-intros $DISTRO_ID-themes-loops $DISTRO_ID-themes-backgrounds localsend ttfx $DISTRO_ID-hyprland-titlebars owe disktree gliff $DISTRO_ID-speedtest plymouth libplymouth5 plymouth-label plymouth-theme-ubuntu-text crun passt uwsm wireplumber libwireplumber-0.5-0 calamares calamares-data libcalamares3.3 libcalamaresui3.3"
        browser=1
        extra_hooks=(--customize-hook='chroot "$1" update-initramfs -u -k all') ;;
  *) echo "unknown PROFILE '$profile' (base, session, desktop or live)" >&2; exit 1 ;;
esac
source=${SOURCE:-build}
case $source in build|published) ;; *) echo "unknown SOURCE '$source' (build or published)" >&2; exit 1 ;; esac
mirror=${UBUNTU_MIRROR:-http://archive.ubuntu.com/ubuntu}
security=${UBUNTU_SECURITY_MIRROR:-http://security.ubuntu.com/ubuntu}
components=${ROOTFS_COMPONENTS:-"main restricted universe multiverse"}
keyring=/usr/share/keyrings/ubuntu-archive-keyring.gpg
out_dir="$here/build/rootfs"
out="$out_dir/$DISTRO_ID-$BASE_VERSION-$arch-$profile.tar"
[[ $source == published ]] && out="${out%.tar}-published.tar"
manifest="${out%.tar}.manifest"
tmp="${out%.tar}.tmp.tar"
# apt's package cache, shared by every run of this script and of upgrade-test.sh: a release
# installs Ubuntu's packages four times (the desktop, live and published desktop root
# filesystems and the upgrade test's chroot), about 2 GB each, mostly the same files.
# mmdebstrap's sync-in hook copies build/apt-cache/ into the chroot's /var/cache/apt/archives/
# before apt downloads, so apt fetches only the packages build/apt-cache/ lacks. apt reuses a
# cached file whose name (package, version, architecture) and size match the index, without
# checking its hash (apt-pkg/acquire-item.cc), so the cache holds only files apt downloaded and
# hash-checked itself, and rm -rf build/apt-cache resets it. sync-out copies the archives back
# after the last customize hook, before mmdebstrap's cleanup empties them, so no .deb reaches
# the tarball.
# --skip=essential/unlink keeps the essential packages' files, which mmdebstrap otherwise
# deletes once dpkg has installed them. A bind mount would avoid the copies, but apt in the chroot
# runs as a subordinate uid that cannot enter a home directory of mode 0750; sync-in and
# sync-out are done by mmdebstrap's own process, as this user. apt-cache-prune.sh then keeps
# only the newest version of each package.
apt_cache="$here/build/apt-cache"

# The packages of ours that go in, from build/ (make build). mmdebstrap takes a .deb
# path in --include when the path starts with /, and the file-mirror-automount hook copies
# that file into the chroot so dpkg inside can read it. In unshare mode apt runs as a
# subordinate uid that must be able to read the .deb, and a home directory with mode 0750
# (Ubuntu's default) blocks that, so the files are staged in a world-readable directory
# under $TMPDIR for the duration of the run.
# The newest of the given .deb files by dpkg's version order (dpkg --compare-versions), not by
# file name: sort -V ranks "4.0.4+git20261013-0oaxaca1" below "4.0.4-0oaxaca2" because "+"
# sorts before "-", where dpkg ranks it above, and the root filesystem got the older desktop.
newest_deb() {
  local best="" bestv="" f v
  for f in "$@"; do
    [[ -f $f ]] || continue
    v=$(dpkg-deb -f "$f" Version)
    if [[ -z $best ]] || dpkg --compare-versions "$v" gt "$bestv"; then best=$f bestv=$v; fi
  done
  printf '%s' "$best"
}
stage=$(mktemp -d "$TMPDIR/$DISTRO_ID-rootfs-debs.XXXXXX")
chmod 0755 "$stage"
trap 'rm -rf "$stage"' EXIT
includes=()
our_sources=()
if [[ $source == published ]]; then
  # By name from the published repository: apt takes the newest version there, as an installed
  # system's apt does. Our key goes into the keyring directory below.
  for part in $parts; do includes+=("--include=$DISTRO_ID-$part"); done
  # A package added since the last release is not published yet, so it is left out of the image
  # of the published system; the upgrade to build/ installs it as a new dependency.
  published_names=$(curl -fsSL "$APT_URL/dists/$BASE_SERIES/$APT_COMPONENT/binary-$arch/Packages.gz" | gzip -dc | sed -n 's/^Package: //p')
  [[ -n $published_names ]] || { echo "could not read the package index at $APT_URL" >&2; exit 1; }
  for name in $debs; do
    if grep -qx -- "$name" <<<"$published_names"; then
      includes+=("--include=$name")
    else
      echo "-- $name is not published yet: left out of the published image"
    fi
  done
  install -m 0644 "$here/packages/archive-keyring/archive-keyring.gpg" "$stage/$DISTRO_ID-archive-keyring.gpg"
  our_sources=("deb $APT_URL $BASE_SERIES $APT_COMPONENT")
fi
for part in $parts; do
  [[ $source == build ]] || break
  deb=$(newest_deb "$here/build/$DISTRO_ID-${part}_"*_all.deb)
  if [[ -z $deb ]]; then
    echo "no $DISTRO_ID-$part .deb in build/: run 'make build' first" >&2; exit 1
  fi
  install -m 0644 "$deb" "$stage/"
  includes+=("--include=$stage/$(basename "$deb")")
done
# Third-party packages we rebuild keep their upstream names (policy, naming rules), so they
# are listed by name: build/<name>_<version>_<arch>.deb.
for name in $debs; do
  [[ $source == build ]] || break
  deb=$(newest_deb "$here/build/${name}_"*.deb)
  if [[ -z $deb ]]; then
    echo "no $name .deb in build/: run 'make build' first" >&2; exit 1
  fi
  install -m 0644 "$deb" "$stage/"
  includes+=("--include=$stage/$(basename "$deb")")
done

# apt's sources file for the installed system, in deb822 format, the same layout Ubuntu's
# installer writes to /etc/apt/sources.list.d/ubuntu.sources: the release pocket plus
# -updates from the archive mirror, -security from the security mirror.
ubuntu_sources=$(cat <<EOF
Types: deb
URIs: $mirror
Suites: $BASE_SERIES $BASE_SERIES-updates
Components: $components
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg

Types: deb
URIs: $security
Suites: $BASE_SERIES-security
Components: $components
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
EOF
)

export UBUNTU_SOURCES="$ubuntu_sources"

# The desktop and live profiles carry Chromium, as Omarchy does (docs/6, choice 3), from the
# xtradeb PPA, the same source the menu's Install > Browser > Chromium uses. The image gets the
# three files that menu entry's oaxaca-pkg-repo-add writes, byte for byte, so the menu's Remove >
# Browser > Chromium and a later reinstall find what they expect: the PPA's signing key
# (scripts/keys/xtradeb.gpg, fetched from keyserver.ubuntu.com, fingerprint
# 5301FA4FD93244FBC6F6149982BB6851C64F6880), its deb822 sources entry, and the pin at 400 that
# keeps Ubuntu's archive ahead for every package both carry. The pin is written by a setup hook,
# before apt first runs, so the build resolves packages the way the installed system will.
# Chromium is installed by name, not as a dependency of the desktop metapackage, so that
# removing it from the menu leaves the metapackage installed. The rest is the system half of
# the menu entry: the managed-policy directory the theme switch writes color.json into, and
# the first-run preferences (follow the system's light or dark setting, no terms dialog).
vendor_args=() vendor_sources=()
if ((browser)); then
  ppa_uri=https://ppa.launchpadcontent.net/xtradeb/apps/ubuntu
  install -m 0644 "$here/scripts/keys/xtradeb.gpg" "$stage/xtradeb.gpg"
  export PPA_SOURCES="Types: deb
URIs: $ppa_uri
Suites: $BASE_SERIES
Components: main
Architectures: $arch
Signed-By: /etc/apt/keyrings/xtradeb.gpg"
  vendor_args=(
    --setup-hook='mkdir -p "$1/etc/apt/preferences.d" && printf "Package: *\nPin: origin ppa.launchpadcontent.net\nPin-Priority: 400\n" > "$1/etc/apt/preferences.d/xtradeb"'
    --include=chromium
    --customize-hook='mkdir -p "$1/etc/apt/keyrings"'
    --customize-hook="upload $stage/xtradeb.gpg /etc/apt/keyrings/xtradeb.gpg"
    --customize-hook='chmod 0644 "$1/etc/apt/keyrings/xtradeb.gpg" && printf "%s\n" "$PPA_SOURCES" > "$1/etc/apt/sources.list.d/xtradeb.sources"'
    --customize-hook='install -d -m 0755 "$1/etc/chromium/policies/managed" "$1/usr/lib/chromium"'
    --customize-hook='echo '"'"'{"distribution":{"require_eula":false},"browser":{"theme":{"color_scheme":0,"color_scheme2":0}}}'"'"' > "$1/usr/lib/chromium/initial_preferences"'
  )
  vendor_sources=("deb $ppa_uri $BASE_SERIES main")

  # mise, Omarchy's developer-tool manager, which Omarchy preinstalls and Ubuntu's archive does
  # not carry, from mise's own apt repository (docs/6, choice 69): https://mise.jdx.dev/deb, suite
  # "stable", the source Debian's extrepo names for mise. The image gets the files the desktop packages'
  # oaxaca-mise-ensure writes through oaxaca-pkg-repo-add, byte for byte: the signing key
  # (scripts/keys/mise.gpg, from https://mise.jdx.dev/gpg-key.pub, fingerprint
  # 24853EC9F655CE80B48E6C3A8B81C9D17413A06D, the same key extrepo carries) and the deb822
  # sources entry. No pin: mise's apt repository carries only mise. apt then updates mise with the system.
  mise_uri=https://mise.jdx.dev/deb
  install -m 0644 "$here/scripts/keys/mise.gpg" "$stage/mise.gpg"
  export MISE_SOURCES="Types: deb
URIs: $mise_uri
Suites: stable
Components: main
Architectures: $arch
Signed-By: /etc/apt/keyrings/mise.gpg"
  vendor_args+=(
    --include=mise
    --customize-hook="upload $stage/mise.gpg /etc/apt/keyrings/mise.gpg"
    --customize-hook='chmod 0644 "$1/etc/apt/keyrings/mise.gpg" && printf "%s\n" "$MISE_SOURCES" > "$1/etc/apt/sources.list.d/mise.sources"'
  )
  vendor_sources+=("deb $mise_uri stable main")
fi

# mmdebstrap's --keyring sets apt's single Dir::Etc::Trusted file, so given several files only
# the last one counts (2026-10-16: with Ubuntu's, xtradeb's and mise's keys passed as three
# files, apt read only mise.gpg and refused the xtradeb PPA, NO_PUBKEY 82BB6851C64F6880). Its
# manual's answer for more than one archive is a directory holding every keyring, which apt reads
# as Dir::Etc::TrustedParts: Ubuntu's archive keyring plus the vendors' keys staged above.
keyring_dir="$stage/keyrings"
mkdir -p "$keyring_dir"
cp "$keyring" "$keyring_dir/ubuntu-archive-keyring.gpg"
for vendor_key in "$stage"/*.gpg; do
  if [[ -e $vendor_key ]]; then cp "$vendor_key" "$keyring_dir/"; fi
done

mkdir -p "$out_dir" "$apt_cache"
rm -f "$tmp"
echo "creating $out (profile $profile, our packages from $source) from $mirror ($BASE_SERIES, $BASE_SERIES-updates, $BASE_SERIES-security; $components)"
mmdebstrap \
  --mode=unshare \
  --variant=minbase \
  --architectures="$arch" \
  --keyring="$keyring_dir" \
  --aptopt='APT::Install-Recommends "true"' \
  --skip=essential/unlink \
  --setup-hook='mkdir -p "$1/var/cache/apt/archives/"' \
  --setup-hook="sync-in $apt_cache /var/cache/apt/archives/" \
  --setup-hook="upload $here/packages/base/apt-blocked-recommends.pref /etc/apt/preferences.d/zz-build-blocked-recommends" \
  --hook-dir=/usr/share/mmdebstrap/hooks/file-mirror-automount \
  "${includes[@]}" \
  "${vendor_args[@]}" \
  --essential-hook='printf "%s\n" "locales locales/default_environment_locale select en_US.UTF-8" "locales locales/locales_to_be_generated multiselect en_US.UTF-8 UTF-8" "tzdata tzdata/Areas select Etc" "tzdata tzdata/Zones/Etc select UTC" | chroot "$1" debconf-set-selections' \
  --customize-hook='echo "$DISTRO_ID" > "$1/etc/hostname"' \
  --customize-hook='printf "127.0.0.1\tlocalhost\n127.0.1.1\t%s\n::1\tlocalhost ip6-localhost ip6-loopback\n" "$DISTRO_ID" > "$1/etc/hosts"' \
  --customize-hook='rm -f "$1/etc/resolv.conf" && ln -s ../run/systemd/resolve/stub-resolv.conf "$1/etc/resolv.conf"' \
  --customize-hook='rm -f "$1/etc/apt/sources.list" "$1/etc/apt/apt.conf.d/99mmdebstrap" && printf "%s\n" "$UBUNTU_SOURCES" > "$1/etc/apt/sources.list.d/ubuntu.sources"' \
  --customize-hook='rm "$1/etc/apt/preferences.d/zz-build-blocked-recommends"' \
  --customize-hook='for p in gnome-shell gdm3 xdg-desktop-portal-gnome sudo-rs; do if grep -qx "Package: $p" "$1/var/lib/dpkg/status"; then echo "$p got in through Recommends: check apt-blocked-recommends.pref" >&2; exit 1; fi; done' \
  "${extra_hooks[@]}" \
  --customize-hook='chroot "$1" dpkg-query -W -f="\${Package}\t\${Version}\n" > "$1/manifest.tmp"' \
  --customize-hook="download /manifest.tmp $manifest" \
  --customize-hook='rm "$1/manifest.tmp"' \
  --customize-hook="sync-out /var/cache/apt/archives $apt_cache" \
  "$BASE_SERIES" "$tmp" \
  "deb $mirror $BASE_SERIES $components" \
  "deb $mirror $BASE_SERIES-updates $components" \
  "deb $security $BASE_SERIES-security $components" \
  "${vendor_sources[@]}" \
  "${our_sources[@]}"
# A package that build/ holds at a newer version than the image installed is a rebuild the image
# missed: apt took the archive's older version because the package is not on the profile's debs=
# list (crun and passt were missing from it until 2026-12-08). Only for the desktop and live
# profiles, the ones the ISO is made from (base and session leave most rebuilds out on purpose),
# and only for SOURCE=build: the published image takes whatever the published repository has.
if [[ $source == build && ( $profile == desktop || $profile == live ) ]]; then
  declare -A built=()
  for f in "$here"/build/*.deb; do
    [[ -f $f ]] || continue
    read -r name ver < <(dpkg-deb -W --showformat='${Package} ${Version}\n' "$f")
    if [[ -z ${built[$name]:-} ]] || dpkg --compare-versions "$ver" gt "${built[$name]}"; then built[$name]=$ver; fi
  done
  missed=()
  while IFS=$'\t' read -r name ver; do
    [[ -n ${built[$name]:-} ]] || continue
    if dpkg --compare-versions "$ver" lt "${built[$name]}"; then
      missed+=("$name: image has $ver, build/ has ${built[$name]}")
    fi
  done < "$manifest"
  if (( ${#missed[@]} )); then
    printf '!! %s\n' "${missed[@]}" >&2
    echo "!! the image missed these rebuilds: add each to debs= for PROFILE=$profile in $0 ($tmp kept)" >&2
    exit 1
  fi
fi
mv "$tmp" "$out"
"$here/scripts/apt-cache-prune.sh" "$apt_cache"
echo "done: $(du -h "$out" | cut -f1) $out ($(wc -l < "$manifest") packages, list in $manifest)"
