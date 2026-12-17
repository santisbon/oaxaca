#!/usr/bin/env bash
# upstream-check.sh: fail when a packaged third-party program has a newer upstream release than
# the version this repository builds.
#
# Anatomy: this script runs curl, python3 (to read the JSON answer), sed and dpkg. For every package directory whose upstream
# file sets RELEASES=<owner>/<repo> (today packages/asusctl, packages/disktree, packages/fantasi, packages/flowtunes, packages/folio, packages/gliff, packages/iphonebridge, packages/local-ai, packages/localsend, packages/owe, packages/qtengine, packages/speedtest, packages/superwhisper, packages/themes-backgrounds, packages/themes-intros, packages/themes-loops and packages/ttfx), it asks GitHub's REST API for that
# repository's latest release (GET /repos/<owner>/<repo>/releases/latest, which skips drafts and
# pre-releases), drops a leading "v" from the release's tag, and compares the result with the
# upstream part of the first version in the package's rendered debian/changelog, or for a
# release .deb published unchanged (DEB=, today packages/iphonebridge) the version in the .deb's
# file name (dpkg --compare-versions). A newer release fails the check and prints what to update.
# Why: these packages repackage a project's release, and nothing else would notice a new one.
# LocalSend receives files over the network, so a fix release left unpackaged matters.
# GitHub allows 60 unauthenticated API requests an hour per address; with GITHUB_TOKEN or
# GH_TOKEN in the environment (CI sets one), or else the token of a logged-in GitHub CLI
# ("gh auth token", as on the workstation), the request is authenticated (5000 an hour). The
# unauthenticated quota ran out during a release on 2026-10-17 (HTTP 403 for every package).
#
#
# The second check is for the Ubuntu source packages this repository rebuilds with a patch: every
# package directory whose upstream file sets DSC= to a Launchpad source file
# (https://launchpad.net/ubuntu/+archive/primary/+sourcefiles/<source>/<version>/..., today
# packages/plymouth, packages/calamares, packages/passt, packages/uwsm and packages/wireplumber).
# It asks Launchpad's API which versions of <source> are published in the base series
# (getPublishedSources on the primary archive, status Published) and fails when the release, -updates or -security pocket has a
# version above <version>, the one the rebuild starts from. Why: the rebuild's version (<version> plus
# "<distro id><n>") ranks below Ubuntu's next upload, so apt replaces the rebuild with Ubuntu's
# package once that upload is published, keeping Oaxaca's fix only if Ubuntu's upload carries it
# (docs/1, Version scheme). After the base series' release (stonking, 2026-10-15) such an upload
# is a stable update in -updates or -security. A version only in -proposed is reported and does
# not fail: apt does not install from -proposed.
#
# The same Launchpad check covers a Debian source package this repository rebuilds in place of
# the base series' older one (today packages/crun): its upstream file sets UBUNTU_BASE=<version>,
# the version of <source> the base series had when the rebuild was added, and the check fails
# when the release, -updates or -security pocket has a version above it. Why: an Ubuntu upload
# either outranks the rebuild, so apt replaces it, or changes the package the rebuild was made to
# replace; either way the reason the rebuild exists (its README) needs checking again.
#
# The third check is for those Debian rebuilds: every package directory whose upstream file sets
# DSC= to a file in Debian's pool (https://deb.debian.org/debian/pool/<area>/<x>/<source>/
# <source>_<version>.dsc). It asks the Debian archive's madison API
# (https://api.ftp-master.debian.org/madison, suite unstable, source only) for <source>'s version
# and fails when unstable has a version above <version>. Why: nothing else notices a new Debian
# upload, and the rebuild should follow Debian's fixes.
#
# Usage: scripts/upstream-check.sh        (make upstream-check; the weekly CI workflow
#                                          .github/workflows/upstream-check.yml)
# Exit:  0 every package is current, 1 a newer release, Ubuntu upload or Debian upload exists,
#        2 GitHub, Launchpad or the Debian archive could not be asked
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
cd "$here"
# shellcheck source=/dev/null
source distro.conf

token=${GITHUB_TOKEN:-${GH_TOKEN:-}}
if [[ -z $token ]] && command -v gh >/dev/null; then
  token=$(gh auth token 2>/dev/null || true)
fi
auth=(); [[ -n $token ]] && auth=(-H "Authorization: Bearer $token")

