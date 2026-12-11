# Bêşop update key

`besop-update-signing.asc` is the public OpenPGP key that signs the Bêşop upgrade descriptions (`upgrades.yml`). Bêşop trusts only this key for updates. The same file is inside the image at `/usr/share/besop/besop-update-signing.asc`.

Fingerprint (ed25519):

    6A37 972B 8491 4EBE 6363  EB4F 78E4 9A0F 0866 ECE7

Check it yourself:

    gpg --show-keys --with-fingerprint update-key/besop-update-signing.asc

The private key is never part of this repository.
