# Power from Salvage: keeping SPUD charged with no grid, from junk

For when there's no wall power, no store, and you have a dump, a scrapyard or abandoned vehicles.
You don't need to be an electrician. You need a few salvaged parts, patience, and these rules.
If you have a store-bought power station, solar kit or a working vehicle, read "Power the Potato" first:
it's easier. This guide is for building it from what other people threw away.

## Read this first: what can kill you

- **Microwave ovens: do not open them.** Inside is a capacitor that can hold a deadly charge for days
  after unplugging, and a transformer that makes thousands of volts. People die taking these apart.
  Everything useful in a microwave can be found safer somewhere else. Leave them closed.
- **Old tube TVs and monitors (the deep, heavy kind, "CRT"): do not open them.** The picture tube holds
  a dangerous charge long after unplugging, and it can implode. Take the power cord and walk away.
- **Anything that plugs into the wall: never work on it while it's plugged in**, and treat the big
  round "cans" (capacitors) on power boards as live. You don't need the inside of a wall-power board
  for anything in this guide.
- **Lead-acid batteries (car, truck, UPS, mower)** contain acid that burns skin and blinds. Wear glasses
  if you have any, never tip them, and keep sparks and flames away: charging makes hydrogen gas, which
  explodes. Rinse acid off skin and eyes with lots of clean water for 15 minutes.
- **Lithium batteries (laptop, e-bike, scooter, tool packs)** can burst into flames that water barely
  slows. Never crush, cut, puncture or short them. Swollen, hot or hissing: move it outdoors onto dirt
  or gravel, away from people and buildings, and leave it.
- **Short circuits.** A car battery can melt a wrench or a ring in a second. Take off rings, watches and
  metal bracelets. Always connect the positive (+, red) last and disconnect it first, and put a fuse on
  every wire that leaves a battery.
- **Engines make carbon monoxide.** Never run a vehicle, generator or engine in a garage, shed, tent or
  any closed space. It has no smell and kills sleeping people.

## The one idea that makes this easy: make 12 volts

Almost everything SPUD runs on can be fed from 12 volts, because cars are everywhere:

- **Phones and tablets:** a car USB charger (cigarette-lighter plug). It turns 12 volts into the 5 volts a
  phone wants, and it protects the phone. Most accept anything from about 12 to 24 volts: read the label.
- **USB-C laptops:** a USB-C car charger marked PD, 65 watts or more.
- **Other laptops:** a 12 volt car laptop charger with the right tip, or a small inverter (12 V to 120 V)
  and the laptop's own charger.

So the whole job is: **get a 12 volt battery, keep it charged, and plug car chargers into it.**
Car chargers and 12 volt sockets are in every wrecked car, truck and RV, and in kitchen junk drawers.

What things need, roughly:

| Device | Power it draws | Hours from a half-used car battery (about 300 Wh) |
|---|---|---|
| Phone charging | 5 to 15 W | 20 to 60 phone charges |
| Tablet charging | 10 to 20 W | 15 to 30 hours |
| Office laptop, SPUD text mode | 15 to 40 W | 8 to 20 hours |
| Laptop running the AI on its graphics card | 100 to 200 W | 1.5 to 3 hours |

## The tool to find first: a multimeter

A multimeter (a "voltmeter") tells you whether a battery is any good, what a motor makes, and whether
you wired something backwards. Look in toolboxes, garages, workshops, electrical vans, school science rooms.

- Set it to **DC volts** (V with a straight line, often "20" or "200").
- Red probe to the + side, black to the - side. A minus sign on the reading means they're swapped: no harm.
- Never use the **amps** setting across a battery: that's a short circuit through the meter.

