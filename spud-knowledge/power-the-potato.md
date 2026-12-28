# Power the Potato: keeping a laptop running with no wall power

Short answers for keeping a laptop (the "potato") alive from a vehicle, batteries or solar.
No store, no gear, only junk? See "Power from Salvage" (power-from-salvage): building a charger from
scrapyard and dump parts, safely.
Check the label on the bottom of the laptop or on its charger brick: it lists the VOLTAGE (V)
and WATTS (W) or AMPS (A) the laptop needs. Most laptops want 19 to 20 volts and 45 to 90 watts.
Gaming laptops can want 180 to 330 watts.

## The laptop has no charger. What do I do?

1. Look at the charging port.
   - USB-C port with a lightning bolt or "PD" symbol: any USB-C Power Delivery charger of
     45 watts or more will usually work, including phone fast-chargers (slowly) and USB-C car chargers.
   - Round barrel port: you need a charger with the same voltage and the same plug size.
     Universal laptop chargers come with interchangeable tips. Match the voltage first, then the tip.
   - Brand-shaped port (old Apple MagSafe, some Lenovo square ports): you need that brand's charger
     or a matching adapter.
2. Search other laptops, offices, vehicles and electronics stores for a charger with the same
   plug and voltage. A charger with HIGHER watts than needed is fine. LOWER watts may charge
   slowly or not at all.
3. Never force a plug that does not fit, and never use a charger with a different voltage.

## How do I run a laptop from a car or truck?

Safest to riskiest:

1. **USB-C car charger (PD, 65 watts or more)** in the 12 volt socket, if the laptop charges by USB-C.
2. **Car laptop charger** (a 12 volt DC adapter made for laptops) with the right tip.
3. **Small power inverter** (12 volt DC to 120 volt AC), then plug in the laptop's normal charger.
   - Up to about 150 watts: plugs into the 12 volt socket.
   - Bigger than about 150 watts: clamp straight onto the battery terminals. Red to positive (+), black to negative (-).
   - Pick an inverter rated at least double the laptop charger's watts.

Rules:
- **Never run an engine in a garage, shed, tent or any closed space.** Exhaust has carbon monoxide,
  which has no smell and kills. Keep the exhaust pipe clear of snow.
- Without the engine running, a laptop can flatten a car battery in a few hours. Start the engine
  for about 20 to 30 minutes every few hours, or watch the battery voltage (below).
- Never connect a laptop directly to battery wires. The voltage is wrong and it can destroy the laptop.

## How long will a car battery run the laptop?

Rough rule: a typical car battery holds about 50 amp-hours at 12 volts, about 600 watt-hours.
Only use about half before recharging, or the battery is damaged and may not start the vehicle.
So you have about 300 usable watt-hours.

- Laptop drawing 60 watts (office laptop, light use): about 4 to 5 hours.
- Laptop drawing 150 watts (gaming laptop with the AI running on the graphics card): about 2 hours.
- Inverters waste about 10 to 15 percent, so expect a little less.

Battery voltage with the engine OFF and rested: 12.6 volts is full, 12.2 volts is about half.
Stop drawing power at about 12.2 volts if you still need to start the vehicle.

## How do I make the laptop use less power?

- Use SPUD mode (text only, no desktop). It uses much less power than the desktop.
- Turn the screen brightness down. The screen is one of the biggest power users.
- Search without the AI when you can. The AI makes the processor and graphics card work hard.
- Use the smallest AI model that answers your question.
- On NVIDIA laptops, cap the graphics card: `sudo nvidia-smi -pl 80` (lower number = less power, slower answers).
- Unplug USB devices you are not using.
- Shut the laptop down, not sleep, when you are done for a while.

## Can I charge from solar?

Yes. You need four parts:

1. **Solar panel.** 100 watts is a good minimum for a laptop. In northern winter, expect a panel to
   give only about a quarter of its rated watts on a good day, less when cloudy.
2. **Charge controller.** Sits between the panel and the battery. Never connect a panel straight to a
   battery or a laptop.
3. **Battery.** A 12 volt deep-cycle or lithium (LiFePO4) battery, or a "power station" box that has
   the controller and inverter built in.
4. **Inverter or USB-C/car-style outlet** to power the laptop from the battery.

Point the panel south. In winter, tilt it steeply (close to upright) to catch the low sun.
Keep it clear of snow and shade. Even a small shadow cuts output a lot.

## Cold weather and batteries

- Most lithium batteries (laptop, phone, power station) must NOT be charged below 0 degrees Celsius.
  Charging them frozen can damage them permanently or start a fire. Warm them to room temperature first.
- Cold batteries run out faster. Keep laptops, phones and spare batteries warm, inside a coat or a sleeping bag.
- Lead-acid car batteries lose a lot of power in deep cold and a flat one can freeze and crack.

## Battery safety

- A swollen, hot, hissing or smoking lithium battery is a fire risk. Move it outside onto dirt or gravel,
  away from people, and do not charge it again.
- Car batteries can release explosive hydrogen gas while charging. No sparks or flames near them.
  Connect the clamps before switching anything on, and disconnect after switching off.
- Use the right size fuse on any wire connected to a battery.

## Other power sources

- **Generator:** run it outside, at least 6 metres from doors and windows, never indoors.
- **Another laptop's charger** that matches voltage and plug: fine.
- **Power bank with USB-C PD output (60 watts or more):** can run or top up many USB-C laptops.
- **Vehicle with an inverter outlet** (many trucks have a 120 volt plug in the box or cab): plug the charger in directly.
