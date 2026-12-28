# SPUD on an Android phone or tablet

An Android phone or tablet can be a SPUD node. It shares the library, warnings, live chat, the camp board, the drop box, maps, books, and even a small AI, from its own hotspot or on a SPUD's Wi-Fi. It sips power compared to a laptop, and an SD card holds a big library.

## What you need

- An Android phone or tablet (Android 7.1 or newer), ideally with a big SD card.
- Four apps from SpudNet's **take-away shelf**, put there by **G > Android node kit** on a SPUD laptop while it's online:
  - **Termux**: a Linux terminal for Android. Use this one, not the Play Store's, which is too old to install packages.
  - **Termux-API**: lets SPUD pop up warnings and vibrate.
  - **Termux:Widget**: one-tap SPUD buttons on the home screen, so there's no typing after setup.
  - **Kiwix** (the full version): reads archives anywhere on the device and the SD card, and shares them from its own hotspot. The Play Store version can only open archives in its own folders.
- To install apps from the shelf, allow **Install unknown apps** for the browser when Android asks.

## Step 1: the library (Kiwix)

1. Install Kiwix from the take-away shelf.
2. Put archives (.zim files) on the device or SD card. The fastest way is by cable from a laptop, or with a card reader. Kiwix can also download them while online. If the device already has Wikipedia in Kiwix, that's done.
3. In Kiwix: **Hotspot**, tick the archives to share, then **Start**. It shows a QR code that other phones can scan. Keep its port at **8080**, so SpudNet's Library button finds it.

## Step 2: the SpudNet node (Termux)

1. Install **Termux** and **Termux-API** from the take-away shelf, and open Termux once.
2. Join a SPUD's Wi-Fi (the SPUD laptop has **W** on). In Termux, type the line SpudNet shows on its home page under **Android node**:

        curl http://10.42.0.1/android | sh

   (Use the SPUD's address, if it's different.)
3. Tap **Allow** when Android asks to let Termux use files. Big things (archives, models, maps, books) go in a **SPUD** folder on the device's storage, where Kiwix and file managers can see them.
4. Pick what to take. **SPUD itself and the notes** are enough for a node. Add books, maps, or a small AI model if there's room (see Step 4).
5. When it's done, two commands are ready in Termux:
   - **spud-node** runs the node: SpudNet, warnings, chat. It prints the address phones open, like http://192.168.43.1:8000.
   - **spud** opens the green-screen SPUD.

## Step 3: run it

**One-tap buttons (no typing):** install **Termux:Widget** from the take-away shelf. Long-press an empty spot on the home screen, tap **Widgets**, and drag **Termux:Widget** onto it. It shows four buttons that setup made:

- **SPUD node**: starts the node.
- **SPUD**: opens the green-screen SPUD.
- **Stop SPUD node**: stops it and lets the device sleep again.
- **Update SPUD**: on a SPUD's Wi-Fi, takes whatever's new from it.

The first tap may ask to let Termux:Widget run Termux: tap **Allow**. Termux, Termux-API and Termux:Widget must all come from the same place (the shelf has matching ones); mixing in a Play Store or F-Droid copy makes Android refuse them.

Or by typing:

- Turn on the device's own **hotspot** in Android settings (or keep it on a SPUD's Wi-Fi), then run **spud-node** in Termux.
- Phones on the hotspot open the address it printed. The page looks the same as any SpudNet. The **Library** button opens Kiwix's hotspot.
- Warnings and chat travel between this node and SPUD laptops on the same network.
- **Keep it running:** Android puts apps to sleep. In **Settings > Apps > Termux > Battery**, choose **Unrestricted** (or "Don't optimize"). spud-node also holds a wake lock while it runs. Keep the device plugged in when you can.

## Step 4: the AI (optional, slow)

- Phones and tablets run small models only: the **2B** (1.2 GB) runs on most, and the **4B** (2.6 GB) needs about 6 GB of RAM or more. Their storage size (64 GB, 256 GB) doesn't matter here: RAM does. Settings > About shows it.
- Tick the 2B or 4B model when you take SPUD over Wi-Fi. The last step installs the AI engine (llama.cpp) by itself.
- Expect a few words a second. Ask SPUD's search still answers instantly without the AI.

## What doesn't work on Android

- **W (Share Wi-Fi)** and **stealth mode**: Android doesn't let apps turn the hotspot on or hide it. Use Android's own hotspot settings.
- **The name spudnet.net**: phones use the number address instead.
- **Plant, Bluetooth nodes, the radio programs**: these are for laptops. (For radio on Android, use AndFlmsg from the take-away shelf.)

## Space, the SD card, and things already on the device

In SPUD on the phone or tablet: **T (Tools) > Phone and tablet**.

