# Solar and batteries, step by step

From "what do I need to run" to a working setup. The Power and solar calculator on SpudNet does the sums for you
(your town, your month). This note explains the steps and the traps. Books: the Power and electricity shelf
(Get more > Homestead, and Mind and heart).

The short version: **a panel charges a battery, the battery runs your things.** In between, a charge controller
looks after the battery, fuses protect the wires, and an inverter makes wall-plug power if you need it.

## 1. Add up what you use (watt-hours a day)

Watts x hours it actually runs x how many = watt-hours (Wh). Add them all up.
- A phone: 10 W x 2 h = 20 Wh. A laptop: 45 W x 4 h = 180 Wh. Five LED lights: 5 x 5 W x 5 h = 125 Wh.
- A fridge or freezer only runs part of the time: 100-150 W for about 8 hours a day, so 1000 Wh or more. That one
  item can be bigger than everything else together.
- Anything that heats (kettle, toaster, heater, hair dryer, electric stove) eats batteries. Cook and heat with fuel.
- Things on a wall plug go through an inverter: add about 12% for its losses, plus its idle draw (often 10-30 W
  even with nothing plugged in, 24 hours = 240-720 Wh). Switch it off when not needed, or run 12 V and USB things
  directly.

## 2. Battery

Battery Wh = your daily Wh x days without sun, divided by how much of the battery you'll use.
- **Lithium (LiFePO4):** use up to 80%. Light, lasts thousands of cycles. **Never charge it below 0 C**: it damages
  the cells. Keep it indoors or insulated, or buy one with a heater / low-temperature cut-off. It can discharge in
  the cold, just not charge.
- **Lead-acid, AGM, deep-cycle, golf-cart:** use only 50% if you want it to last. Heavy, cheap, tolerates cold
  charging, but loses capacity in the cold. A flat lead-acid battery can freeze and crack; a full one survives
  deep cold. Car starting batteries are not deep-cycle: they die fast when drained, but they work in a pinch.
- **Amp-hours:** Ah = Wh / volts. 1200 Wh at 12 V = 100 Ah.
- **12, 24 or 48 V:** 12 V is simplest for small setups and vehicles. Above about 1500-2000 W of inverter, go 24 V:
  half the current, thinner cables, less loss.
- Batteries in series add volts (two 12 V 100 Ah = 24 V 100 Ah). In parallel they add amp-hours (two 12 V 100 Ah =
  12 V 200 Ah). Only join batteries of the same type, size and age.

## 3. Panels

Panel watts = daily Wh / (sun hours x about 0.77). The 0.77 covers controller, wire, dirt, heat and the rest.
- **Sun hours** are not daylight hours: they're the full-strength-sun equivalent. In Edmonton a panel tilted at
  the latitude gets about 5.3 sun hours a day in June and only about 2 in December. Farther north it's worse:
  High Level gets about 1.2 in December. The calculator has the numbers by town and month.
- **The north-country truth:** covering December fully with solar alone takes about 3 times the panels June needs
  in Edmonton, and more than 4 times in High Level.
  Most people size for spring and fall, cut back in winter, and keep a generator or vehicle charging for the
  dark weeks.
- **Tilt:** facing south, tilted about your latitude (Edmonton about 54 degrees) is the best fixed angle all year.
  Steeper in winter (sheds snow, catches the low sun), flatter in summer. Upright on a railing or wall works
  surprisingly well in winter, and snow slides off.
- **Shade kills output.** One shaded cell can drag down a whole panel or string. Keep panels clear of trees, chimneys
  and snow; brush snow off with a soft broom.
- **Cold raises panel voltage.** On a -30 C morning, a panel's open-circuit voltage (Voc) can be 10-15% above the
  label. Panels in series add their voltages: make sure that cold total stays under the controller's maximum input.

## 4. Charge controller

- **MPPT** controllers turn panel voltage into extra current: 20-30% more energy, more in the cold, and they let you
  run panels in series at higher voltage (thinner wire). Worth it above about 200 W.
- **PWM** controllers are cheap and fine for one small panel matched to a 12 V battery.
- Size: panel watts / battery volts x 1.25. 400 W into 12 V: 400 / 12 x 1.25 = 42 A, so a 40-50 A MPPT.
- Set it for your battery type (lithium and lead-acid charge differently).
- **Hook-up order: battery to controller FIRST, then panels.** Taking it apart: panels off first, battery last.
  Many controllers can be damaged if they see panels with no battery. Cover panels with a blanket while wiring:
  they make power whenever there's light.

## 5. Inverter

- **Pure sine wave** for anything with a motor, a CPAP, medical gear, chargers and electronics. Modified sine is
  cheaper but makes motors run hot and some chargers fail.
- Size: everything that might run at once, plus 25%. Motors (fridge, freezer, pump, compressor, power tools) take
  3-5 times their running watts for a moment when they start: the inverter's surge rating must cover that.
- Big inverters draw big current from the battery: a 2000 W inverter at 12 V pulls about 190 A. That needs very
  thick, short cable and a big fuse right at the battery.
- An inverter-charger (like the Renogy PCL type) also charges the battery from shore power or a generator and
  switches over automatically.

## 6. Wire and fuses

- Wire size depends on current and length. Low voltage loses a lot over distance: keep 12 V runs short, and keep
  the loss under 3% (2% from battery to inverter). The calculator works out the gauge.
- **Every positive wire from a battery gets a fuse or breaker, as close to the battery as possible** (within about
  18 cm / 7 in). A dead short on a battery can weld tools, start fires and blow the battery apart.
- The fuse protects the wire: pick about 125% of the normal current, but never more than the wire is rated for.
- Fuse between panels and controller too, and use a disconnect switch so you can isolate each part.
- Use copper, crimp lugs properly (a loose lug gets hot), keep everything tight, and label it.
- Batteries give off hydrogen (lead-acid especially) when charging: ventilate, no sparks nearby. Wear eye protection
  around battery acid.

## A worked example: keeping SPUD and the basics going

Laptop 45 W x 4 h (180 Wh) + two phones (40 Wh) + four LED lights 5 W x 5 h (100 Wh) + radio charger (15 Wh) +
router 10 W x 10 h through the inverter (about 115 Wh). About 450 Wh a day. Leave a 15 W-idle inverter on all day
and it's about 800 Wh: the idle draw alone nearly doubles it.
- Battery for 2 days, lithium, 12 V: about 100 Ah (about 180 Ah with the inverter left on).
- Panels for Edmonton, tilted: about 150 W covers February to September; November and December need about 300 W
  (about 550 W with the inverter left on).
- Controller: 20-30 A MPPT. Inverter: a 300 W pure sine is plenty, or skip it and run the router on 12 V too.

## No panels at all? (apartments, renters, the broke)

- A **power bank** (20,000 mAh = about 74 Wh) charges a phone 4-5 times or a radio for weeks.
- A **car** is a generator on wheels: a 12 V USB charger or a small inverter while the engine idles (outside only,
  never in a garage: carbon monoxide). See Power the potato.
- One **100 W folding panel** on a balcony railing (upright works) and a small power station or a 12 V battery
  with a cheap controller keeps phones, a radio, lights and SPUD going most of the year.
- Salvage: RV and camper batteries, garden lights, panels from signs and sheds (Power from salvage).

Check against: Sandia National Laboratories, "Photovoltaic Power Systems and the National Electrical Code:
Suggested Practices", and the DOE/NASA "Photovoltaic Stand-Alone Systems" design handbook (both on the Power and
electricity shelf); your battery's and controller's own manuals; the electrical code where you live. Sun hours:
NASA POWER climatology.
