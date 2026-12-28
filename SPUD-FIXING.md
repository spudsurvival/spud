# SPUD-FIXING: a map for anyone (person or AI model) changing SPUD

Read this first, then only the parts of the code the problem touches. spud.py is about 11,500 lines:
don't read it all. Search it.

## The ground rules (never break these)

1. **Standard Python only.** No `pip install`, no outside libraries in spud.py. It must run on a bare
   Linux or Android (Termux) with plain `python3`. Helpers may use an optional library only if SPUD
   still works without it (spud-chirp.py and spud-zim-skim.py are examples).
2. **Bump the version** with every change: the line `SPUD_VERSION = "YYYY-MM-DD.NNN"` near the top.
   Updates compare it; a change without a new version never reaches other SPUDs.
3. **Make the smallest change that fixes the problem.** Don't tidy, rename or reorganize anything else.
4. **Safety lines that must hold:**
   - The **Keep Here** shelf (Documents/Survival Books/Keep Here, Media/Keep Here; once called Private) never
     leaves this SPUD: never shared over Wi-Fi, never planted unless the owner ticks it, confirms and types YES.
   - The **Can Share** shelf (once called Personal): never over Wi-Fi; planted only if ticked, and it asks first,
     showing the files. The old names stay protected exactly the same (KEEP_NAMES, SHARE_NAMES).
   - **Logins and credentials never travel** to planted SPUDs (Wi-Fi passwords, ssh keys, the
     node-id). The family key is the one exception, only when ticked, and never over Wi-Fi.
   - Never break DRM. Never reproduce copyrighted books in notes.
   - **Nothing ever blocks SPUD.** A damaged file, a failed check or a missing tool gives a message
     and a way forward, never a dead end. Verified/unverified are labels, not gates.
   - Radio: read the radio (backup) before writing; writing only after the person confirms.
   - Don't recommend `sudo apt autoremove` (it removes the graphics driver SPUD's AI uses).
   - On a phone, never tell anyone to uninstall Termux (its storage holds SPUD's big files).
5. **Plain words for the person using it.** Messages say what happened and what to do next, in
   everyday English, no jargon. Errors never just say "failed".

## The files

| File | What it is |
| --- | --- |
| spud.py | Everything: the green-screen app, SpudNet (the Wi-Fi web server), mesh, Plant, AI |
| spud-*.sh | Download kits (Get more): each fetches one pack, resumes, and says what went wrong |
| spud-chirp.py | Bridge to CHIRP's radio drivers for SpudNet's Program a radio page |
| spud-usbserial.py | A radio programming cable on an Android SPUD with no root: termux-usb hands over the USB device, this talks to its chip (CH340, PL2303, CP210x, FTDI, or a radio's own USB port) like the Linux drivers do, and looks like a serial port to CHIRP. spud.py's radio_job_run wraps CHIRP in termux-usb when the port is 'usb:...' |
| spud-languages.sh | The language kit (Get more > Languages). For each language: Argos Translate's models (run with CTranslate2 + SentencePiece, unpacked into ~/.spud/lang/py, no pip, no torch), a Piper voice (its .json trimmed of two-letter sounds the 2023 Piper can't read), Tatoeba flashcards from manythings.org, optional FSI course from fsi-languages.yojik.eu, and Wikivoyage once. spud.py: lang_have, lang_translate, lang_say_wav, lang_cards, /languages, LANG_HTML |
| RTranslator (spud-android.sh rtranslator) | APK from RTranslator's latest release onto the take-away shelf; its .onnx models from GitHub release 2.0.0 into ~/spud-debs/rtranslator (list.txt = the full set). spud.py: rtrans_models, Tablet by cable > T (tablet_rtrans) adb-pushes them into Android/data/nie.translator.rtranslator/files after the app's first start, per RTranslator's Sideloading.md |
| spud-tune.py | Tune this potato (Tools): measures the AI a few ways on this machine and saves the fastest in ~/.spud/tune.json. spud.py's AI.start tries those settings first (tuned_for) and falls back to its normal ones if they fail |
| spud-zim-skim.py | Unpacks PDFs out of .zim archives (needs libzim) |
| txt2pdf.py, epub2pdf.py | Turn text and ebooks into PDFs for the library |
| spud-knowledge/*.md | SPUD's notes: searchable by Ask SPUD, shown on SpudNet |
| SPUD-FIXING.md | This file |

Background downloads: Get more runs kits with `spud.py --bg-packs "Title|Title"` (detached, no keyboard), state in ~/.spud/background/state.json, log in log.txt. Kits that ask questions (languages, AI kit) never run there. ~/.spud/packs-done.json holds each pack's kit fingerprint from its last good run: a changed kit shows [new!].

Programs from other SPUDs: get_from runs code_gate() before taking any CODE_KEYS item (SPUD itself, kits, program files). Modes in config peer_code: ask (default, typed YES), family (peers that answer /get/prove with this family key's HMAC update freely), off (typed I UNDERSTAND to set). Sync always runs this SPUD's own code, never the peer's.

Split SPUD drives (fresh sticks/SSDs): big folders are links to /srv/spud-share, the drive's exFAT part, which only resolves while THAT drive runs. Reading or planting such a drive from another SPUD must open its exFAT part (drive_share_of) and go through drive_rel / drive_view, or everything big looks missing (or looks like this computer's own share).

Radio cable lessons (learned the hard way on a real Tab A9 and Baofeng UV-5R):
- "No response from radio" with bytes coming back that are the tablet's own: the plug on the radio wasn't all the way in (an echo). Push it in hard. spud-chirp.py now says so.
- termux-usb throws away the program's output: the wrapper writes it to ~/.spud/radio-usb.out and SPUD reads that.
- "couldn't claim the cable (-6)": the tablet's own driver had it. spud-usbserial.py detaches it.
- Don't add extra PL2303 commands that Linux sends (the 8/9 "clean-out"): the clone chip in Baofeng cables garbled replies with them. Emptying the input with a time limit is enough.

Where things live on a SPUD: `~/spud.py`; notes `~/spud-knowledge`; books `~/Documents/Survival Books`;
media `~/Media`; models `~/models`; settings and state `~/.spud/` (config.json); phone downloads
shelf `~/spudnet-shelf`; kept install files `~/spud-debs`.

## The map of spud.py (search for these lines)

Every section starts with a line like `# ------...------ Name`. Search for the name.

| Search for | What's there |
| --- | --- |
| `SPUD_VERSION =` | the version (bump it) |
| `---- helpers` | small shared functions: human() sizes, Progress bars |
| `---- symptom map` | first-aid symptom lookup |
| `---- library` / `class Library` | books, the PDF search index |
| `---- AI` / `class AI` | starting llama-server, the prompts (SYSTEM_PROMPT, TINY_PROMPT, EYES_PROMPT), answering |
| `---- SpudNet` / `class SpudNet` | the web server phones use. `-- routes` lists every page (`if path == "/..."`) |
| `---- Get more` / `PACKS` | the list of downloadable packs (name, description, script, "have it?" check, size) |
| `---- Plant a SPUD` / `def plant_items` | copying SPUD to another drive; what's ticked by default |
| `---- SPUD over Wi-Fi` / `def get_from` | Update from another SPUD; `_get_files` is the copier |
| `---- SPUD warnings`, `Family key`, `class MeshStore`, `Check-ins` | warnings and check-ins passed SPUD to SPUD |
| `---- File health` / `def quick_check` | damaged-file checks |
| `---- Stealth mode`, `Bluetooth nodes`, `Live chat` | those features |
| `class UI` | the green-screen app. `def run` holds the main menu keys (`elif c == "x":`) |
| `TOOL_GROUPS` | the Tools (T) menu |
| `def do_emergency` | the EMERGENCY (!) menu |
| `-- 8 Field tools` / `def tool_field` | Field tools menu |
| `def heal_profile` | repairs old start-up lines in ~/.profile |

## Recipes for common jobs

**A download kit fails ("didn't download", 404, "couldn't reach")**
The website moved or changed a file name. Open the kit (`spud-<name>.sh`), find the URL, check the
site in a browser, update the URL or the file-name pattern. Kits must keep resuming and keep saying
plainly what failed. If a site needs a person (a "are you human?" check), make the kit take the file
from ~/Downloads instead (see the CHIRP section of spud-radio.sh).

**Add something to Get more**
Add a line to `PACKS`: (name, description, script, args, have-it check, size). The have-it check must
look for what the kit actually produces, or it shows "done" too early.

**Add a menu item to Tools or Field tools**
Add the key to `TOOL_GROUPS` (and its row and function), or a row in `tool_field` plus its entry in
the dictionary right below it. Write the screen as a `def` on `class UI`.

**Add a SpudNet page**
Add `if path == "/name": return self.name_page(h)` under `-- routes`, and a method on SpudNet that
calls `self.page(h, "Title", html_body)`. Escape anything a person typed with `_esc()`.

**A message is confusing**
Find the text (search for a few words of it) and rewrite it in plain words. Keep the meaning.

## How to check your work

1. `python3 -c "import ast; ast.parse(open('spud.py').read())"` must print nothing (no syntax errors).
2. `bash -n spud-<name>.sh` for any kit you changed.
3. Start SPUD (`python3 spud.py`), open the screen you changed, try it, quit with Q.
4. If SpudNet changed: press W, open http://localhost on the laptop, check the page.
5. Keep the old file: `cp spud.py spud.py.before-fix` BEFORE changing anything. To undo:
   `cp spud.py.before-fix spud.py`.

## When stuck

Say what you tried and what happened. Don't guess at radio settings, medical numbers or anything
that could hurt someone: those come from the books on the stick, never from memory.
