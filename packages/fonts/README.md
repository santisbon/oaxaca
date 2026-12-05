<!-- Generated from packages/fonts/README.md.in by scripts/render.py. Edit the .in file, not this one. -->
# oaxaca-fonts

The font family the Oaxaca desktop asks for by name and Ubuntu's archive does not carry: roadmap step 6. The desktop shell, the terminal and the editor configuration ported from Omarchy name "JetBrainsMono Nerd Font" (JetBrains Mono patched with icon glyphs by the Nerd Fonts project; the icons in the shell's bar and menus come from that font). Ubuntu's archive has `fonts-jetbrains-mono` (no icon glyphs), so this package ships the four TTF files Omarchy's recipe installs (`omacom/omarchy-pkgs`, `pkgbuilds/ttf-jetbrains-mono-nerd-basic/PKGBUILD`, read on 2026-10-10). The iA Writer fonts it also shipped until 3.5.1+ia20261002 are gone: Omarchy v4.6.0 stopped installing them, and nothing in the desktop names them.

The package name follows the policy's row for packages we own (`oaxaca-fonts`), and the version `3.5.1+nerd1-0oaxaca1` follows the row for third-party software we package from source: the upstream part names the Nerd Fonts release (3.5.1), `+nerd1` keeps it above `3.5.1+ia20261002`, and `-0oaxaca1` marks a package never in Debian.

| Installed path | What |
|---|---|
| `/usr/share/fonts/truetype/oaxaca/JetBrainsMonoNerdFont-{Regular,Bold,Italic,BoldItalic}.ttf` | the four "basic" faces of JetBrains Mono Nerd Font, Nerd Fonts 3.5.1 (JetBrains Mono 2.304 underneath) |
| `/usr/share/doc/oaxaca-fonts/copyright` | the SIL Open Font License text in full, with the copyright holders |

Debian puts a package's TrueType fonts under `/usr/share/fonts/truetype/<package>/`; fontconfig's own file trigger on `/usr/share/fonts` rebuilds the font cache when dpkg unpacks the files, so this package ships no fontconfig snippet and no maintainer script.

Where the files come from, and how the build fetches them:

| File in this directory | What |
|---|---|
| `upstream` | `FILES=sources.list`: tells `scripts/build.sh` to assemble the orig tarball from a list of files instead of downloading one tarball |
| `sources.list` | one `<url> <sha256>` line: the Nerd Fonts 3.5.1 release zip `JetBrainsMono.zip` (its SHA-256 is the one Omarchy's recipe records, and matched the download on 2026-10-10) |
| `debian/rules` | unzips the four faces out of `JetBrainsMono.zip` at build time (so `unzip` is a build dependency) and installs them |

`make build PKG=packages/fonts` downloads the zip into `build/oaxaca-fonts-3.5.1+nerd1-files/`, checks its SHA-256, packs it into `build/oaxaca-fonts_3.5.1+nerd1.orig.tar.gz`, and builds from that tarball plus `debian/`. Like `packages/quickshell`, this directory holds no font files itself.

License: the JetBrains Mono Nerd Font files are under the SIL Open Font License 1.1 with no Reserved Font Name (the zip's `OFL.txt`; Nerd Fonts labels that license "OFL-1.1-no-RFN").
