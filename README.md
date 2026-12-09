# Bêşop

Bêşop ("without a trace") is a live system that runs from a USB stick, in Kurmanji. It is published by Hevpar, a small group that makes free software in the Kurdish language.

Bêşop is based on [Tails](https://tails.net) 7.17. **Bêşop is not made by the Tails project and is not endorsed by it.** Tails is a trademark of its owners; the name is used here only to say what Bêşop is built on.

## Status: test version

This is a test version. Please read this before you use it:

* Large parts of the system are in Kurmanji (Welcome Screen, Tails tools, LibreOffice, spell checking). Some parts of the desktop (GNOME) and Tor Browser are still in English.
* The Kurmanji translation is a first draft and needs review by native speakers.
* The version number shown inside the system is still `7.17+besop1`; the release is `7.17+besop2`.
* Automatic upgrades and the Tails security check are switched off, because they would fetch Tails upgrades. You have to install new Bêşop versions yourself. **An outdated Bêşop is not safe.**
* The build of the image has not been shown to be bit-for-bit reproducible.

## What Bêşop changes

The security core of Tails stays **unchanged**: forced Tor, firewall, amnesia, AppArmor, MAC address anonymization, Persistent Storage encryption and Tor Browser. `scripts/check-core-unchanged.sh` checks this on the source tree and `scripts/check-image.sh` on the finished image.

Changes, as a series of patches on the signed Tails tag `7.17` (`patches/`):

| Patch | Change |
|---|---|
| 0001 | Electrum, Audacity and Brasero removed; services that contact the Tails servers disabled (upgrade check, security check, error reporting) |
| 0002 | Version `7.17+besop1`, five languages on the Welcome Screen with Kurmanji as default (German, English, French, Turkish), Kurmanji translation, spell checking and LibreOffice language pack |
| 0003, 0004 | Name and appearance, visible system name |
| 0005 to 0007 | Têkilî launcher and a switch that makes Têkilî use the system Tor (port 9050); the port must be owned by `debian-tor` |
| 0008, 0009 | Welcome Screen and the `en_US` catalogue use the product name |
| 0010 | Têkilî starts with software rendering |
| 0011 | Own look: wallpaper, icons, colours and pictures (sources in `design/`), the name everywhere |
| 0012 | Kurdish is named after the parts of Kurdistan, never after a state: "Kurdî (Bakur)" on the Welcome Screen, a "Kurdistan" group for formats, keyboards "Kurdî (Bakur / Başûr / Rojhilat / Rojava, …)" |

The Têkilî package in the image is added as a separate commit by `scripts/apply.sh` and is identified by its checksum in `scripts/tekili-package.sha256`.

## Building

You need a machine that can build Tails. Follow the official Tails build instructions for version 7.17. Then:

```sh
git clone git://git.tails.net/tails.git tails   # address from the Tails build instructions
cd tails && git fetch --tags
# import the Tails signing key A490D0F4D311A4153E2BB7CADBB802B258ACD84F into your keyring first
cd ..
besop/scripts/apply.sh tails [tekili_<version>_amd64.deb]
```

`apply.sh` verifies the signature of the tag `7.17` against the full fingerprint of the Tails signing key, checks that the tag points to the recorded commit (`scripts/tag-7.17.sha1`), creates the branch `besop-7.17`, applies the patches and finally runs `check-core-unchanged.sh`. It stops on every error. Then build the image as described in the Tails build instructions.

The pictures are generated from `design/generate.py`; `design/render.sh <tails-source-tree>` puts them in place (needs Inkscape, ImageMagick and the Archivo typeface).

## Checking a downloaded image

1. Compare the SHA-256 checksum of the image with the value published on the release page and on <https://hevpar.github.io>:

   ```sh
   sha256sum besop-amd64-7.17+besop2.img
   ```

   Expected for `7.17+besop2`: `d091ec6ff01df343836c107547dcc7089cec60d5a88301cf8691e8190481a251`

2. Optionally compare the security core with the original Tails 7.17 image (needs `mtools` and `squashfs-tools`, no root):

   ```sh
   scripts/check-image.sh besop-amd64-7.17+besop2.img tails-amd64-7.17.img with-tekili
   ```

   The check extracts the core files from both images and compares them. Only additional spell checking links and two lines of text on the Tor Browser start page may differ.

The image itself is not part of this repository; it is published as a release file.

## Threat model

See [THREAT-MODEL.md](THREAT-MODEL.md): what Bêşop protects and what it does not.

## License

Bêşop is free software under the GNU General Public License v3.0, the same license as Tails. See [LICENSE](LICENSE). The Kurmanji translation in `translation/ku.po` is based on the Tails user interface strings (GPL-3.0-or-later). Têkilî is licensed under the AGPL-3.0 and has its own repository.

## Contact

* Website: <https://hevpar.github.io>
* E-mail: hevpar@protonmail.com

Please report security problems by e-mail and not in public issues.

## Kurmancî

Bêşop sîstemeke zindî ye ku ji bîra USB dixebite, bi Kurmancî. Li ser bingeha Tails 7.17 ava bûye, lê ne ji aliyê projeya Tails ve hatiye çêkirin. Beşa ewlehiyê ya Tails (Tor, dîwarê agir, bêşopî, şîfrekirina Depoya Daîmî) nehatiye guhertin. Ev guhertoyeke ceribandinê ye: hin beşên sîstemê hîn bi Îngilîzî ne û wergera Kurmancî divê were kontrolkirin. Nûkirinên otomatîk girtî ne, ji ber vê yekê guhertoyên nû bi xwe saz bike. Lîsans: GPL-3.0.
