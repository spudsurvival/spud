# Radio basics: listening, calling and programming

## Which channels should I listen to first?

| What | Frequency or channel | Notes |
| --- | --- | --- |
| Weather radio (WX1 to WX7) | 162.400 to 162.550 MHz | **Canada shut Weatheradio down on March 16, 2026: silent in Canada.** Near the US border you may still hear a US NOAA station faintly, outside on high ground. See forecast-the-weather. |
| Highway and trucking (LADD) | LADD1 154.100, LADD2 158.940, LADD3 154.325, LADD4 173.370 | LADD 2 and 3 are BC/North only, not Alberta. |
| Alberta wide channels | ABW1 to ABW6 in the channel file | Common in Alberta oil and gas country. |
| BC resource roads | RR01 to RR35, loading LD01 to LD14 | The road sign at the entrance tells you which RR channel. |
| Ham radio calling (2 metre) | 146.520 MHz simplex | National calling frequency for amateur radio. |
| Ham radio calling (70 centimetre) | 446.000 MHz simplex | |
| Marine distress | Channel 16, 156.800 MHz | Boats, lakes, coast. |
| Aircraft emergency | 121.5 MHz (AM) | Scanners and aircraft radios only. |
| FRS/GMRS walkie-talkies | Channel 1 is 462.5625 MHz | Licence-free in Canada. Channel numbers vary by brand. |

The full Alberta and BC road channel list is on this stick: `AB_BC_Road_Channels_CHIRP.csv`
(66 channels, with the legal area for each in the comment column).

## Where does emergency traffic actually go? (Canada)

There is no single public "emergency channel" that a Baofeng can hear. In much of
BC and Alberta, police, and often ambulance and fire, use digital radio systems
that are frequently encrypted, so a scanner or Baofeng hears nothing. What you
**can** hear, and what people actually use when things go wrong:

| Where | What | In SPUD's lists |
| --- | --- | --- |
| **Local ham repeaters** | The best bet. Clubs run linked repeaters that are monitored much of the time, and ham emergency groups (ARES and similar) run their nets on them. Listening is legal for anyone. | Not shipped: they're different everywhere. Look yours up on repeaterbook.com (or its app) before you go, and bring them in with the radio page's "Bring in a channel list". |
| **2 m calling 146.520 / 70 cm 446.000** | Where hams call when there's no repeater. | Canada_Listen |
| **Marine ch 16 (156.800)** | Distress and calling on lakes, rivers and the coast. | Canada_Listen (listen only) |
| **Road and resource channels** | Truckers and crews know what's happening on the road right now. | AB_BC_Road_Channels |
| **FRS/GMRS ch 1 and 3** | Families and campers with walkie-talkies. | FRS_GMRS_Channels |
| **AM and FM broadcast** | Official emergency alerts (Alert Ready). AM carries far at night. | Your radio's FM band, a car radio |

Search and rescue teams use their own licensed channels, which differ by team.
Ask your local SAR group or check radioreference.com for your area, and add them
as listen-only.

**In a real emergency, to reach a ham:** on a repeater, wait for a gap and say
"break, break" or "emergency" and your situation. Without a licence, do this only
when life is at risk.

## Antenna: the cheapest range upgrade

The stubby antenna that comes with a Baofeng is weak. A longer whip (about 15
inches, Nagoya NA-771 style, sold for Baofeng: those are labelled
SMA-female. Kenwood and Yaesu handhelds use the other kind, SMA-male) often doubles usable range. Height matters even more: standing on a
hill or a truck roof beats any antenna upgrade. A mag-mount antenna on a vehicle
roof with a cable to the radio is better again.

## Is it legal to transmit?

- Listening to any of these is fine.
- Day to day, the road channels need a licensed, certified radio, and ham frequencies need an amateur licence.
- In a genuine emergency where a life is at risk, international radio rules allow calling for help on any
  frequency by any means. Use it only for real emergencies.

## How do I call for help?

1. Listen first. Don't talk over others.
2. For a life-threatening emergency: say "MAYDAY, MAYDAY, MAYDAY".
3. Say who you are, WHERE you are (road name and kilometre marker, landmark, or GPS coordinates),
   WHAT happened, HOW MANY people and injuries, and what help you need.
4. Release the button and listen. Repeat every few minutes.
On BC resource roads, normal calls use the posted channel: road name, kilometre, direction (up or down),
and what you are driving, at every posted kilometre sign.

## How do I program a radio? (CHIRP)

