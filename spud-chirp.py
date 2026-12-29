#!/usr/bin/env python3
"""SPUD's bridge to CHIRP's own radio drivers, for SpudNet's "Program a radio" page.

CHIRP (GPL, chirpmyradio.com) does all the radio talking; this only drives it and answers in JSON.
SPUD puts CHIRP's Python library in ~/.spud/chirp-lib (the Radio kit unpacks CHIRP's .whl there).

    spud-chirp.py radios                                   the radios CHIRP can read and write by cable
    spud-chirp.py ports                                    programming cables plugged in
    spud-chirp.py download RADIO_ID PORT OUT.img           read the radio into an image (the backup)
    spud-chirp.py channels IMG                             the channels in an image
    spud-chirp.py import IMG CSV OUT.img [FIRST_SLOT]      copy a CHIRP .csv's channels into empty slots
    spud-chirp.py remove IMG OUT.img 5,12,60              empty those channels (tidying duplicates)
    spud-chirp.py upload IMG PORT                          write an image to the radio
"""
import glob, json, os, sys

# Wherever the Radio kit put it: this user's home, the home this script sits in, or the sudo user's
# (SpudNet can run under another user, whose ~ has no CHIRP).
_libs = [os.path.expanduser("~/.spud/chirp-lib"), os.path.join(os.path.dirname(os.path.abspath(__file__)), ".spud", "chirp-lib")]
if os.environ.get("SUDO_USER"): _libs.append(os.path.expanduser("~" + os.environ["SUDO_USER"] + "/.spud/chirp-lib"))
_libs += sorted(glob.glob("/home/*/.spud/chirp-lib"))
for _d in reversed([d for i, d in enumerate(_libs) if os.path.isdir(d) and d not in _libs[:i]]):
    sys.path.insert(0, _d)


def out(x, code=0):
    print(json.dumps(x)); sys.exit(code)


LIB = os.path.expanduser("~/.spud/chirp-lib")


def _place(src_pkg, how):
    """Copy a found chirp/ package into ~/.spud/chirp-lib (swapped in whole, so a half-copy never sticks)."""
    import shutil
    tmp = LIB + ".new"
    shutil.rmtree(tmp, ignore_errors=True); os.makedirs(tmp)
    shutil.copytree(src_pkg, os.path.join(tmp, "chirp"))
    open(os.path.join(tmp, ".from"), "w").write(how)
    shutil.rmtree(LIB, ignore_errors=True); os.rename(tmp, LIB)
    return True


def build_lib():
    """CHIRP's Python library for the phone page, made from what this SPUD already has: the CHIRP AppImage
    (CHIRP itself is inside it), or, when online, CHIRP's source on GitHub. No file hunting for the person."""
    import shutil, subprocess, tempfile, tarfile, urllib.request
    apps = sorted(glob.glob(os.path.expanduser("~/spud-debs/radio/chirp/*.AppImage")) +
                  glob.glob("/home/*/spud-debs/radio/chirp/*.AppImage"), key=lambda f: -os.path.getmtime(f))
    for a in apps:
        work = tempfile.mkdtemp(prefix="spud-chirp-")
        try:
            os.chmod(a, os.stat(a).st_mode | 0o111)
            subprocess.run([a, "--appimage-extract"], cwd=work, capture_output=True, timeout=600)
            hits = sorted(glob.glob(os.path.join(work, "squashfs-root", "**", "chirp", "directory.py"), recursive=True), key=len)
            if hits: return _place(os.path.dirname(hits[0]), os.path.basename(a))
        except Exception:
            pass
        finally:
            shutil.rmtree(work, ignore_errors=True)
    work = tempfile.mkdtemp(prefix="spud-chirp-")
    try:
        req = urllib.request.Request("https://codeload.github.com/kk7ds/chirp/tar.gz/refs/heads/master",
                                     headers={"User-Agent": "SPUD"})
        f = os.path.join(work, "chirp.tgz")
        with urllib.request.urlopen(req, timeout=60) as r, open(f, "wb") as o: shutil.copyfileobj(r, o)
        with tarfile.open(f) as t:
            ms = [m for m in t.getmembers() if "/chirp/" in m.name and ".." not in m.name]
            try: t.extractall(work, members=ms, filter="data")
            except TypeError: t.extractall(work, members=ms)          # older Python: no filter option
        hits = sorted(glob.glob(os.path.join(work, "*", "chirp", "directory.py")), key=len)
        if hits: return _place(os.path.dirname(hits[0]), "github:kk7ds/chirp")
    except Exception:
        pass
    finally:
        shutil.rmtree(work, ignore_errors=True)
    return False


