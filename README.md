# Bêşop

Bêşop ("without a trace") is a live system that runs from a USB stick, in Kurmanji. It is published by Hevpar, a small group that makes free software in the Kurdish language. Bêşop was developed and is published by Senar Zagros.

Bêşop is based on [Tails](https://tails.net) 7.17. **Bêşop is not made by the Tails project and is not endorsed by it.** Tails is a trademark of its owners; the name is used here only to say what Bêşop is built on.

## Status: test version

This is a test version. Please read this before you use it:

* Large parts of the system are in Kurmanji (Welcome Screen, Tails tools, LibreOffice, spell checking). Some parts of the desktop (GNOME) and Tor Browser are still in English.
* The Kurmanji translation is a first draft and needs review by native speakers.
* 7.17+besop4 is the first version that is published as an image.
* Têkilî in the image is the desktop version 7.1.3 (build 39506) with one Bêşop patch: it uses the system Tor instead of starting its own (`tekili/`).
* Peyv 0.10.4 is in the image: a Kurmanji document editor with offline spell checking, by Merg, a developer of Hevpar, licensed under GPL-3.0-or-later. It runs without network access. Its sandbox stays on and it adds no setuid program. Some parts of the Peyv interface still show Turkish labels; this will be fixed in a later version.
* Bêşop has its own automatic upgrades (see [Updates](#updates)). Bêşop gets security fixes from Tails only when Hevpar publishes a new version. The Tails security check and the error report (WhisperBack) are switched off. **An outdated Bêşop is not safe.**
* The upgrade path was tested in a virtual machine only, with a test address. The first real upgrade will be the one after 7.17+besop4. Until then it is not proven that it works on every stick; if it fails, write the new image to the stick by hand.
* The build of the image has not been shown to be bit-for-bit reproducible.

## What Bêşop changes

The security core of Tails stays **unchanged**: forced Tor, firewall, amnesia, AppArmor, MAC address anonymization, Persistent Storage encryption and Tor Browser. `scripts/check-core-unchanged.sh` checks this on the source tree and `scripts/check-image.sh` on the finished image.

Changes, as a series of patches on the signed Tails tag `7.17` (`patches/`):

| Patch | Change |
|---|---|
| 0001 | Electrum, Audacity and Brasero removed; services that contact the Tails servers disabled (security check, error reporting) |
| 0002 | Five languages on the Welcome Screen with Kurmanji as default (German, English, French, Turkish), Kurmanji translation, spell checking and LibreOffice language pack |
| 0003, 0004 | Name and appearance, visible system name |
| 0005 to 0007 | Têkilî launcher and a switch that makes Têkilî use the system Tor (port 9050); the port must be owned by `debian-tor` |
| 0008, 0009 | Welcome Screen and the `en_US` catalogue use the product name |
| 0010 | Têkilî starts with software rendering |
| 0011 | Own look: wallpaper, icons, colours and pictures (sources in `design/`), the name everywhere |
| 0012 | Clearer everyday Kurmanji in the system tools |
| 0013 | Kurdish is named after the parts of Kurdistan, never after a state: a "Kurdistan" group for formats, keyboards "Kurdî (Bakur / Başûr / Rojhilat / Rojava, …)" |
| 0014 | Same order as Tails: "Kurdî - Bakur" in the language list, "Bakur - Kurdî" in the formats list |
| 0015 | Written offer for the source code in `/usr/share/doc/besop/SOURCE-OFFER.txt` (same text as [SOURCE-OFFER.txt](SOURCE-OFFER.txt)) |
| 0016 | Version `7.17+besop3` |
| 0017 | Own update channel: address `hevpar.github.io/besop`, product name `Besop` and the Bêşop update key |
| 0018 | Onion fallback for the upgrade description |
| 0019 | The update check is switched on again |
| 0020 | Changelog entry for the automatic upgrades |
| 0021 | One changelog entry on top of Tails 7.17 (the build needs exactly one) |
| 0022 | Peyv editor: launcher, menu entry and build hook. The launcher keeps Peyv's data in the Persistent folder when the Persistent Storage is unlocked and its feature "Persistent Folder" is turned on. The hook checks the package, keeps only one Peyv menu entry and removes the setuid bit from the Chromium sandbox helper |
| 0023 | Version `7.17+besop4` with Peyv 0.10.4: changelog and written source offer |

The Têkilî package in the image is added as a separate commit by `scripts/apply.sh` and is identified by its checksum in `scripts/tekili-package.sha256`. It is built from the tag `tekili-7.1.3-39506` of <https://github.com/hevpar/tekili> with the patch in `tekili/` and then converted with `tekili/package-for-besop.sh` (see [tekili/README.md](tekili/README.md)).

The Peyv package is added the same way, as a separate commit, and is identified by its checksum in `scripts/peyv-package.sha256` (`peyv_0.10.4-1_amd64.deb`). Its source is in <https://github.com/hevpar/peyv> and in the source archive of the release (see [Source code](#source-code)).

## Building

You need a machine that can build Tails. Follow the official Tails build instructions for version 7.17. Then:

```sh
git clone git://git.tails.net/tails.git tails   # address from the Tails build instructions
cd tails && git fetch --tags
# import the Tails signing key A490D0F4D311A4153E2BB7CADBB802B258ACD84F into your keyring first
cd ..
besop/scripts/apply.sh tails [tekili_<version>_amd64.deb] [peyv_<version>_amd64.deb]
```

`apply.sh` verifies the signature of the tag `7.17` against the full fingerprint of the Tails signing key, checks that the tag points to the recorded commit (`scripts/tag-7.17.sha1`), creates the branch `besop-7.17`, applies the patches, adds the packages you name (only with the checksums in `scripts/tekili-package.sha256` and `scripts/peyv-package.sha256`) and finally runs `check-core-unchanged.sh`. It stops on every error. Then build the image as described in the Tails build instructions.

The pictures are generated from `design/generate.py`; `design/render.sh <tails-source-tree>` puts them in place (needs Inkscape, ImageMagick and the Archivo typeface).

## Checking a downloaded image

1. The packed image is larger than the 2 GiB that GitHub accepts per file. It is therefore split into two parts on the release page: `besop-amd64-7.17+besop4.img.xz.001` and `besop-amd64-7.17+besop4.img.xz.002`. Download both into the same folder. The checksums of the two parts are in the file `SHA256SUMS` on the release page.

2. Join the parts and unpack the image.

   Linux and macOS (needs `xz`):

   ```sh
   cat besop-amd64-7.17+besop4.img.xz.001 besop-amd64-7.17+besop4.img.xz.002 | xz -d > besop-amd64-7.17+besop4.img
   ```

   Windows: install 7-Zip, right-click the file `besop-amd64-7.17+besop4.img.xz.001` and choose "Extract here". 7-Zip joins the parts by itself. Then unpack the resulting file `besop-amd64-7.17+besop4.img.xz` the same way.

3. Compare the SHA-256 checksum of the unpacked image:

   ```sh
   sha256sum besop-amd64-7.17+besop4.img
   ```

   On macOS use `shasum -a 256 besop-amd64-7.17+besop4.img`, on Windows `certutil -hashfile besop-amd64-7.17+besop4.img SHA256`.

   Expected for `7.17+besop4`: `b8a6522a5df1552ea24026d5cc2363b688090bf04b202ccbcfd3b064e58ed343`

4. Optionally compare the security core with the original Tails 7.17 image (needs `mtools` and `squashfs-tools`, no root):

   ```sh
   scripts/check-image.sh besop-amd64-7.17+besop4.img tails-amd64-7.17.img with-tekili with-peyv
   ```

   The check extracts the core files from both images and compares them. Only additional spell checking links and two lines of text on the Tor Browser start page may differ. The AppArmor profiles of LibreOffice come from the Debian package and are checked on their own when a Debian security update has brought a newer LibreOffice: they must match the checksums in `scripts/pinned-image.sha256`. The check also looks at Peyv (program, launcher without `--no-sandbox`, exactly one menu entry, Chromium sandbox helper without setuid bit, licenses) and makes sure that the image contains no setuid or setgid file that the original does not contain. It copies the file systems of both images into a temporary folder and needs several gigabytes of free space there; set `TMPDIR` to use another folder.

The image itself is not part of this repository; it is published as a release file.

## Updates

Bêşop uses the upgrader of Tails (incremental upgrades, described in `upgrades.yml` with a detached OpenPGP signature), but with its own address, its own product name and its own key.

* After the start, as soon as Tor is connected, Bêşop asks through Tor for `https://hevpar.github.io/besop/upgrade/v2/Besop/<running version>/amd64/stable/upgrades.yml`. If that fails, it tries once the same paths under `http://hevparu4mqbopmlxe5dme4neyxdvmrsxcgtrt6zteglqv2i7drwwg7id.onion/besop/` (plain http is allowed only for v3 onion addresses, and still only through Tor).
* The only key that is trusted for updates is the Bêşop update key, fingerprint `6A37 972B 8491 4EBE 6363 EB4F 78E4 9A0F 0866 ECE7` (ed25519), stored in the image at `/usr/share/besop/besop-update-signing.asc`. The Tails signing key does not count for updates. No key is fetched from the network.
* Upgrades of Tails are never offered (own address, own product name, own key).
* The update file itself is downloaded through Tor from the release files of `hevpar/besop` on GitHub. It is trusted because its size and SHA-256 checksum are in the signed description.
* The button "Check for upgrades" in the About window is available again.
* Still switched off: the Tails security check and the error report (WhisperBack).

To check the key, compare the file `update-key/besop-update-signing.asc` in this repository with the fingerprint above:

```sh
gpg --show-keys --with-fingerprint update-key/besop-update-signing.asc
```

Limits:

* GitHub sees the requests coming from the Tor network (not the IP address of the user).
* Whoever holds the update key could push an update to all sticks. For this reason the key is never in the repository.
* The key has no expiry date and cannot be revoked inside the image. A new key would need a newly written image or an update signed with the old key.
* The onion address is a fallback for the description only. The update file itself comes from GitHub. If GitHub cannot be reached through Tor, the upgrade fails with an error message and nothing is changed.
* The description carries no date. Whoever controls the address `hevpar.github.io` (or the connection to it) could keep delivering an older, validly signed description, so that a stick does not learn about an update. The onion address is asked only when the first address fails. They could not make a stick install anything that is not signed.
* Bêşop gets security fixes from Tails only when Hevpar publishes a new version.
* A build takes the Debian security updates of the build day (the same rule as in the Tails build). For this reason some Debian packages in the image are newer than in Tails 7.17, for example the kernel and LibreOffice. The file `.packages` in the source archive lists every package with its version.

## Source code

Everything Bêşop changes is in this repository. Each release also has a source archive `besop-<version>-source.tar` (for this version `besop-7.17+besop4-source.tar`) with the Tails source tree including the Bêşop patches, the Têkilî and SimpleX Chat sources, the Peyv source, and the list of all packages in the image with their versions. Peyv runs on the unchanged official Electron runtime 45.7.0, which contains Chromium and an FFmpeg library under the LGPL; their source is published by the Electron and Chromium projects (<https://github.com/electron/electron/tree/v45.7.0> and the Chromium and FFmpeg revisions named there). Electron itself is under the MIT license. The Debian packages themselves are available in source form from <https://snapshot.debian.org>. Not in the archive and not on snapshot.debian.org: the packages that Tails builds itself (their sources are in the Tails APT repository, the build manifest in the archive names the snapshots), and the Java runtime and libjpeg inside the Têkilî package, which come from the Ubuntu source packages `openjdk-17` and `libjpeg-turbo` (exact versions in `SOURCES.txt` inside the archive). In addition, Hevpar gives a written offer for the complete corresponding source code for at least three years: see [SOURCE-OFFER.txt](SOURCE-OFFER.txt), which is also inside the image.

## Threat model

See [THREAT-MODEL.md](THREAT-MODEL.md): what Bêşop protects and what it does not.

## License

Bêşop is free software under the GNU General Public License v3.0, the same license as Tails. See [LICENSE](LICENSE). The Kurmanji translation in `translation/ku.po` is based on the Tails user interface strings (GPL-3.0-or-later). Têkilî is licensed under the AGPL-3.0 and has its own repository. Peyv is licensed under the GPL-3.0-or-later.

## Contact

* Website: <https://hevpar.github.io>
* E-mail: hevpar@protonmail.com

Please report security problems by e-mail and not in public issues.

## Kurmancî

Bêşop sîstemeke zindî ye ku ji bîra USB dixebite, bi Kurmancî. Li ser bingeha Tails 7.17 ava bûye, lê ne ji aliyê projeya Tails ve hatiye çêkirin. Beşa ewlehiyê ya Tails (Tor, dîwarê agir, bêşopî, şîfrekirina Depoya Daîmî) nehatiye guhertin. Ev guhertoyeke ceribandinê ye: hin beşên sîstemê hîn bi Îngilîzî ne û wergera Kurmancî divê were kontrolkirin. Bêşop nûkirinên xwe yên otomatîk hene: guhertoyên nû bi rêya Tor têne pêşniyar kirin, lê çareseriyên ewlehiyê yên Tails tenê bi guhertoyeke nû ya Hevpar digihîjin. Mifteya nûkirinê di peldanka update-key de ye. Lîsans: GPL-3.0. Koda çavkaniyê: ev depo, arşîva çavkaniyê li ser rûpela guhertoyê û soza nivîskî di SOURCE-OFFER.txt de.