1. Connect the radio to the laptop with its programming cable. Turn the radio on.
2. Open CHIRP. Choose Radio, then Download From Radio. Pick the port, brand and model. This reads the radio.
3. SAVE that file right away (File, Save As). It is the backup of what was on the radio.
4. Open `AB_BC_Road_Channels_CHIRP.csv` in a second tab. Select the channels you want and copy.
5. Paste them into the radio's tab in empty memory slots.
6. Choose Radio, then Upload To Radio.
- If CHIRP can't see the cable on Linux, your user must be in the `dialout` group:
  `sudo usermod -aG dialout $USER`, then log out and back in.
- Commercial Kenwood TK and NX radios usually need Kenwood's own KPG software (Windows).

### CHIRP on SPUD
- The Radio kit: CHIRP and more (Get more) puts CHIRP on SPUD. In the desktop, open a terminal and type `chirp`.
  It needs no internet once it's here.
- Other laptops take it home from SpudNet's take-away shelf: the Windows installer, the Mac app or the Linux
  AppImage, plus `AB_BC_Road_Channels_CHIRP.csv`.
- CHIRP needs a **programming cable** (USB at one end, the radio's two-pin K1 plug at the other). The cable
  goes in the SPUD laptop, or in an **Android SPUD tablet or phone** through a USB-C (OTG) adapter. On the
  SPUD: **R > P** (Radio > Program a radio) > **R** opens the Program a radio page on that device. The first
  time on Android, it asks to let Termux:API use the cable: tap OK. Needs the Termux:API app.
- When the cable is plugged into an Android tablet, a "Choose an app" box can pop up: close it with the back
  arrow. Never tap "Always".
- Baofeng **UV-5R Mini**: in CHIRP pick Baofeng, then **UV-5R Mini**.
- **From a phone (any phone, iPhone too):** on the SPUD laptop, R > P (or T > Field tools > Program a radio) > O lets phones on
  SpudNet program radios for 30 minutes. Plug the cable into the laptop, then on the phone: spudnet.net > Program a
  radio. 1 reads the radio and saves a backup, 2 adds a channel list into EMPTY channels only, 3 writes it.
  "Put the backup back" undoes it.
- **Won't read or write? ("No response from radio", "RadioNoContact")** Nine times out of ten it's the
  plug on the radio. Pull it out and push it back in **hard**, until it clicks and sits flush. A rubber
  case often stops it short: peel the edge back or take the radio out. A half-in plug makes the cable hear
  its own words (an echo) instead of the radio. Then radio off and on, volume up more, and try again.
  After writing, turn the radio off and on before reading it again.
- Pick the right model: the chrome-front Baofengs (UV-5R, "Pro", UV-5RA, UV-5RE...) are **Baofeng UV-5R**.
  The newer USB-C ones are the **UV-5R Mini**.
- To see a channel's frequency instead of its name on a UV-5R: MENU, 21 (top line) or 22 (bottom), pick
  FREQ, MENU, EXIT. VFO/MR switches between typing frequencies and the saved channels.
- No cable? Many newer Baofengs (the UV-5R Mini too) can be programmed over Bluetooth from a phone app
  (Baofeng's Ola Radio app, iPhone or Android). Get it while there's still internet.

### Can my radio talk on the road channels?
- The road channels (LADD, RR, the Alberta resource roads) are 150 to 174 MHz. Many cheap ham radios,
  the **UV-5R Mini** among them, are sold to **transmit only on the ham bands** (144-148 and 420-450 MHz):
  they can **listen** to road channels but not talk on them. Check your radio's transmit range.
- Day to day, talking on road channels needs a licensed, certified radio (a Kenwood or Motorola commercial
  radio). In a real emergency, any radio that can reach help may be used.

## Can I send text messages without phones?

- **Meshtastic:** small LoRa radios (about 40 to 90 dollars) paired to a phone by Bluetooth. Text and
  share locations over a few kilometres, more from high ground. Licence-free. Use the 915 MHz version in
  North America. Every unit relays messages for the others.
- **Ham digital modes** (licence needed): JS8Call for long-range typed messages on weak signals; Fldigi with
  Flarq and Flmsg for error-checked messages and standard forms; Direwolf for packet radio and APRS.
  These need an audio interface (like a Digirig) between laptop and radio, or a home-made cable: the
  step-by-step, including a cable from scrap parts and no-cable tricks, is in **radio-data** (T > Field tools >
  Radio messages and pictures).

## Listening wide with an SDR

An RTL-SDR dongle (about 50 dollars) plus the Gqrx program turns the laptop into a receiver for almost
everything from aircraft to weather satellites. Receive only.
