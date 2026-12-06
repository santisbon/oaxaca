<!-- Generated from packages/facetimehd/README.md.in by scripts/render.py. Edit the .in file, not this one. -->
# facetimehd

The FaceTime HD webcam driver for Intel Macs, packaged for Oaxaca's repository as Omarchy v4.6.0 ships it: `facetimehd-dkms` (patjak/facetimehd at the commit Omarchy's recipe pins, with Omarchy's patch) and `facetimehd-firmware-fetcher` (Omarchy's fetcher of the firmware from Apple). The desktop's hardware setup installs both on a Mac with the camera; under Secure Boot the DKMS module loads only once the Machine Owner Key that signs it is enrolled, and the desktop walks the user through that at the first login.

| Path | What |
|---|---|
| `upstream` | the commit tarball's URL and SHA-256 |
| `debian/patches/` | Omarchy's patch that clears the PCI driver data when a probe fails |
| `debian/facetimehd-dkms.dkms` | the DKMS configuration, without the keys dkms no longer reads |
| `debian/extra/facetimehd-firmware-fetcher` | Omarchy's fetcher, asking dpkg instead of pacman whether a package owns a firmware file |
| `debian/facetimehd-firmware-fetcher.service`, `.postinst`, `.prerm` | its service, which the hardware setup enables, and the removal steps of Omarchy's recipe |
