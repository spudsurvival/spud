# Radio data: text and pictures over a walkie-talkie

A laptop's sound jack can act as a modem. Plug a radio like a Baofeng into it, and the laptop turns typed messages, or even pictures, into sounds the radio sends. Another laptop listening on the same channel turns those sounds back into text. Ham radio has worked this way for decades. It's slow, a few words a second, but it gets through where voice gets garbled, and it leaves a written copy.

- **In SPUD:** **T > Field tools > Radio messages and pictures** starts the programs: **Fldigi** for text (and small pictures), **QSSTV** for pictures.
- **On phones (Android):** **AndFlmsg** does the same text modes as Fldigi, and **Robot36** sends and receives SSTV pictures. Both sit on SpudNet's take-away shelf once **G > Radio kit: CHIRP and more** has run, so any Android phone at camp can install them with no internet. A phone talks to the radio the same ways as a laptop: through the air, or with a cable to its headset jack. Phones and laptops understand each other, as long as they use the same mode.
- **SPUDs with no internet:** **G > Radio kit: CHIRP and more** also keeps the programs' install files (in spud-debs), and Plant copies them, so **I** on the Radio screen installs Fldigi and QSSTV anywhere.
- **What you need:** two laptops (or phones) and two radios on the same channel. The radios can be Baofengs, or anything with a speaker and a mic.
- **It isn't private.** Anyone listening with the same free program can read it. Don't send what you wouldn't say out loud.
- **The rules:** in Canada, sending on ham frequencies needs an amateur licence, and a Baofeng isn't approved for the licence-free walkie-talkie (FRS) channels. In a real emergency where lives are at stake, anyone may use any radio to call for help. Receiving is always fine.

## Step 1: connect the radio (three ways, easiest first)

### Way 1: no cable at all (sound through the air)

Hold the radio's speaker against the laptop's microphone, and the laptop's speaker against the radio's mic. Turn **VOX** on in the radio, so it transmits by itself when it hears the laptop.

- It sounds silly, but it works, especially with the tough modes (**Olivia**, below).
- Do it in a quiet spot. Background noise becomes errors.
- It needs no parts at all, so try it first.

### Way 2: one wire to listen, air to talk

Plug the radio's speaker into the laptop's mic input (wiring below), and keep talking through the air as in Way 1.

- Receiving gets much cleaner.
- This avoids the trickiest part of the wiring: the transmit button (PTT).

### Way 3: a full cable

The store-bought version is called an **APRS-K1 cable**. Here's how to make one from scrap.

**The radio's plug (Baofeng, Kenwood, Wouxun, TYT and most cheap handhelds) is two plugs side by side**, the "K1" plug:

- **The small plug (2.5 mm) is the SPEAKER:** the tip is speaker +, the sleeve is ground.
- **The big plug (3.5 mm) is the MIC:** the ring is mic +, the sleeve is mic ground. The tip carries a little power from the radio; leave it alone.
- **Joining the two sleeves together presses the transmit button (PTT).** So in a home-made cable, the two sleeves must not be wired straight together, or the radio transmits non-stop.

**Where to find the parts when the stores are gone:**

- **The earpiece that comes with every Baofeng** already has the K1 plug on it. Cut its cord a hand's width from the plug, and you have the radio end.
- **Any headset with a microphone** (old phone earbuds, a gaming headset) has the laptop end. A single plug with **three black stripes** (four sections) carries both the mic and the headphones. Older laptops have two jacks: **pink** for the mic, **green** for the headphones.
- **A capacitor and two resistors** can come off any dead circuit board (old radios, chargers, computer boards, toys).
  - The capacitor: about **1 to 10 µF** (the little can-shaped ones say so on the side).
  - The resistors: about **10 kΩ** and **470 Ω**. Close enough is fine.
- **Finding which wire is which:** strip the wires and touch each one with a meter set to continuity. With no meter, touch the wires to a tiny earbud speaker while the radio plays static: you'll hear it on the speaker wires.

**On a laptop's single 4-section jack** (almost every laptop since about 2012), from the tip: **left headphone, right headphone, ground, microphone**. That's the "CTIA" standard. Some very old phones swap the last two.

