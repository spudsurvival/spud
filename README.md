# SPUD: Survival Pocket Universal Database

*The potato with a purpose.*

SPUD turns an old laptop, a USB stick or an Android phone into an offline survival library that keeps working when the internet, the cell network and the power grid don't.

- **Look things up with no internet:** Wikipedia and other offline archives (Kiwix), a library of survival, medical, repair and homesteading books, offline maps, and a small local AI that answers from them.
- **SpudNet:** the laptop becomes a Wi-Fi hotspot. Any phone that joins gets the library, maps, messages, a camp board, a radio page and games through its browser. No app, no internet.
- **Emergency tools:** check-ins and warnings, first aid, a solar and battery calculator, and a no-grid power guide.
- **Programs radios with no internet:** put channels on a Baofeng, Kenwood and hundreds more (via CHIRP's drivers) with a programming cable, from a laptop or straight from an Android tablet with a USB-C adapter. Reads and backs up the radio first, only fills empty channels. Plus Alberta/BC road channels, how to call for help, and a spoken mayday beacon.
- **Spreads and updates itself:** Plant copies SPUD onto another drive. SPUDs update each other over Wi-Fi or from a plugged-in SPUD drive, showing what's new and letting you pick. Phones and laptops on SpudNet can take a copy. An old Android phone or tablet can become a SPUD node.
- **Room to grow:** big archives, maps and AI models can live on an SD card or second drive. Downloads can run in the background and keep themselves up to date.
- **Built for potatoes:** a green-screen text menu that runs on 4 GB laptops, and a text-mode boot for machines with no desktop.

SPUD never sells anything, never needs an account, and never phones home.

## Install

Website (plain-language steps for phones and laptops): **https://benslarsen-create.github.io/spud/**

On an Android phone (in [Termux from F-Droid](https://f-droid.org/packages/com.termux/)) or a Linux laptop, paste:

```
curl -fsSL https://benslarsen-create.github.io/spud/install.sh | sh
```

## Getting started

SPUD runs on Linux. It's built on Pop!_OS 24.04 / Ubuntu 24.04, and Debian works for the light version.

```
python3 spud.py
```

The menu walks you through the rest. `G` (Get more) downloads books, archives, maps and models while you still have internet. `D` runs the health check. `H` is help.

- `spud-knowledge/00-START-HERE.md`: the plain-language guide (also readable inside SPUD).
- `SPUD-FIXING.md`: how SPUD is put together, for anyone fixing or extending it.
- `python3 spud.py --self-test` checks a machine without opening the menu.

The books, archives, maps and AI models are not in this repository. SPUD's download scripts (`spud-*.sh`) fetch them from their own free sources.

## Contributing

Fork it, fix it, make it fit your corner of the world: local radio channels, local plants, local frost dates. Please keep the spirit: offline first, works on old hardware, and nothing that gates or locks anyone out of their own SPUD.

## Licence

GNU General Public License v3.0 (see `LICENSE`). Any version you share must stay open too.
A few bundled pieces carry their own free licences: see `CREDITS.md`.
