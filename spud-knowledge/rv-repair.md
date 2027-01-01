# RV and camper repair: find the fault by symptom

Most RV breakdowns are a handful of simple faults: low 12-volt power, no propane
getting through, a bug or a nest in a burner, a blown fuse, or a dirty contact.
Check those first before you blame a board or a part. The Get more pack
"RV and camper repair" adds the makers' own service manuals (Library > RV and
camper) with wiring diagrams, part values and step-by-step tests.

## Safety first

- **Smell propane:** turn the tank off at the bottle, no flames, no switches, open doors. Find leaks with soapy water, never a flame.
- **Carbon monoxide:** a working CO alarm is not optional with a furnace, generator or stove running. Headache, dizzy, sleepy, sick = get out into fresh air.
- **120-volt side:** unplug shore power and shut the generator and inverter off before opening anything that plugs in.
- **Air conditioner capacitors** hold a deadly charge even unplugged. Don't touch the terminals unless you know how to discharge them safely.
- **Ammonia smell or yellow powder behind the fridge** means the cooling unit is leaking. Turn the fridge off and don't run it. It can't be fixed in the field.

## The tools that fix most things

Multimeter (volts and ohms), test light, assorted fuses (ATC blade and glass),
wire brush and fine sandpaper or emery cloth, electrical contact cleaner, a
can of compressed air, soapy water in a spray bottle, a long thin brush or pipe
cleaners, nut drivers (1/4" and 5/16"), adjustable wrench, pliers, electrical
tape, spare crimp connectors.

---

## Battery and 12-volt power

Almost every gas appliance (water heater, furnace, fridge) needs good 12-volt
power to light. **Low 12 V causes more "broken appliance" calls than anything else.**

**Nothing on 12 V works (lights, fan, pump):**
1. Battery disconnect switch on? (Often near the door or the battery.)
2. Battery voltage at the battery: 12.6 V full, 12.2 V half, under 12.0 V nearly flat. Under 10.5 V most appliances won't run.
3. Main fuse or breaker between battery and panel.
4. Clean and tighten battery terminals. A white or green crusty terminal can read fine with no load and fail under load.

**12 V dead even though shore power is plugged in:**
1. The converter turns 120 V into 12 V and charges the battery. Is its 120 V breaker on?
2. Converter's own fuses, usually on the front of the power panel. Two big fuses often marked "reverse battery": if the battery was ever hooked up backwards, these blow.
3. Converter output: with the battery disconnected, a working converter reads about 13.2 to 14.4 V at its output. Zero means the converter is dead or not getting 120 V.

**One 12 V thing doesn't work:** check its fuse in the 12 V panel first, then its switch, then the wire at the device with a test light.

---

## Water heater (gas, DSI: direct spark ignition)

How it works: you flip the switch inside, the board sparks and opens the gas
valve. If it doesn't sense a flame, it tries about three times and then
**locks out** (on most models a red light comes on inside).

**Won't light, clicking or sparking but no flame:**
1. **Propane:** is the tank open and not empty? Do the stove burners light? If the tank was just changed or the lines were opened, there's air in the line. Light a stove burner and let it run a minute to purge, then try the water heater again.
2. **Reset the lockout:** switch off, wait 30 seconds, switch on. Try two or three times.
3. **12 V at the water heater:** needs roughly 10.5 to 13.5 V **while it's sparking**. A weak battery can spark but not open the valve. Plug in or start the generator and try again.
4. **Burner tube:** outside, open the access door. Spiders, mud wasps and mice love the burner tube. Shine a light in, clean it out with a long brush or compressed air.
5. **Electrode (the spark tip):** clean it with fine sandpaper. The gap from the tip to the burner should be about 1/8 inch. It must also be the flame sensor on most models, so a sooty or corroded tip means "no flame sensed" and lockout even when it lit.
6. **Wind** blowing straight into the vent can blow it out. Turn the rig or shield the vent.

**No spark at all:** switch, fuse for the water heater, the high-limit cut-off
(ECO). Some Atwood models have a red reset button; Suburban's cut-off is in the
thermostat block. Then the wire to the board, then the board itself.

**Lights then goes out after a few seconds:** flame sensing. Clean the electrode
and its ground wire, check the burner is lined up with the flame visible over the
electrode, check propane pressure (a freezing or failing regulator).

**Electric mode not heating:** the tank must be **full of water before turning
electric on**, or the element burns out in seconds. Check the element's breaker
and switch. An element reads about 10 to 15 ohms with the power off and the
wires off; open (no reading) means it's burned out.

**Tank and anode:** Suburban steel tanks have an anode rod: check it yearly and
replace when mostly eaten away. Atwood aluminum tanks have no anode; don't put
one in. Drain the tank to winterize, with the bypass valves set.

---

## Fridge (absorption: propane and electric)

These have no compressor. Heat (a flame or an electric element) boils ammonia
through the coils at the back. They are slow: **8 to 24 hours to get cold**
from warm.

**Not cooling on propane but fine on electric:** burner and flue. Outside,
behind the lower fridge vent: clean the burner, blow out the burner orifice
(don't poke it with wire, it's a precise hole), check for spider webs, clean the
flue tube with a flue brush. Check propane and 12 V as for the water heater.

