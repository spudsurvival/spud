# How to start SPUD on any laptop

SPUD lives on this USB stick. It runs its own system, so it does not matter what is on the laptop.
The laptop is just a screen, keyboard and memory. Nothing on the laptop gets changed.

## Quick steps

1. Shut the laptop fully off. Plug the SPUD stick into a USB port.
2. Press the power button, then immediately tap the BOOT MENU KEY over and over (see the table).
3. A list of drives appears. Pick the one that says USB, or the stick's brand name. Press Enter.
4. A SPUD menu appears. Pick **SPUD (text mode)** for old or slow laptops, or the normal desktop for fast ones.

If Windows starts instead, you missed the key. Shut down and try again, tapping sooner and faster.

## Boot menu keys by laptop brand

| Brand | Boot menu key | Setup (BIOS) key |
| --- | --- | --- |
| Dell | F12 | F2 |
| HP | Esc, then F9 | Esc, then F10 |
| Lenovo | F12 (or Fn+F12), or the tiny Novo button/pinhole | F1 or F2 |
| Acer | F12 (may need turning on in setup) | F2 |
| ASUS | Esc or F8 | F2 or Del |
| MSI | F11 | Del |
| Toshiba / Dynabook | F12 | F2 |
| Samsung | Esc or F10 | F2 |
| Microsoft Surface | Hold Volume Down, then press power | Hold Volume Up, then press power |

Unknown brand: try F12, then Esc, then F11, then F10, then F9. The first screen often shows the key briefly.

## The stick does not show up, or the laptop refuses it

Most likely **Secure Boot** is blocking it. Turn it off:

1. Shut down. Power on and tap the SETUP (BIOS) key from the table.
2. Find the Security or Boot tab (arrow keys to move, Enter to choose).
3. Set **Secure Boot** to **Disabled**.
4. Save and exit (usually F10, then Yes).
5. Use the boot menu key again and pick the USB stick.

Windows on that laptop may ask for a "BitLocker recovery key" the next time it starts. That only
matters if you need files stored inside that laptop. It does not stop SPUD from running.

Other fixes:
- Try a different USB port, especially a port on the laptop itself, not a hub.
- In setup, look for "USB boot" and make sure it is Enabled.
- In setup, if there is "Legacy / CSM" and "UEFI", choose UEFI.
- If setup asks for a password you do not have, do not fight it. Find another laptop.
- Very old laptops (around 2011 and earlier) may not start this stick at all. You can still plug the
  stick into them while they run Windows and open the files (see START HERE).

## How do I shut down safely?

In SPUD, press Q to quit, then type `systemctl poweroff` (no password needed) or choose Shut Down from the menu.
On the desktop, use the power menu in the corner. Wait for the screen to go dark before unplugging the stick.
Pulling the stick out while running can damage files on it.

## Which mode should I pick?

- **SPUD text mode:** for old, slow or low-memory laptops, and to save battery. Everything works with the keyboard.
- **Desktop:** for fast laptops. Gives you maps, PDF reader windows and the full AI app.

## The laptop is very slow

- Use SPUD text mode.
- In SPUD, use Search (no AI) first.
- Choose a smaller AI model in SPUD's Model menu, or run without AI. The library still works.