def ensure_serial():
    """pyserial talks to the cable. Usually the Radio kit installs it (python3-serial); if not, take the copy inside
    the CHIRP AppImage. Failing that, a stand-in lets CHIRP load, so radios can be listed and channels added;
    only reading and writing a radio need the real thing (that step says so)."""
    try:
        import serial  # noqa
        return True
    except ImportError:
        pass
    import shutil, subprocess, tempfile, types
    for a in sorted(glob.glob(os.path.expanduser("~/spud-debs/radio/chirp/*.AppImage")) +
                    glob.glob("/home/*/spud-debs/radio/chirp/*.AppImage"), key=lambda f: -os.path.getmtime(f)):
        work = tempfile.mkdtemp(prefix="spud-serial-")
        try:
            os.chmod(a, os.stat(a).st_mode | 0o111)
            subprocess.run([a, "--appimage-extract", "*/serial/*"], cwd=work, capture_output=True, timeout=600)
            hits = sorted(glob.glob(os.path.join(work, "squashfs-root", "**", "serial", "__init__.py"), recursive=True), key=len)
            if not hits:                                  # older AppImage tools ignore the pattern: take it all
                subprocess.run([a, "--appimage-extract"], cwd=work, capture_output=True, timeout=600)
                hits = sorted(glob.glob(os.path.join(work, "squashfs-root", "**", "serial", "__init__.py"), recursive=True), key=len)
            if hits:
                os.makedirs(LIB, exist_ok=True)
                shutil.rmtree(os.path.join(LIB, "serial"), ignore_errors=True)
                shutil.copytree(os.path.dirname(hits[0]), os.path.join(LIB, "serial"))
                if LIB not in sys.path: sys.path.insert(0, LIB)
                import serial  # noqa
                return True
        except Exception:
            pass
        finally:
            shutil.rmtree(work, ignore_errors=True)
    class _NoCable(Exception): pass
    def _missing(*a, **k):
        raise _NoCable("pyserial (the part that talks to the cable) isn't on this laptop: sudo apt install python3-serial")
    stub = types.ModuleType("serial")
    stub.SPUD_STANDIN = True
    stub.SerialException = stub.SerialTimeoutException = _NoCable
    stub.Serial = stub.serial_for_url = _missing
    stub.__getattr__ = lambda name: _missing if name[:1].isupper() or name.startswith("serial") else 0
    tools = types.ModuleType("serial.tools"); lp = types.ModuleType("serial.tools.list_ports")
    lp.comports = lambda *a, **k: []
    tools.list_ports = lp; stub.tools = tools
    sys.modules.update({"serial": stub, "serial.tools": tools, "serial.tools.list_ports": lp})
    return False

def load():
    import logging
    logging.disable(logging.WARNING)                      # CHIRP is chatty; SPUD shows its own messages
    import builtins
    if not hasattr(builtins, "_"): builtins._ = lambda s: s    # CHIRP's desktop app sets up translations; plain English here
    ensure_serial()
    try:
        from chirp import directory, chirp_common
    except ImportError as e:
        got = build_lib()                                 # first time: take it out of the CHIRP app already here
        if got: sys.path.insert(0, LIB)
        try:
            from chirp import directory, chirp_common
        except ImportError:
            out({"error": f"CHIRP's library isn't on this SPUD ({e}). Run Get more > Radio kit: CHIRP and more."}, 2)
    directory.import_drivers()
    return directory, chirp_common


def mem_json(m):
    return {"n": m.number, "name": (m.name or "").strip(), "freq": f"{m.freq / 1e6:.5f}".rstrip("0").rstrip("."),
            "duplex": m.duplex, "offset": f"{m.offset / 1e6:.4f}".rstrip("0").rstrip(".") if m.offset else "",
            "tone": m.tmode, "rtone": m.rtone, "ctone": m.ctone, "mode": m.mode,
            "power": str(m.power) if getattr(m, "power", None) else ""}


def channels(radio):
    lo, hi = radio.get_features().memory_bounds
    got = []
    for n in range(lo, hi + 1):
        try: m = radio.get_memory(n)
        except Exception: continue
        if not m.empty: got.append(mem_json(m))
    return {"model": f"{radio.VENDOR} {radio.MODEL}", "first": lo, "last": hi, "channels": got}


CABLE = None