- **Storage**: how much room is left on device storage, the SD card and Termux, and where SPUD keeps its big things.
- **Find SPUD things on this device**: finds books (PDF, EPUB, text), maps, AI models, archives, videos and music anywhere on device storage and the SD card. It skips camera photos and videos, messaging apps and app data.
  - **Link** (recommended): nothing moves. SPUD adds a pointer to each file in its own folders, so Search, Ask SPUD, the AI and SpudNet can use it where it is. Wikipedia on the SD card stays where Kiwix keeps it.
  - **Move**: tidies device storage into the SPUD folder. Files on the SD card are linked instead, because Android doesn't let Termux move them, and archives always stay put for Kiwix. **Put moved files back** undoes it.
  - Books found this way go on your **Personal** shelf: searchable on the device, never sent over Wi-Fi. Videos and music are private too, unless you choose to share them on SpudNet.
- **Keep SPUD's big things on the SD card**: moves AI models, maps, books and movies to Termux's own folder on the SD card, and new downloads of those go there. Android **deletes that folder if Termux is uninstalled** or its data is cleared, and other apps can't open it, so keep another copy of anything precious, and archives stay with Kiwix.
- **Free up space**: clears Termux's leftover install files, runs SPUD's clean-up, or opens Android's storage settings for the big stuff (photos, apps, downloads).

If the SD card doesn't show up, run **termux-setup-storage** in Termux once and tap **Allow**.

## Bluetooth: Android joins a laptop hub (no Wi-Fi needed)

A SPUD laptop can be a **Bluetooth hub** (T > Bluetooth nodes > Be a hub). Android phones and tablets join it from their own settings:

1. While the hub's 2-minute pairing window is open, pair with **SPUD-...** in the phone's Bluetooth settings.
2. Tap the gear next to it and turn on **Internet access**.
3. Open the browser at **spudnet.net** (or 10.43.0.1).

There's no internet over it, only SpudNet: warnings, chat, books, the drop box, Get SPUD (updates) and the map. It reaches 10 to 30 m and is slower than Wi-Fi, but fine for messages, updates and books. A tablet running SPUD or spud-node over that link passes warnings and chat on to its own Wi-Fi.

A tablet can't be the Bluetooth hub itself: Android doesn't let apps run Bluetooth networking. iPhones can't join over Bluetooth at all: Apple doesn't allow it.

## Briar: phone to phone with no SPUD at all

**Briar** (on SpudNet's take-away shelf) sends encrypted messages straight between Android phones over Bluetooth or Wi-Fi, with no internet and no SPUD in the middle. Add contacts by scanning each other's codes face to face. Good for keeping a group in touch when they spread out beyond SPUD's range. Android only.

## A hotspot for a tablet that has none

Wi-Fi-only tablets often have no Mobile Hotspot setting. **TetherFi** (on SpudNet's take-away shelf) makes one without root: it starts a Wi-Fi Direct network named **DIRECT-...** that other phones (iPhones too) and laptops join like ordinary Wi-Fi, using the password TetherFi shows.

1. Install TetherFi from the take-away shelf. Turn on its **Always Alive** option, or let it run without battery limits.
2. Start its hotspot. Note the network name and password.
3. Start the node (**SPUD node** button, or spud-node). Phones join the DIRECT-... network and open the address the node prints, usually **http://192.168.49.1** (with :8000 if it says so).

Its proxy settings are only for sharing internet; SpudNet doesn't need them.

## Your tablet in the family

A phone or tablet running SPUD is a full node: it keeps warnings and check-ins, passes them to every SPUD it meets, and shows up on **Network** with its battery and free space. To make its warnings show as **verified**, join it to your family once: on the laptop, **T > Network and family key > Let a device join**; on the tablet, same screen, **Join another SPUD's family**, type the code. Android may pause Termux when the screen is off; leave **spud-node** running (it holds a wake lock) when you want it relaying.

## Keep it running with the screen off

Android puts apps to sleep to save battery, which can quietly stop SpudNet, the warnings relay or the TetherFi hotspot after a while. Once, on each phone or tablet: **Settings > Apps > Termux > Battery > Unrestricted**, and the same for **TetherFi**. With that and spud-node's wake lock, it serves for as long as the battery lasts.

## The AI on a phone or tablet

Phones and tablets have little memory for the AI: Android keeps a lot of it for itself. On a 4 GB tablet, SPUD starts the AI with a smaller working memory and on the fast processor cores only. If an answer still stops part way, Android closed the AI for using too much memory: SPUD says so, and uses even smaller settings next time. What helps most is a smaller model, about 1 GB (a 0.6B to 1.7B one). Search and the library work the same without any AI.

