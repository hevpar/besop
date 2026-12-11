# Têkilî in Bêşop

Bêşop contains the desktop version of Têkilî. It is built from the source in <https://github.com/hevpar/tekili>, tag `tekili-7.1.3-39506`, with one change:

* `0001-…patch`: if the file `/etc/tekili/system-tor` exists, Têkilî starts no own Tor and uses the SOCKS port of the system Tor instead. The file names the port (loopback only) and the system user that must own it (`debian-tor`). If the file is invalid or the port does not answer as SOCKS5 from that owner, Têkilî stays offline (fail-closed). Bêşop ships this file (patch 0005 to 0007).

## Building the package

1. Check out `tekili-7.1.3-39506`, apply the patch with `git am`, and build the desktop package as described in the Têkilî repository (`./gradlew :desktop:packageDeb` in `apps/multiplatform`, Java 17, on Ubuntu or Linux Mint).
2. Convert it for Debian: `tekili/package-for-besop.sh <tekili_7.1.3-1_amd64.deb> <folder>`. This changes one dependency name and adds `libjpeg.so.8` from the Ubuntu package `libjpeg-turbo8` next to the bundled Java runtime, and writes the checksum to `scripts/tekili-package.sha256`.

The package in the image is identified by the checksum in `scripts/tekili-package.sha256`. The desktop build is not bit-for-bit reproducible, so a package you build yourself will have a different checksum.

## Licenses

Têkilî is based on SimpleX Chat and licensed under the AGPL-3.0. The chat core in the package comes from SimpleX Chat 7.1.2 (source: tag `v7.1.2` in the Têkilî repository). The package also contains a Java runtime from OpenJDK 17 (GPL-2.0 with the Classpath Exception) and `libjpeg.so.8` from libjpeg-turbo (IJG and BSD licenses). See [SOURCE-OFFER.txt](../SOURCE-OFFER.txt) for how to get the source code.
