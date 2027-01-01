# SpudNet over a Wi-Fi router (a router up high, and a repeater)

A laptop's own hotspot reaches a house and a yard. A Wi-Fi router mounted up high, with a second one as a
repeater, can cover a whole camp, a farmyard or a property. Phones and laptops already know how to use Wi-Fi,
so nothing new is needed on them.

## What to get

- **A travel router that runs on low voltage.** GL.iNet routers (Beryl, Slate, Mango and others) are a good fit:
  small, cheap, run on USB-C or 12 V (check the label on yours), and run OpenWrt, which lets you make
  `spudnet.net` work for everyone (below).
- **A second router or a repeater** if one doesn't reach far enough. Same brand makes it easy.
- **A network cable** for the SPUD laptop if it sits near the router: faster, and the laptop's own Wi-Fi stays free.
- Optional: a weatherproof box, a mast or a tree to go up, and a PoE injector (one cable carries power and data up
  the mast: see "Power your router" in the power-the-potato note).

## Where to put it

- **Height beats everything.** A router on a mast, a roof peak or high in a tree reaches several times farther
  than one on a table. Aim for clear sight over the area you want covered.
- **Use 2.4 GHz for range.** 5 GHz is faster but doesn't go as far and is stopped by trees and walls.
  On 2.4 GHz pick channel 1, 6 or 11 (whichever is quietest).
- **Antennas:** if it has adjustable antennas, point them straight up for coverage around the router.
- **Keep it dry and shaded.** A vented weatherproof box; sun on a closed box cooks electronics.

## The repeater

- Put it about halfway between the main router and where coverage runs out, where it still gets a good signal
  from the main router (two bars or more on a phone standing there).
- **Give it the same Wi-Fi name and password** as the main router ("repeater" or "extender" mode, or a mesh
  setting on GL.iNet). Phones then move between the two without noticing.
- A cable between the two is better than Wi-Fi, if you can run one: each Wi-Fi hop halves the speed.

## Set up

1. Set the router's Wi-Fi name (SSID) and a password. WPA2 or WPA3. Tell your people the password.
2. Connect the SPUD laptop: a network cable into a LAN port, or join the router's Wi-Fi (Tools > Wi-Fi: join a network).
3. In SPUD: **Tools > Use a router**. SPUD shows its address in big letters and a code to scan with a phone camera.
4. Phones join the router's Wi-Fi and scan the code, or type the address (like http://192.168.8.23),
   or `spud.local` (works on iPhones, Macs, Windows and Linux; not reliably on Android).

## Keep the address from changing

Routers hand out addresses and can give the laptop a different one tomorrow. Tell the router to always give the
SPUD laptop the same one ("DHCP reservation" or "static lease"):
- GL.iNet: Admin panel > Clients (or Network > LAN) > find the SPUD laptop > Reserve IP / Bind.
- Other OpenWrt routers: Network > DHCP and DNS > Static Leases > add the laptop.

## Make "spudnet.net" work for everyone

On SPUD's own hotspot, phones type `spudnet.net`. On a router they can too, if the router is told that name
belongs to the SPUD laptop. On GL.iNet and other OpenWrt routers:
1. GL.iNet: Admin panel > System > Advanced Settings > open LuCI (the full OpenWrt settings).
2. Network > DHCP and DNS > find the **Addresses** box (on older versions: the General tab, "Addresses").
3. Add:  `/spudnet.net/192.168.8.23`   (use your SPUD laptop's reserved address), Save and Apply.

Now every phone on the router opens `http://spudnet.net`, exactly as on the hotspot.

## Tips

- **One SPUD laptop holds the library; the others just join.** Other SPUDs on the same router find each other
  by themselves: warnings, chat, check-ins and updates work across them.
- **No internet is needed.** The router doesn't need to be connected to anything but power.
- **A Starlink or phone's internet** can plug into the router too, if you have it: everyone gets both.
- **Print the address and the QR code** and tape it where people gather.
- **Battery check:** a router is one of the smallest loads you'll run, about 3 to 12 W. See "Power your router"
  in the power-the-potato note.
