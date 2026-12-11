# Bêşop: threat model

This applies to Bêşop 7.17+besop4 (live system based on Tails 7.17) and to the Têkilî messenger and the Peyv editor included in it. It describes what Bêşop protects, against whom, and where the protection ends. Any difference between this document and the code is a bug.

## 1. What is protected

| Asset | Example |
|---|---|
| Content of files and messages | documents, photos, chats |
| Who talks to whom (metadata) | sender, recipient, time |
| Location and identity on the network | the user's IP address |
| No traces on the computer | nothing is left on the hard disk of the computer that was used |
| Keys and stored data | stay on the stick, encrypted |

## 2. Attackers and protection

### 2.1 Whoever runs the servers (Têkilî/SimpleX servers, also their operators)
* They only see encrypted data, no names, no contents, no contact lists (SimpleX protocol, end-to-end encryption).
* They can delete or hold back messages; availability is not protected.

### 2.2 Whoever watches the network (provider, Wi-Fi, state on the wire)
* Everything goes through Tor; the Tails firewall enforces this and Bêşop does not change it. An observer sees "uses Tor", not where to.
* Tor bridges (a Tails feature) can also hide the use of Tor in part.
* **Not protected:** the fact that Tor is used, without a bridge; a global observer who sees both ends of Tor at the same time (timing correlation). This is a limit of Tor itself.

### 2.3 Whoever finds or steals a switched-off stick (without the passphrase)
* The Persistent Storage is encrypted with LUKS2 (Tails feature, unchanged). Without the passphrase nothing can be read.
* The protection depends on the **strength of the passphrase**. Use a passphrase of at least six words.

### 2.4 Whoever examines the computer later
* Bêşop runs in memory. After shutdown nothing is left on the hard disk (Tails amnesia; memory is overwritten at shutdown).
* Têkilî data is only stored in the Persistent Storage on the stick, never on the computer's hard disk.

### 2.5 Future quantum computers ("store now, decrypt later")
* SimpleX direct chats use post-quantum key exchange (sntrup761); SimpleX groups do not.
* **Not protected:** Tor itself is not yet quantum-safe. A later quantum attacker could break recorded Tor connections and learn **metadata** (which server, when).

### 2.6 Updates (automatic upgrades)
* Bêşop checks for upgrades through Tor at `https://hevpar.github.io/besop/` and, if that fails, once at the onion address of Hevpar. The upgrade description is accepted only with a valid signature of the Bêşop update key (fingerprint `6A37 972B 8491 4EBE 6363 EB4F 78E4 9A0F 0866 ECE7`, stored in the image). The Tails signing key does not count, no key is fetched from the network, and Tails upgrades are never offered. The update file is downloaded from the GitHub release files of `hevpar/besop`; its size and SHA-256 checksum come from the signed description.
* **Limits:** GitHub sees requests from the Tor network (not the IP address of the user). Whoever holds the update key could push an update to all sticks, so the key is never stored in the repository. The key has no expiry date and cannot be revoked inside the image; a new key would need a newly written image or an update signed with the old key. The description carries no date: whoever controls the address `hevpar.github.io` could keep delivering an older, validly signed description and so hold back an update, but could not make a stick install anything unsigned. The upgrade path was tested in a virtual machine only. Bêşop gets security fixes from Tails only when Hevpar publishes a new version.
* The Tails security check and the error report (WhisperBack) stay switched off.

### 2.7 Documents in the Peyv editor
* Peyv 0.10.4 is a document editor with offline spell checking for Kurmanji. It edits files locally. When the Persistent Storage is unlocked and its feature "Persistent Folder" is turned on, Peyv keeps its settings and its list of recent documents in the Persistent folder (encrypted with the Persistent Storage); otherwise they are forgotten at shutdown like the rest of the session. Recovery copies of unsaved documents are not kept across a restart: save your documents yourself.
* Peyv makes no network requests: they are blocked inside the program, and the Tails firewall allows nothing outside Tor anyway. A link in a document is opened only after a click and a question that shows the full address.
* The Chromium sandbox of Peyv stays on. It uses unprivileged user namespaces; there is no setuid helper. `scripts/check-image.sh` checks that the image contains no setuid or setgid file that Tails 7.17 does not contain.
* **Limits:** Peyv has no AppArmor profile of its own. A malicious document that breaks out of the renderer sandbox would run with the rights of the user: it could read everything the user can read, including the unlocked Persistent Storage, and send it out through Tor. Do not open documents from people you do not know.

## 3. What Bêşop does NOT protect against

| Threat | Why not | What helps |
|---|---|---|
| Malware or manipulated hardware (keylogger, firmware implant, manipulated computer) | Runs below or beside the system | Use only computers you trust |
| Malware inside the running Bêşop (e.g. through a malicious file) | Can read everything as the same user | Open only files from people you know; keep Bêşop up to date |
| A manipulated Bêşop stick (someone replaces the system) | A live system cannot verify itself against a hardware root of trust | Never leave the stick unattended; only install images you have checked (checksum) |
| Someone you write to passes things on | Whoever can decrypt can copy | Choose recipients carefully |
| Coercion (being forced to reveal the passphrase) | Technology does not protect against violence | Keep little; delete what you no longer need |
| Photographing the screen, cameras, shoulder surfing | Outside the computer | Choose the place consciously |
| A running, unlocked stick is seized | Everything is open in memory | In danger, pull out the stick (Tails emergency shutdown) |
| Cold boot attack on memory right after switching off | Tails wipes memory at shutdown, but not on power loss | Shut down properly |
| Availability (servers delete, the network blocks Tor) | An attacker can always disrupt | Tor bridges, send again |
| Bugs in Tails, Tor, SimpleX, Peyv and its Electron runtime | Third-party code | Update quickly; **an outdated Bêşop is not safe**, see section 2.6 |
| Bugs in the Bêşop changes | Own code | Small changes, the Tails core is checked to be unchanged (`scripts/check-core-unchanged.sh`, `scripts/check-image.sh`) |

## 4. Assumptions

* The security features of Tails stay unchanged (forced Tor, firewall, amnesia, AppArmor, MAC address anonymization, LUKS, Tor Browser).
* Users verify contacts in person once and choose a strong passphrase.
* Bêşop is updated soon after every new Tails version, and the stick is allowed to fetch these updates through Tor. The update key stays secret.

## Kurmancî (kurte)

Bêşop naveroka peyam û pelan, kî bi kê re diaxive û navnîşana IP diparêze. Hemû tişt di ser tora Tor re diçe; Depoya Daîmî bi şîfre ye; piştî girtinê li ser komputerê tu şop namîne. Bêşop **naparêze** li hember: nermalava xerab an hardware ya guhertî, kesê ku peyamên te belav dike, zorê, wêneya ekranê, û Bêşopeke kevn. Nûkirinên otomatîk bi rêya Tor û bi mifteya nûkirinê ya Bêşop têne kontrolkirin; lê çareseriyên ewlehiyê yên Tails tenê bi guhertoyeke nû ya Hevpar digihîjin, ji ber vê yekê nûkirinan zû saz bike. Ji bo Depoya Daîmî şîfreyeke dirêj ji herî kêm şeş peyvan hilbijêre. Peyv, bernameya nivîsandina belgeyan, bêyî înternetê dixebite; belgeyên ji kesên nenas tê de veneke.
