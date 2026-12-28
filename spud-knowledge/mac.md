# Booting SPUD on a found Mac

## Will it work?

- **Intel Macs, about 2008 to 2017** (Mac mini, iMac, MacBook, MacBook Air, MacBook Pro): **yes.** These boot a SPUD stick like any laptop.
- **Intel Macs with a T2 chip, 2018 to 2020** (MacBook Pro/Air 2018+, Mac mini 2018, iMac Pro): **maybe.** They refuse outside drives unless someone with the Mac's admin password allows it in macOS Recovery: *Startup Security Utility > Allow booting from external media*. Even then the keyboard, trackpad and Wi-Fi often don't work on a normal Linux kernel. A USB keyboard and mouse help.
- **Apple Silicon (M1, M2, M3... 2020 and later):** **no.** They can't boot a SPUD stick. Use the Mac's own browser on SpudNet instead.
- **A firmware password** (a lock icon at power-on) blocks booting anything else. Without the password, use it as a SpudNet browser only.

How to tell: Apple menu > About This Mac, if it still starts macOS. "Chip: Apple M..." means Apple Silicon; "Processor: Intel" means Intel. A year of 2017 or earlier means no T2.

## Starting it

1. Plug the SPUD stick in (straight into the Mac, not a hub, if you can).
2. Power on while **holding the Option key** (Alt on a PC keyboard). Keep holding until drive icons appear.
3. Pick the one called **EFI Boot**.

A Mac mini needs a keyboard plugged in for this; any cheap USB keyboard works. A TV works as the screen over HDMI (older minis: Mini DisplayPort or Thunderbolt to HDMI adapter).

## Wi-Fi

Most older Macs have Broadcom Wi-Fi, which needs an extra driver on Linux. SPUD's **Health check (D)** says so if it does.

- Get the driver once, on a SPUD laptop while online: **G > Mac kit**. It keeps the driver and the tools to build it in ~/spud-debs/mac, and Plant carries it to other SPUDs.
- On the Mac, booted into SPUD: `bash ~/spud-debs/mac/install-on-the-mac.sh` (takes a few minutes, no internet needed).
- No driver? A cheap USB Wi-Fi stick, or a network cable to a router, works straight away.

## Good uses

- A Mac mini on a TV makes a great **SpudNet base**: big screen for maps, the library and movies, phones join its Wi-Fi.
- Old Mac laptops make fine potato laptops: batteries may be tired, so keep them plugged in.