No meter? A 12 volt bulb (a car's brake light or interior light) touched across a battery tells you
roughly: bright is good, dim is weak, nothing is dead.

## Where the power hides: a dump and scrapyard list

**Take these (the gold):**

- **Car and truck batteries.** Even one that won't start an engine often still runs a phone charger for
  days. Test it (below). Also look in riding mowers, ATVs, boats, golf carts, motorcycles and snowmobiles.
- **UPS boxes** (the computer battery-backup boxes from offices). Inside: one or two sealed 12 volt
  batteries, often 7 to 9 amp-hours each, and sometimes the box still works as a charger and inverter.
  The batteries are often weak but not dead. **Read the label:** bigger UPS units join 2 or 4 batteries in
  a chain for 24 or 48 volts. Unbolt the link between them and use each one as its own 12 volt battery. Mobility scooters and power wheelchairs carry big 12 V deep-cycle ones.
- **RVs, campers, trailers, boats:** the jackpot. Solar panels, deep-cycle batteries, charge controllers,
  inverters, 12 volt sockets, 12 volt lights and fans, fuses and thick wire, all already made for this.
- **Cars and trucks (also wrecks):** the 12 volt socket with its wire, USB ports from the dash, the fuse box
  and spare fuses, inline fuse holders, battery clamps, jumper cables, thick wire, headlight and dome bulbs
  (useful as test bulbs and lights), and the alternator (advanced, see below).
- **Treadmills:** the best generator you'll find at a dump. The motor is a big permanent-magnet DC motor:
  spin it and it makes DC power, no electronics needed. Two thick wires, usually red and black.
- **Washers with a "direct drive" motor:** no belt, the motor sits right on the drum's shaft (behind the
  drum on many LG front-loaders, under the tub on Fisher & Paykel "SmartDrive" top-loaders). Look for a
  flat, round motor about the size of a dinner plate with magnets inside. These are permanent-magnet
  motors that make power when spun slowly: people build wind and water generators from them. They make
  AC on three wires, so they need a rectifier (below).
- **Cordless tools:** drills and their motors (small DC generators), and battery packs (18 to 20 volt lithium).
  A pack only helps if its charger works, or with a 12 V car tool charger.
- **Kids' ride-on cars:** 6 or 12 volt batteries and small DC motors.
- **Solar garden lights:** each has a small panel and a rechargeable AA or AAA battery. A box of them on a
  sunny windowsill charges AA batteries for a flashlight or radio, slowly.
- **Real solar panels** from roofs, sheds, road signs, cabins and trailers. Even a cracked panel often works.
  Most panels you'll find in garages, glove boxes and wrecks are small "battery maintainer" panels (2 to 5 watts,
  made to sit on a dashboard). Worth taking, but see "What a small panel really gives" below.
- **Portable power stations** (EcoFlow, Jackery, Bluetti and the like): battery, charger, solar input and USB
  and wall outlets in one box. If one still switches on, it's the whole system done for you.
- **Hand-crank radios and chargers:** a few watts of hard work, but they work in the dark.
- **Power banks, phone chargers, USB cables, car chargers** from junk drawers, offices and cars: take every one.
- **Exercise bikes:** some have a built-in generator that powers their own screen.

**Useful extras:** dryer drive belts and idler pulleys, washer belts and pulleys (for bike and wind builds),
bicycles and bike stands, thick copper wire from appliances (cut the plug off first), electrical tape,
switches, and diodes (below).

**Leave these:**

- Microwaves and tube TVs (see the top of this guide).
- Flat-screen TVs: nothing much for power. The board inside runs on wall power. Take the cord, the screws
  and the little speakers if you want them. **Don't break the screen of an older one:** many older LCD TVs have
  thin glass backlight tubes with mercury inside.
- Old heavy (transformer) battery chargers, printer power supplies and laptop bricks only help if you have wall
  power or a generator. Without one, take them for their wire and diodes: the big diodes bolted to a heavy old
  charger's metal fins are excellent blocking diodes.
- Dryer motors, and washer motors that drive the drum with a belt: these are induction motors and don't
  make power when spun. Take the belts and pulleys instead.