**The wiring:**

1. **Listen (radio to laptop):** the radio's **speaker +** (small plug, tip) goes to the laptop's **mic**, and the radio's **speaker ground** (small plug, sleeve) goes to the laptop's **ground**.
2. **Talk (laptop to radio):** the laptop's **left headphone** goes through the **10 kΩ resistor** to the radio's **mic +** (big plug, ring). The **470 Ω resistor** goes from that same mic + point to the **mic ground** (big plug, sleeve). This turns the laptop's loud headphone signal down to mic level, so it isn't distorted.
3. **The trick that stops non-stop transmitting:** join the **mic ground** (big plug, sleeve) to the laptop's ground **through the capacitor**, not with a bare wire. Sound passes through a capacitor, but the PTT's steady "pressed" signal doesn't.
4. Tape or heat-shrink every joint so nothing touches. Radio waves from your own antenna can get into a messy cable: keep it short, and wrap it a few turns through a ferrite bead (the lump on old monitor or charger cables) if transmitting makes the laptop act strangely.

No resistors? Leave them out, and keep the laptop's volume very low (start around 20%).

## Step 2: set up the radio (Baofeng UV-5R menu numbers)

- **VOX** (menu 4): on, level 2 or 3. The radio transmits whenever the laptop sends sound.
- **TOT, the transmit time limit** (menu 9): set it to the longest, or about 3 minutes. The default 60 seconds cuts off pictures and long messages.
- **SAVE, the battery saver** (menu 3): **off**. It clips the start of messages.
- **TDR, dual watch** (menu 7): **off**, so the radio stays on one channel.
- **Squelch** (menu 0): low, 1 or 2.
- **Volume:** about a quarter. Too loud is worse than too soft.
- **Channel:** both radios on the same frequency. 146.520 MHz is the North American 2 m calling frequency (ham). On FM, handhelds reach a few kilometres, much more from a hilltop.

## Step 3: send text with Fldigi

1. Open **Fldigi** (T > Field tools > Radio messages and pictures > F). The first time, it asks for your call sign: any name works.
2. **Configure > Sound card > Devices:** pick the laptop's sound card for both **capture** (the mic) and **playback** (the headphones).
3. Pick a mode: **Op Mode > Olivia > Olivia 8-500**. It's slow but gets through heavy noise, and it's the best start. Both ends must use the same mode.
4. Receive: the waterfall shows signals as streaks. Click the middle of a streak, and text appears in the top pane.
5. Send: type in the bottom pane, then press **T/R** (or Ctrl+T). The radio keys up by VOX, sends, and drops back when the message ends. Press **T/R** again to go back to listening if it doesn't by itself.
6. Faster modes for clean signals: **MT63-1000**, **PSK31**. Back to Olivia when it gets noisy.

**Small pictures in Fldigi:** in an **MFSK** mode (Op Mode > MFSK > MFSK32), right-click the bottom pane and choose **Send image**. The other end gets it automatically.

## Step 4: send pictures with QSSTV (slow-scan TV, like a fax)

1. Open **QSSTV** (same menu, **S**). Set the sound card under Options > Configuration > Sound.
2. Mode **Robot 36**: a colour picture in about 36 seconds. **Martin 1** takes about 2 minutes, with better quality.
3. **Transmit tab:** load a picture (a photo of a hand-drawn map, a page of notes), press **Start**. Raise the TOT limit first (Step 2).
4. **Receive tab:** pictures draw themselves line by line as they arrive, and are saved automatically.
5. Keep pictures simple: big writing and bold lines survive noise; fine print doesn't.

## When it doesn't work

- **Nothing arrives:** both ends on the same frequency and mode? Volume not at zero? In Fldigi, is anything on the waterfall?
- **The radio won't stop transmitting:** the two plug sleeves are joined. Use the capacitor (Way 3), or go back to Way 2.
- **The radio never transmits:** turn VOX up a level, or raise the laptop's volume a little.
- **Garbage text:** too loud. Turn both volumes down until the waterfall streak is clean and not smeared. Or switch to Olivia.
- **It cuts off partway:** the TOT time limit (Step 2), or the battery saver.