status=0
for upstream in packages/*/upstream; do
  releases=$(sed -n 's/^RELEASES=//p' "$upstream")
  [[ -n $releases ]] || continue
  dir=$(dirname "$upstream")
  deb=$(sed -n 's/^DEB=//p' "$upstream")
  if [[ -n $deb ]]; then
    ours=$(basename "$deb" | cut -d_ -f2)
    todo="Point DEB= at the new release's .deb, update SHA256=, make build PKG=$dir"
  else
    ours=$(sed -n '1s/^[^(]*(\([^)]*\)).*/\1/p' "$dir/debian/changelog")
    todo="Update the version and the SHA-256s in $upstream, add a changelog entry, make build PKG=$dir"
  fi
  ours=${ours#*:}; ours=${ours%-*}
  if ! latest=$(curl -fsSL "${auth[@]}" -H 'Accept: application/vnd.github+json' \
      "https://api.github.com/repos/$releases/releases/latest" |
      python3 -c 'import json, sys; print(json.load(sys.stdin).get("tag_name", ""))' 2>/dev/null); then
    echo "!! $(basename "$dir"): could not ask GitHub for $releases's latest release" >&2
    status=2; continue
  fi
  latest=${latest#v}
  if [[ -z $latest ]]; then
    echo "!! $(basename "$dir"): GitHub's answer for $releases had no tag_name" >&2
    status=2; continue
  fi
  if dpkg --compare-versions "$latest" gt "$ours"; then
    echo "!! $(basename "$dir"): $releases released $latest; this repository builds $ours."
    echo "   $todo"
    ((status == 2)) || status=1
  else
    echo "-- $(basename "$dir"): $ours is current ($releases's latest release is $latest)"
  fi
done

# The rebuilt Ubuntu source packages (see the header).
for upstream in packages/*/upstream; do
  dsc=$(sed -n 's/^DSC=//p' "$upstream")
  dir=$(dirname "$upstream")
  ubuntu_base=$(sed -n 's/^UBUNTU_BASE=//p' "$upstream")
  if [[ $dsc == https://launchpad.net/ubuntu/+archive/primary/+sourcefiles/* ]]; then
    rest=${dsc#https://launchpad.net/ubuntu/+archive/primary/+sourcefiles/}
    source=${rest%%/*}; base=${rest#*/}; base=${base%%/*}
  elif [[ $dsc == https://deb.debian.org/debian/pool/* && -n $ubuntu_base ]]; then
    source=$(basename "$dsc"); source=${source%%_*}; base=$ubuntu_base
  else
    continue
  fi
  query="https://api.launchpad.net/devel/ubuntu/+archive/primary?ws.op=getPublishedSources&exact_match=true&status=Published"
  query+="&source_name=$source&distro_series=https://api.launchpad.net/devel/ubuntu/$BASE_SERIES"
  # One "<version> <pocket>" line per publication.
  if ! published=$(curl -fsSL "$query" |
      python3 -c 'import json, sys; [print(e["source_package_version"], e["pocket"]) for e in json.load(sys.stdin)["entries"]]' 2>/dev/null); then
    echo "!! $(basename "$dir"): could not ask Launchpad for $source in $BASE_SERIES" >&2
    status=2; continue
  fi
  newer=""; proposed=""
  while read -r version pocket; do
    [[ -n $version ]] || continue
    dpkg --compare-versions "$version" gt "$base" || continue
    if [[ $pocket == Proposed ]]; then proposed+=" $version"; else newer+=" $version ($pocket)"; fi
  done <<< "$published"
  if [[ -n $newer && -n $ubuntu_base ]]; then
    echo "!! $(basename "$dir"): Ubuntu published $source${newer} in $BASE_SERIES, above $base, the version this repository's Debian rebuild replaces."
    echo "   Check whether the rebuild is still needed ($dir/README.md says why it exists) and whether apt now prefers Ubuntu's version;"
    echo "   then set UBUNTU_BASE= in $upstream to the newest version, or drop the rebuild"
    ((status == 2)) || status=1
  elif [[ -n $newer ]]; then
    echo "!! $(basename "$dir"): Ubuntu published $source${newer} in $BASE_SERIES; this repository rebuilds $base with its own patch."
    echo "   apt now prefers Ubuntu's version. Check whether that upload carries the patch in $dir/debian/patches;"
    echo "   if not, rebase: point DSC= and SHA256= in $upstream at the new .dsc, add a changelog entry, make build PKG=$dir"
    ((status == 2)) || status=1
  else
    echo "-- $(basename "$dir"): $base is Ubuntu's newest $source in $BASE_SERIES${proposed:+ (in -proposed:$proposed)}"
  fi
done

# The rebuilt Debian source packages (see the header).
for upstream in packages/*/upstream; do
  dsc=$(sed -n 's/^DSC=//p' "$upstream")
  [[ $dsc == https://deb.debian.org/debian/pool/* ]] || continue
  dir=$(dirname "$upstream")
  name=$(basename "$dsc" .dsc); source=${name%%_*}; base=${name#*_}
  if ! latest=$(curl -fsSL "https://api.ftp-master.debian.org/madison?package=$source&s=unstable&a=source&f=json" |
      python3 -c 'import json, sys; print(" ".join(v for e in json.load(sys.stdin) for s in e.values() for u in s.values() for v in u))' 2>/dev/null); then
    echo "!! $(basename "$dir"): could not ask the Debian archive for $source in unstable" >&2
    status=2; continue
  fi
  if [[ -z $latest ]]; then
    echo "!! $(basename "$dir"): the Debian archive lists no $source source package in unstable" >&2
    status=2; continue
  fi
  newer=""
  for version in $latest; do
    if dpkg --compare-versions "$version" gt "$base"; then newer+=" $version"; fi
  done
  if [[ -n $newer ]]; then
    echo "!! $(basename "$dir"): Debian unstable has $source${newer}; this repository rebuilds $base."
    echo "   Point DSC= and SHA256= in $upstream at the new .dsc, add a changelog entry, make build PKG=$dir"
    ((status == 2)) || status=1
  else
    echo "-- $(basename "$dir"): $base is Debian unstable's newest $source"
  fi
done
exit "$status"