- Fridges, freezers, air conditioners: the gas inside is under pressure and harmful. Leave the sealed system alone.
- Big lithium packs from e-bikes, scooters and electric cars: they're high voltage and a fire risk. Without
  their own charger and know-how, leave them.

## Is this battery any good? (12 volt lead-acid)

Let it sit for a few hours unconnected, then measure:

| Volts | Means |
|---|---|
| 12.6 or more | full |
| 12.4 | about three quarters |
| 12.2 | about half: start charging |
| 12.0 | about a quarter |
| below 11.8 | flat, but may come back if charged soon |
| below 10.5, or one cell bubbles and gets hot while charging | a dead cell: use it as a last resort only |

Signs to walk away from a battery: cracked case, leaking, bulging sides, or frozen (a flat lead-acid battery
freezes and cracks in a Canadian winter; a full one doesn't).

## Build 1: phone or tablet from any 12 volt battery (15 minutes)

You need: a 12 volt battery, a 12 volt socket with its wires (from a car or a cheap adapter) or a car USB
charger, a fuse and holder (5 to 10 amps), wire, tape.

1. Find the socket's two wires. The centre contact is + (positive), the outer shell is - (negative).
   Check with the meter if unsure.
2. Put the fuse in the + wire, as close to the battery end as you can.
3. Connect - (black) to the battery's - post first.
4. Connect + (red, through the fuse) to the battery's + post last. Use clamps, or wrap the bare wire tightly
   around the post and hold it with a bolt, a hose clamp or lots of tape.
5. Plug in the car USB charger, then the phone.

No socket? Most car USB chargers have a spring contact on the tip (+) and side clips (-). You can tape wires
to those. Keep the + and - from ever touching each other.

## Build 2: laptop from the battery

- **USB-C laptop:** a USB-C PD car charger (65 W or more) in the socket from Build 1. Use a 15 amp fuse.
- **Barrel-plug laptop:** a car laptop charger with the right tip, or an inverter.
- **Inverter:** up to 150 watts can run from a socket; bigger ones clamp straight onto the battery with
  thick wire and a fuse near the battery. Pick one rated at least double the laptop charger's watts.

A laptop can flatten a car battery in an afternoon. Stop at 12.2 volts if the battery has to start a vehicle.

## Charging the battery: where the power comes from

### From a vehicle

The easiest charger is a running vehicle: jumper cables from its battery to yours for 30 to 60 minutes
while it idles. **Outdoors only.** Red to red (+), black to black (-), connected with the engine off.
A wreck with a good battery but no fuel is still a battery: borrow it.

### From solar panels

Best long-term answer, and panels are everywhere once you look.

**Never connect a panel straight to a phone, tablet or laptop.** A panel's voltage jumps around with the sun:
in full sun with nothing drawing from it, a "12 volt" panel reads 18 to 22 volts. And when a phone draws more
than a small panel can give, the voltage collapses and the phone just keeps starting and stopping. The battery
in between soaks up both problems: panel to battery, battery to car charger, charger to phone.

- **With a charge controller** (from an RV, cabin or solar kit): **battery first** (so the controller wakes up and
  sees a 12 volt battery), then the panel. Done: it stops when full and blocks the night drain. Either kind works:
  a simple "PWM" one is plenty for small panels; an "MPPT" one squeezes more out of big panels. A 5 to 10 amp
  controller covers anything up to about 100 watts of panels. Take power for your devices straight off the
  battery (through a fuse), not off the controller's "load" terminals, unless you know what those do.
- **Without a controller (small panels only):** a panel can trickle-charge a big lead-acid battery directly
  if the panel is small compared with the battery: its rated amps no more than about 1/50 of the battery's
  amp-hours (a car battery of about 50 Ah: a panel of 1 amp, about 15 to 20 watts, or less). Put a diode
  (below) in the + wire so the battery doesn't drain back into the panel at night, and **check the voltage
  every day: when it reaches 14.2 to 14.4 volts in sunshine, disconnect, and reconnect when it has dropped back
  to about 12.8 volts.** You are the controller. Bigger panels without a controller will boil the battery.
  **Never do this with a lithium battery** (phone, laptop, LiFePO4, tool or e-bike packs): overcharged lithium
  catches fire. Lithium only charges through its own charger or a controller set for lithium.
- Panel facts: point it south, tilt it steeply in winter, keep it clear of snow and shade. A shadow over one
  corner can cut its power by half. In northern winter, expect about a quarter of its label.
- Several small panels: connect panels of the same voltage + to + and - to - (parallel) to add their power.
- **Don't short a panel's wires together**, even a small one: it can arc and burn its own wiring and diodes.
  Tape the bare ends whenever you move it.

**What a small panel really gives.** A 5 watt maintainer panel in good direct sun puts roughly 300 to 400 mAh an
hour into a phone, after the losses in the battery and the car charger. Filling a phone from empty takes most of
a sunny day. Clouds cut it by half or more; heavy overcast, to almost nothing. A 100 watt panel is a different
world: it can keep a laptop going.

### From pedalling: the bicycle generator

A treadmill motor plus a bicycle makes a real charger. A fit adult can pedal about 50 to 100 watts for a while:
plenty for phones and tablets, and enough to top up a laptop over time.

You need: a treadmill motor (or any permanent-magnet DC motor), a bicycle, a stand or frame that lifts the rear
wheel (or a heavy wooden frame), a diode rated 10 amps or more, a fuse, wire, a meter, a 12 volt battery.

1. **Test the motor:** spin its shaft by hand with the meter on its two wires (DC volts). Any reading means
   it's a generator. Note which wire reads + when spun the way the wheel will turn it.
2. **Mount it** so the bike's rear tyre presses firmly on the motor's shaft or flywheel (friction drive), or
   run a belt from the wheel rim to the motor pulley. A small shaft on a big wheel spins it fast: good.
3. **Measure while pedalling at an easy pace.** You want about 14 to 15 volts. More than 16: pedal slower or
   use a bigger contact wheel on the motor. Less than 13: pedal faster or make the contact wheel smaller.
   (Volts rise with speed. A treadmill motor marked 130 V at 5000 RPM makes about 13 V at 500 RPM.)
4. **Wire it:** motor + to the diode's plain end, the diode's striped end to the fuse, fuse to the battery's +.
   Motor - to the battery's -. The diode stops the battery spinning the motor when you stop pedalling.
5. **Charge the battery, not the phone.** Pedal into the battery, and run the phone from the battery
   (Build 1). The battery smooths out the bumps, and the car USB charger protects the phone.
6. Stop and rest at 14.4 volts on the battery.

### From wind or water

The same motors work on a windmill or a water wheel. Direct-drive washer motors suit this well because they
make useful power at slow speeds.

- A **washer direct-drive motor** makes AC on three wires. Join them through a **three-phase rectifier**
  (six diodes, or a ready-made bridge rectifier from an old car alternator, a welder or a power supply)
  to get DC: three wires in, + and - out.
- Then treat it like the bicycle generator: diode, fuse, battery, and keep the battery under 14.4 volts.
  A windmill can spin faster than you'd pedal: in strong wind, disconnect it or tie the blades.
- Running water beats wind: it never stops at night. Even a small stream turning a wheel all day adds up.

### Car alternators (advanced)

An alternator makes real power, already regulated to battery voltage, but it needs to be spun fast (about
2000 to 5000 RPM at the alternator, which a belt from a big wheel can do) and it needs a battery connected
to wake it up. **Never spin one with no battery connected:** it can blow its own diodes. Use thick wire
(10 gauge or thicker) and a fuse to the battery. It's the best choice for an engine, a strong stream or a geared bicycle rig. It's hard to turn
by pedal alone at full output. If you find one with its wiring diagram, use it; otherwise the treadmill motor
is easier.

## Diodes, fuses and wire: the small parts that keep it safe

- **Diode:** a one-way valve for electricity. The striped end is the way current goes out. A diode only stops
  the battery draining back at night: **it does nothing to stop overcharging.** "Schottky" diodes (1N5819 is
  1 amp, 1N5822 is 3 amps) waste less power than ordinary ones (1N4007 is 1 amp, 1N5408 is 3 amps): use them
  on small panels, where every bit counts. Find them on
  power supply boards (black ones marked 1N5408 handle about 3 amps; square or flat "bridge rectifiers" with
  4 legs often handle more, printed on them), in car
  alternators (the rectifier pack), and in solar panel junction boxes (the boxes on the back hold diodes).
  Use one rated for more amps than you'll push. Each one costs about half a volt.
- **Fuse:** put one in every + wire, close to the battery. Car fuses and their holders are everywhere.
  Size: phone charger 5 to 10 amps, laptop charger 10 to 15 amps, inverter: what its manual or label says.
- **Wire:** thicker for more current, shorter is better. Warm wire means too thin or a loose joint: fix it.
  Wire size is in "gauge" (AWG): a SMALLER number is THICKER wire.

  | Job | Wire, at least |
  |---|---|
  | small panel to battery, phone charger | 18 gauge (thin lamp cord) |
  | laptop car charger, 100 W panels | 14 gauge (a thick extension cord's wires) |
  | alternator, bicycle or wind generator | 12 to 10 gauge |
  | inverter over 300 W | car battery cable |
- **Clean every connection.** Dirty, corroded wire and crusty battery clamps are the most common reason a
  salvaged setup doesn't work. Scrape terminals to bright metal, cut wire back to clean copper, clamp tight.
- **Joints:** twist tightly, tape well, and keep + and - joints apart. Loose joints get hot.

## Hand-crank chargers

A few watts of hard cranking: enough for an emergency call or text, not to run anything. If it has a USB port,
plug the phone in directly. If it makes 12 volts, connect it to the battery through a diode, like the bicycle.

## Making it last

- **Charge in this order:** phones first (talking, texts, radio apps, light), tablets second (maps, notes, the
  library), laptops last: they draw by far the most.
- Tablets charge very slowly from a plain 5 volt USB charger (they like faster USB-C chargers): turn the screen
  off or switch the tablet off while it charges, or it may not gain at all.
- Lead-acid batteries hate being left flat. Charge them back up the same day if you can.
- Lithium batteries hate the cold: don't charge them below 0 °C. Lead-acid hates it too, but survives if full.
- Run SPUD in text mode, screen dim, and search without the AI when you can: it can triple the hours.
- Charge phones in the daytime from the sun or the bike, and save the battery for night.
- Keep everything dry, off the ground, and out of reach of children and animals.

## Quick answers

- **Can I charge a phone straight from a car battery with a cut USB cable?** No: 12 volts will kill it.
  Use a car USB charger (it makes the 5 volts).
- **Can I connect a solar panel straight to a phone?** Not safely. Panel to battery, battery to car charger, phone.
- **Can I use a car's voltage regulator as a solar controller?** No: it controls an alternator, not a panel.
- **Can I mix a lead-acid and a lithium battery on one controller?** No: they need different charging voltages.
- **Should I salvage the parts inside a microwave?** No. Some guides say to discharge the capacitor with a
  screwdriver first. Don't: it and the transformer beside it can kill, and nothing in there is worth it.
- **The battery reads 13 volts or more right after charging?** Normal. Let it rest for a few hours to see its real level.
- **My generator makes 30 volts.** Slow down, or gear it down, or it will overcharge the battery. Aim for 14 to 15.
- **Nothing reads on the meter.** Check the meter is on DC volts and the probes are in the V and COM holes.
