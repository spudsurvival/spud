# Share the library over Wi-Fi: one SPUD, many phones

The laptop running SPUD can make its own Wi-Fi network. Anyone nearby with a phone, tablet or
laptop (iPhone, Android, anything with a web browser) can join it and read Wikipedia and the rest
of the library themselves. No internet is needed. Range is about 10 to 30 metres indoors.

## The easy way: SpudNet (press W in SPUD)

Press **W** in SPUD. It turns on the hotspot, the library, and **SpudNet**, a website for phones:

1. On the phone, join the Wi-Fi network **SPUD**, password **spudlibrary**.
2. Open a web browser and go to **http://spudnet.net** (or **http://10.42.0.1** if the name doesn't load;
   SPUD shows the exact address). The library alone is at **http://spudnet.net/library**.

SpudNet has: **Ask SPUD** (questions answered from the library, one at a time, so you may wait in
line), **Library** (Wikipedia and the archives), **Books** (tap to open a PDF), **Notes** (this kind of
page), the **Camp board** (channels: General, Need / have, Medical, Lost and found, Announcements, plus
**Messages for a person**: leave a note for someone by name, they tap their name to read it), and the
**Take-away shelf** (files to keep on your phone, if the owner added any: kids' books with pictures,
the Kiwix app). Everyone on the SPUD Wi-Fi can read the camp board: it is not for secrets.

Setup, once, so the page pops up by itself when a phone joins:

    sudo python3 ~/spud.py --setup-spudnet

Put Android apps (.apk) and small Kiwix archives (.zim) in the **spudnet-shelf** folder in the
home folder to offer them on the take-away shelf. The Kiwix Android app plus a small medical
archive lets someone keep the library on their phone after they walk away.

Press **C** on SPUD's sharing screen to clear the camp board. Press **W** again to stop sharing.

## Bigger area: a router up high (Tools > Use a router)

A laptop's hotspot covers a house and a yard. For a whole camp or property, put a Wi-Fi router up high (and a
repeater), connect the SPUD laptop to it, and use **Tools > Use a router**: SPUD shows its address and a code to
scan. The full guide, with tips and making spudnet.net work on the router, is the router-setup note; powering the
router is in power-the-potato.

## Doing it by hand: how do I turn the laptop into a Wi-Fi hotspot? (Linux / SPUD)

Easiest, from a terminal:

    nmcli device wifi hotspot ssid SPUD password spudlibrary

- `SPUD` is the network name people will see. `spudlibrary` is the password (at least 8 characters).
- To turn it off: `nmcli connection down Hotspot`
- From the desktop instead: open Settings, then Wi-Fi, and look for "Hotspot" or "Turn on Wi-Fi hotspot".

The laptop's address on its own hotspot is almost always **10.42.0.1**.

Note: while the laptop is a hotspot, it cannot use that same Wi-Fi card to join another network.

## How do I start the library server?

    kiwix-serve --port 8080 ~/zim/*.zim

Leave that terminal open. Stop it with Ctrl+C.

If it says "command not found", kiwix-tools is not installed. On a machine with internet:
`sudo apt install kiwix-tools`. (Install this BEFORE you need it.)

## What do other people do to read the library?

1. Join the Wi-Fi network called **SPUD** using the password.
2. Open any web browser (Safari, Chrome, Firefox).
3. Go to: **http://10.42.0.1:8080**
4. Pick a library (Wikipedia, medicine, how-to sites) and search.

If the page will not load:
- Check you typed `http://` and the `:8080` at the end.
- Some phones complain the network "has no internet" and switch back to mobile data. Turn mobile
  data off, or choose "stay connected" / "use this network anyway".
- On the laptop, check the address with `ip addr` and look for the 10.42.x.x number.

## Can I do this from Windows instead?

Yes, if the stick can't boot on that laptop:
1. Windows Settings, Network and Internet, Mobile hotspot, turn it on. Note the network name and password.
2. Run the Windows version of kiwix-serve from the stick if it is there, pointed at the .zim files.
3. People join and browse to the laptop's hotspot address, usually **http://192.168.137.1:8080**.

## Tips

- Put the laptop up high and in the middle of the room or camp. Walls, bodies and metal cut range.
- Plug the laptop in. Serving many phones uses more power than reading alone.
- Only the library is shared this way. The AI is not shared, and people cannot change anything on the stick.
- Battery saving: the hotspot and server use much less power than running the AI.

## Map (spudnet.net/map)

- After Get more > Maps, phones and laptops on SPUD's Wi-Fi open **spudnet.net/map**: Alberta and BC down to street level, no internet.
- Tap anywhere to see its latitude and longitude, to read out over the radio or leave on the camp board.
- **Pin a spot** puts a marker on coordinates someone gives you (from a GPS, a radio call, or a phone's compass app).
- **Where am I?** Phones only share GPS with secure (https) websites, and SpudNet is a plain local one, so the page usually can't see where you are. Your phone still knows: its compass app, or the CoMaps app (works offline), shows your latitude and longitude; type them into Pin a spot.
- On the SPUD laptop itself: Tools (T) > Map opens it in the web browser.

## Secure SpudNet (padlock, and the map finds you)

- Once per phone: tap **Make SpudNet secure on this phone** at the top of SpudNet (or open spudnet.net/secure) and follow the three steps (get the SPUD certificate, turn it on in the phone's settings, open the secure address). After that, use **https://spudnet.net**: no warnings, and the map's **Where am I?** works.
- The SPUD certificate is fenced: it can only vouch for SpudNet's own names and the hotspot's addresses, never for a bank or any other real website.
- Each SPUD stick makes its own certificate, so a phone is set up once for each SPUD it uses. Plain http://spudnet.net keeps working for everyone else.
- A phone that is already set up goes to the secure version by itself, even if someone types plain spudnet.net.

## Warnings (fire, medical, bear, storm...)

- Anyone on SpudNet can tap **Send a warning** (top of the home page; also in the Library's top bar). Pick the kind, say where, add your name. On the SPUD laptop: press ! on the main menu, or Tools > Send a warning.
- It reaches every phone with a SpudNet page open (red banner, alarm sound, vibration, until they tap Seen), every SPUD laptop (flashing red screen), and other SPUDs on the same network, which pass it on to their phones.
- Phones on secure SpudNet send their GPS location with it: everyone gets a "Show on map" button. The SPUD running the Wi-Fi also adds a rough distance from its signal strength (very close / nearby / far).
- **All clear** ends a warning everywhere. Warnings end by themselves after 6 hours.
- Limits: a locked phone sees the warning when it's next opened (there's no internet to wake it), and a phone whose browser is in the background may get it up to a minute late. Keep a SpudNet page open on watch phones.
- Name each SPUD (Tools > Send a warning > Name this SPUD) so warnings say where they came from.
