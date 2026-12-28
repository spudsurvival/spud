# Troubleshooting: when something goes wrong

Search (S) or Ask SPUD (A) with a few words finds the right part below.

## Starting SPUD is slow, or seems stuck

- The bottom line of the start screen says what SPUD is doing right now.
- **D (Health check) > Starting up** lists the slow steps from the last start. On a phone: `spud --startup` in Termux.
- New books are looked at in the background; the main menu says when some aren't in the search yet.
- On a phone, files on the SD card are slower to reach than device storage.

## Updating over Wi-Fi is slow, or can't find the other SPUD

- Install the newest SPUD on the **host** (the one sharing) and restart it (Q, then start it again, or R after installing). An old SPUD keeps running old code until it restarts.
- If the search for the host says "looking for SPUD" for ever: press A and type the host's address (spudnet.net, or 10.42.0.1).
- On a phone, use the number: `curl http://10.42.0.1/android | sh`. Some phones are slow to look up names.

## Termux: "getcwd", "No such file or directory", or a crash after setup

- Type `cd` and press Enter. The terminal was sitting in a folder the installer removed.
- Then run `spud` again.

## Termux: a program or package is missing (kiwix-serve, pdftotext, python)

- On the laptop host, while online: **G > Android node kit** (Get more offers it again when it's out of date).
- On the phone: `curl http://10.42.0.1/android | sh`. It installs every package the host carries.
- Check: `kiwix-serve --version`, `pdftotext -v`, `python3 --version`.

## A phone or tablet: no hotspot setting

Wi-Fi-only tablets often have none. **TetherFi** (take-away shelf, free, no root) makes one anyway: it starts a Wi-Fi Direct network (named DIRECT-...) that phones, iPhones and laptops join like any Wi-Fi, with the password TetherFi shows. Start TetherFi, then the node; phones open the address the node prints (usually 192.168.49.1). In TetherFi, turn on "Always Alive" (or let it run without battery limits) so Android doesn't stop it. Ignore its proxy settings: they're for sharing internet, which SpudNet doesn't need.

Or put the tablet on another Wi-Fi: a SPUD laptop's, an iPhone's Personal Hotspot, or a small travel router; then start the node. Or join a SPUD laptop's Bluetooth hub (T > Bluetooth nodes on the laptop).

## Wikipedia (or another archive) doesn't show on the phone's node

- In SPUD on the phone: **T > Phone and tablet > Archives**. It lists what's shared, what it can link (press L), and what's missing.
- If the Kiwix app downloaded it, it's probably inside Kiwix's own folder (Android/data/org.kiwix...), which Android hides from SPUD. Move it with My Files to a normal SD card folder, or use the Kiwix app's own Hotspot for it (stop the node first: both use port 8080).
- Archives split into pieces (.zimaa, .zimab) need joining on a laptop: `cat name.zima* > name.zim`.

## Plant ran out of room, or says "Permission denied"

- Run Plant again on the newest SPUD: it measures linked folders (like Media) at their real size and uses sudo when folders on the other drive belong to another user.
- On a split drive, the Windows-readable part holds archives, models, maps, books and Media. If it's full, untick something, or move SPUD's maps and models onto the system part (it often has room).

## "Exec format error" on a phone

Programs built for laptops (the archive reader's Python, the AI engine for laptops) were copied to the phone. SPUD now leaves them out on phones. Remove them: `rm -rf ~/.spud/python ~/.spud/pylib ~/.spud/bin ~/llama-vulkan`.

## The book search keeps saying books aren't in it

- Picture-only (scanned) books can't be searched until they're read: **T > Read scanned books (OCR)**. Slow on a phone; better on a laptop.
- Adding books can be stopped with Esc; the rest wait for **L > Update the search index**.

## Wi-Fi sharing won't start, or a VPN is on

- SPUD turns Proton VPN and other VPNs off when sharing starts (they block SPUD's own network). Reconnect it after.
- If the library server says its port is busy: `sudo fuser -k 8080/tcp`, then W again.

## A found Mac

See the Mac note: which Macs boot SPUD, the Option key, and the Wi-Fi driver (G > Mac kit, then the command Health check shows).

## The laptop's touchpad stopped moving the pointer (ASUS ScreenPad)

The second screen took over the touchpad. Press Fn+F6, or turn the ScreenPad off in Settings > Displays.

## Warnings or check-ins from my own SPUD show as "unverified"

That SPUD isn't in your family yet (it was set up over Wi-Fi, or before the family key existed, or you made a new key since). On the SPUD whose warnings show as verified: **T > Network and family key > Let a device join**. On the other one: **Join another SPUD's family**, type the 6 digits. Both screens should then show the same family code. Until then everything still gets through, just labelled unverified.

## A warning won't go away after ALL CLEAR

The ALL CLEAR was unverified, or sent from a phone, and the warning came from a SPUD laptop in your family, so it couldn't vouch for ending it. Both stay up on purpose. Send ALL CLEAR from a family SPUD laptop (**!**), or press **Seen** to put it away on your own screen.

## "Not passed on yet"

No other SPUD has picked it up. It keeps trying every few seconds, and the moment any SPUD comes into range (same Wi-Fi, Bluetooth node or cable) it gets handed over. Check **T > Network and family key** to see which SPUDs are in reach.

## Health check or File health says a file is damaged

It still works as far as it can: keep using it. It won't be planted or shared, so the damage doesn't spread. To fix it, run **T > Update from another SPUD** with a SPUD that has a good copy: it replaces the damaged one by itself. For a book, you can also add a good copy and move the damaged one to the Damaged shelf (**T > File health**). If many files on one drive go bad at once, the drive itself may be failing: copy what matters to another drive soon.

## A phone can't open the pocket pack

It's a plain web page file (SPUD-pocket-pack.html). On iPhone it's in the Files app under Downloads; tap it. On Android it's in Downloads or Files; tap it and pick the browser. It needs no Wi-Fi.

## The AI loads but stops part way through an answer

The device ran out of memory and the system closed the AI, most often on a phone, tablet or small laptop. SPUD notices, says so in the answer, and starts the AI with smaller settings from then on (M to start it again). If it still stops, pick a smaller model: on a 4 GB device, about 1 GB of model (0.6B to 1.7B). Search still answers from the library without the AI.

## SpudNet or the hotspot stops on a phone or tablet after a while

Android put Termux or TetherFi to sleep. Settings > Apps > Termux > Battery > Unrestricted, and the same for TetherFi.