def open_port(rclass, port):
    if port.startswith("usbfd:"):          # a cable on an Android SPUD, handed over by termux-usb
        here = os.path.dirname(os.path.abspath(__file__))
        import importlib.util
        spec = importlib.util.spec_from_file_location("spud_usbserial", os.path.join(here, "spud-usbserial.py"))
        us = importlib.util.module_from_spec(spec); spec.loader.exec_module(us)
        global CABLE
        try: CABLE = us.UsbSerial(int(port[6:]), baudrate=getattr(rclass, "BAUD_RATE", 9600), timeout=0.5, write_timeout=2)
        except us.USBError as e: out({"error": f"The cable: {e}"}, 2)
        return CABLE
    import serial
    if getattr(serial, "SPUD_STANDIN", False):
        out({"error": "This laptop is missing pyserial, the part that talks to the cable. On the SPUD laptop, with internet "
                      "once: sudo apt install python3-serial  (or Get more > Radio kit: CHIRP and more, which installs it)."}, 2)
    s = serial.Serial(port=port, baudrate=getattr(rclass, "BAUD_RATE", 9600), timeout=0.5, write_timeout=2)
    if not hasattr(s, "log"): s.log = lambda message: None    # CHIRP's own wrapper has log(); some drivers call it
    return s


def main(a):
    if not a: out({"error": "what to do?"}, 1)
    cmd = a[0]
    if cmd == "ports":
        import shutil, subprocess
        if os.path.isdir("/data/data/com.termux") and shutil.which("termux-usb"):
            try: out({"ports": ["usb:" + d for d in json.loads(subprocess.run(["termux-usb", "-l"], capture_output=True, text=True, timeout=10).stdout or "[]")]})
            except Exception: out({"ports": []})
        out({"ports": sorted(glob.glob("/dev/ttyUSB*") + glob.glob("/dev/ttyACM*"))})
    directory, chirp_common = load()
    if cmd == "radios":
        rs = [{"id": k, "name": f"{c.VENDOR} {c.MODEL}" + (f" {c.VARIANT}" if getattr(c, "VARIANT", "") else "")}
              for k, c in directory.DRV_TO_RADIO.items() if issubclass(c, chirp_common.CloneModeRadio)]
        out({"radios": sorted(rs, key=lambda r: r["name"].lower())})
    if cmd == "download":
        rid, port, dest = a[1:4]
        rclass = directory.get_radio(rid)
        radio = rclass(open_port(rclass, port))
        radio.sync_in()
        radio.save_mmap(dest)
        out(dict(channels(directory.get_radio_by_image(dest)), saved=dest))
    if cmd == "channels":
        out(channels(directory.get_radio_by_image(a[1])))
    if cmd == "export":                          # spud-chirp.py export IMG OUT.csv  (the radio's channels as a list, in order)
        from chirp import import_logic
        from chirp.drivers import generic_csv
        radio = directory.get_radio_by_image(a[1])
        dst = generic_csv.CSVRadio(None)
        lo, hi = radio.get_features().memory_bounds
        dlo = dst.get_features().memory_bounds[0]; n = 0
        for i in range(lo, hi + 1):
            try: m = radio.get_memory(i)
            except Exception: continue
            if m.empty: continue
            try:
                dst.set_memory(import_logic.import_mem(dst, radio.get_features(), m, overrides={"number": dlo + n})); n += 1
            except Exception: pass
        dst.save(a[2])
        out({"exported": n, "saved": a[2]})
    if cmd == "replace":                         # spud-chirp.py replace IMG CSV OUT.img  (empty the radio, then the list in order)
        from chirp import import_logic
        from chirp.drivers import generic_csv
        img, csvf, dest = a[1:4]
        radio = directory.get_radio_by_image(img)
        src = generic_csv.CSVRadio(csvf)
        lo, hi = radio.get_features().memory_bounds
        for i in range(lo, hi + 1):
            try: radio.erase_memory(i)
            except Exception: pass
        slot = lo; done, skipped = [], []
        slo, shi = src.get_features().memory_bounds
        for n in range(slo, shi + 1):
            try: m = src.get_memory(n)
            except Exception: continue
            if m.empty: continue
            if slot > hi: skipped.append({"name": m.name, "why": "the radio is full"}); continue
            try:
                new = import_logic.import_mem(radio, src.get_features(), m, overrides={"number": slot})
                radio.set_memory(new)
                done.append({"slot": slot, "name": (new.name or "").strip(), "freq": mem_json(new)["freq"]}); slot += 1
            except Exception as e:
                skipped.append({"name": m.name, "freq": f"{m.freq / 1e6:.4f}", "why": str(e) or type(e).__name__})
        radio.save_mmap(dest)
        out({"added": done, "skipped": skipped, "replaced": True, "saved": dest})
    if cmd == "remove":                          # spud-chirp.py remove IMG OUT.img 5,12,60  (empties those channels)
        img, dest, nums = a[1], a[2], [int(x) for x in a[3].split(",") if x.strip().lstrip("-").isdigit()]
        radio = directory.get_radio_by_image(img)
        gone = []
        for n in nums:
            try: radio.erase_memory(n); gone.append(n)
            except Exception: pass
        radio.save_mmap(dest)
        out(dict(channels(directory.get_radio_by_image(dest)), removed=gone, saved=dest))
    if cmd == "import":
        from chirp import import_logic
        from chirp.drivers import generic_csv
        img, csvf, dest = a[1:4]
        radio = directory.get_radio_by_image(img)
        src = generic_csv.CSVRadio(csvf)
        lo, hi = radio.get_features().memory_bounds
        slot = max(lo, int(a[4])) if len(a) > 4 else lo
        slo, shi = src.get_features().memory_bounds
        done, skipped = [], []
        def same(m):                                   # one channel, whatever it's called: frequency, offset, tones
            tm = m.tmode or ""
            return (m.freq, m.duplex or "", m.offset if m.duplex else 0, tm,
                    m.rtone if tm in ("Tone", "TSQL") else 0, m.ctone if tm == "TSQL" else 0,
                    m.dtcs if tm == "DTCS" else 0)
        have = {}                                       # channels already on the radio (or added just now): not twice
        for n in range(lo, hi + 1):
            try: e = radio.get_memory(n)
            except Exception: continue
            if not e.empty: have.setdefault(same(e), (e.name or "").strip() or f"channel {n}")
        for n in range(slo, shi + 1):
            try: m = src.get_memory(n)
            except Exception: continue
            if m.empty: continue
            if same(m) in have:
                skipped.append({"name": m.name, "freq": f"{m.freq / 1e6:.4f}",
                                "why": f"same channel as {have[same(m)]}, already on the radio"}); continue
            while slot <= hi and not radio.get_memory(slot).empty: slot += 1       # empty slots only: never overwrite
            if slot > hi:
                skipped.append({"name": m.name, "why": "no empty channels left on the radio"}); continue
            try:
                new = import_logic.import_mem(radio, src.get_features(), m, overrides={"number": slot})
                radio.set_memory(new)
                done.append({"slot": slot, "name": (new.name or "").strip(), "freq": mem_json(new)["freq"]})
                have.setdefault(same(m), (new.name or "").strip() or f"channel {slot}")
                slot += 1
            except Exception as e:                  # out of the radio's range, a tone it can't do...
                skipped.append({"name": m.name, "freq": f"{m.freq / 1e6:.4f}", "why": str(e) or type(e).__name__})
        radio.save_mmap(dest)
        out({"added": done, "skipped": skipped, "saved": dest})
    if cmd == "upload":
        img, port = a[1:3]
        radio = directory.get_radio_by_image(img)
        rclass = radio.__class__
        live = rclass(open_port(rclass, port))
        live.load_mmap(img)
        live.sync_out()
        out({"ok": True})
    out({"error": f"unknown command {cmd}"}, 1)


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except SystemExit:
        raise
    except Exception as e:
        msg = f"{type(e).__name__}: {e}"
        if CABLE is not None and "esponse" in msg:     # say which side went quiet
            if CABLE.sent and not CABLE.got:
                msg += (f" (The tablet sent the radio {CABLE.sent} bytes and got nothing back: the cable is working, "
                        "the radio isn't hearing it. Push the plug in hard until it clicks, radio ON, try again.)")
            elif CABLE.got and CABLE.heard and all(b in CABLE.said for b in CABLE.heard):
                msg += (f" (sent {CABLE.sent} bytes, got back [{CABLE.heard.hex(' ')}], which are the tablet's own bytes: an echo. "
                        "The radio isn't hearing the cable. Almost always the plug isn't all the way in: push it in hard, "
                        "the case can block it, until it clicks, then try again.)")
            elif CABLE.got:
                msg += (f" (sent {CABLE.sent} bytes, got {CABLE.got} back [{CABLE.heard.hex(' ')}]: the radio answered but the reply "
                        "was off. Wait 5 seconds and try again. If it keeps happening: radio off and on, check the radio model)")
        out({"error": msg}, 1)