**Not cooling on electric but fine on propane:** 120 V outlet behind the fridge,
fridge fuse, then the heating element (resistance value is in the service
manual: a typical one is a few tens of ohms; open = burned out).

**Not cooling on either:**
- **Level:** absorption fridges must be roughly level when running (within about 3 degrees on modern ones). Parked off level for days can damage the cooling unit.
- **Airflow:** the back of the fridge needs air from the lower vent up to the roof vent. Hot weather and blocked vents kill cooling. A small 12 V fan behind the coils helps a lot.
- **12 V:** the control board needs 12 V even on propane or electric.
- Still nothing after a full day level and ventilated: the cooling unit has likely failed. Check for ammonia smell or yellow residue.

**Error codes:** most Dometic and Norcold models show a code or flash a light.
The service manuals in the pack list what each means.

---

## Furnace

Sequence: thermostat calls, the blower starts, the **sail switch** closes when
the blower spins fast enough, then the board sparks and opens the gas valve.

**Blower runs, never lights (cold air):**
1. Propane open? Stove lights?
2. **12 V at the furnace above about 12 V.** A weak battery spins the blower too slowly to close the sail switch. This is the number one furnace fault.
3. **Sail switch** stuck or dirty: blow it out, clean the contacts. Lint and pet hair in the blower cause it.
4. Lockout: turn the thermostat off for 30 seconds and try again.
5. Outside vent blocked by a nest, snow or ice.
6. High-limit switch tripped from overheating (see "cycles" below).

**Blower doesn't run at all:** thermostat set to heat and above room temp,
thermostat batteries, furnace fuse, furnace on/off switch (some have one on the
unit), then the board and the motor.

**Lights then cycles off quickly, or runs and shuts down:** not enough air.
Open the floor ducts and registers, make sure the return air grille isn't
blocked by a blanket or storage. The limit switch is doing its job.

**Smells of soot or burns your eyes:** shut it off and ventilate. Don't run it until checked.

---

## Air conditioner (rooftop)

1. **Breaker** and enough power: a 30 amp hookup or a generator of at least about 3000 W for one 13,500 BTU unit. Low voltage (under about 108 V) hurts the compressor.
2. **Fan runs, no cold:** compressor not starting. Common cause is the start/run capacitor (see safety). A soft-start kit helps it start on small generators.
3. **Freezing up (ice on the coil):** dirty filters, running on "cool" on a cool night. Clean the filters, run fan only to thaw.
4. Leaking inside: the drain holes on the roof unit are blocked, or the gasket between unit and roof is crushed or old.

---

## Water pump and plumbing

- **Pump runs and never stops:** tank empty, a faucet open, a leak, or the winterizing valve left in "bypass".
- **Pump cycles on and off with all taps closed:** a slow leak somewhere, or the pump's check valve. Listen and feel along the lines, check under the sink and toilet.
- **Pump runs, no water:** empty tank, frozen line, clogged pump strainer (clean it), air lock (open a tap and let it run).
- **Low pressure at one tap:** clean the aerator screen.
- **Freezing:** drain or keep heat in the plumbing bay. A frozen line can split and leak only once it thaws.

---

## Propane system

- Regulator freezing up in cold weather (frost on it, appliances dying out): keep it covered and out of wind, keep tanks over half full in deep cold, use a two-stage regulator in good shape.
- Two-tank changeover: the indicator shows red when the first tank is empty.
- Propane alarm chirping: often a low battery voltage alarm, not gas. Check the label.
- Leak test with soapy water: bubbles = leak.

---

## Slide-outs

1. **12 V at the controller:** slide motors draw a lot. Plug in or run the generator and try again. Low voltage is the most common cause.
2. Error codes: the controller flashes them. The Lippert troubleshooting sheets in the pack list each code.
3. Obstruction outside or inside (a mat, a branch, ice on the top).
4. **Stuck out:** In-Wall (Schwintek) and through-frame slides have a manual override. The steps are in the Lippert manual override sheet in the pack. Read it before forcing anything; running past the stops can damage the room.

---

## Generator (Onan and others)

- **Cranks but won't start:** fuel. Motorhome generators stop drawing fuel at about a quarter tank on purpose so you don't strand the vehicle. Prime (hold the stop/prime switch) before starting.
- **Starts then shuts off:** low oil level (check the dipstick, top up), or a fault code (the start switch light flashes it: count the flashes and look it up in the operator manual).
- **Runs but no power inside:** the generator's own breaker on the unit, the transfer switch, the main breaker.
- Run it under load once a month for half an hour. Old fuel varnishes the carburetor.

---

## Seasonal checklist

- Spring: sanitize the fresh water tank, check propane leaks, test CO and smoke alarms, clean burners and flues, check roof sealant.
- Fall: drain or winterize the water system, drain the water heater, pull the battery or keep it charged (a flat battery freezes and cracks).
- Any time: tighten battery connections, check tire age and pressure, wheel bearing grease on trailers.

## Where to look next

The pack's manuals are organized by appliance. Find your appliance's brand and
model on its label (inside the access door, behind the fridge's lower vent, on
the furnace casing, on the roof unit's shroud or ceiling box) and open the
matching manual. Ask SPUD with **A** using the model number for the right page.
