#!/usr/bin/env python3
"""Tune this potato: finds the fastest AI settings for whatever computer SPUD is plugged into.

  python3 spud-tune.py              tune this machine (Ctrl+C any time keeps the best so far)
  python3 spud-tune.py --look       only show what it found, change nothing
  python3 spud-tune.py --show       show the saved settings for this machine
  python3 spud-tune.py --forget     forget this machine's settings
  python3 spud-tune.py --model F    tune one particular model file
  python3 spud-tune.py --engine F   use one particular llama-server
  python3 spud-tune.py --minutes N  stop starting new tests after N minutes (default 15)

It measures real speed with SPUD's own AI engine. Nothing is sent anywhere, no password is
needed, and SPUD works the same as before if this is never run.

spud.py can use the result with:  tuned(model_path, server_path) -> list of extra arguments, or None
"""
import argparse, glob, hashlib, json, os, platform, re, signal, socket, subprocess, sys, tempfile, time
import urllib.request

HOME = os.path.expanduser("~")
SAVE = os.environ.get("SPUD_TUNE_FILE", os.path.join(HOME, ".spud", "tune.json"))
CTX = 8192            # the context SPUD gives the AI, unless it's all on a big graphics card or a small machine
GOOD_ENOUGH = 5.0     # words come out slower than this (tokens/s) -> also try a smaller model
BETTER = 1.05         # a new setting must win by 5%, or it's just noise
G = 1024 ** 3

# The same engines SPUD itself looks for (spud.py: VULKAN_SERVER, SERVER_CANDIDATES), so a result is one SPUD can use.
ENGINES = [os.path.join(HOME, p) for p in (
    "llama-vulkan/llama-server",
    ".unsloth/llama.cpp/build/bin/llama-server",
    ".unsloth/llama.cpp/llama-server",
    "llama.cpp/build/bin/llama-server")]
_sys = __import__("shutil").which("llama-server")
if _sys and _sys not in ENGINES: ENGINES.append(_sys)


# ---------- what is this computer? ----------

def read(path, default=""):
    try:
        with open(path) as f: return f.read().strip()
    except OSError: return default


def cpu_info():
    """(name, real cores, threads)"""
    txt = read("/proc/cpuinfo")
    m = re.search(r"^model name\s*:\s*(.+)$", txt, re.M)
    name = m.group(1).strip() if m else platform.machine()
    try: usable = os.sched_getaffinity(0)
    except AttributeError: usable = set(range(os.cpu_count() or 1))
    cores = set()
    for c in usable:
        t = f"/sys/devices/system/cpu/cpu{c}/topology/"
        cores.add((read(t + "physical_package_id", "0"), read(t + "core_id", str(c))))
    return name, max(1, len(cores)), max(1, len(usable))


def small_machine():
    """Under about 6 GB: SPUD gives the AI a smaller working memory there (spud.py low_memory), so test it the same way."""
    try:
        with open(os.path.join(HOME, ".spud", "config.json")) as f:
            if json.load(f).get("ai_small"): return True
    except (OSError, ValueError): pass
    return mem_info()[0] < 6 * G


def spud_ctx(whole_on_card, dev):
    """The context SPUD starts the AI with for this placement (spud.py AI.start), so the tuned settings fit for real."""
    if whole_on_card and dev and not dev["builtin"]:
        total = dev["total"]
        return 16384 if total >= 20 * G else 12288 if total >= 12 * G else 8192
    return 3072 if small_machine() else CTX


def vision_file(model):
    """The vision add-on (mmproj...gguf) SPUD loads with this model (same rule as spud.py), or None. It takes
    memory, so the tuner tests with it loaded: a setting that fits without it might not fit with it."""
    d = os.path.dirname(model)
    cands = list(dict.fromkeys(sorted(glob.glob(os.path.join(d, "mmproj*.gguf")) + glob.glob(os.path.join(d, "*mmproj*.gguf")))))
    if not cands: return None
    home_models = os.path.realpath(os.path.join(HOME, "models"))
    if os.path.realpath(d) != home_models and len(cands) == 1: return cands[0]
    first = [w for w in re.split(r"[-_.]", os.path.basename(model).lower()) if w and w not in ("huihui",)][:1]
    hit = [c for c in cands if first and first[0] in re.split(r"[-_.]", os.path.basename(c).lower())]
    return hit[0] if hit else (cands[0] if os.path.realpath(d) != home_models else None)


def mem_info():
    """(total, available) in bytes"""
    txt = read("/proc/meminfo")
    def v(k):
        m = re.search(rf"^{k}:\s+(\d+)", txt, re.M)
        return int(m.group(1)) * 1024 if m else 0
    return v("MemTotal"), v("MemAvailable") or v("MemFree")


def on_battery():
    plugged = [read(p) for p in glob.glob("/sys/class/power_supply/*/online")]
    status = [read(p) for p in glob.glob("/sys/class/power_supply/BAT*/status")]
    return "Discharging" in status and "1" not in plugged


def engine_env(server):
    env = dict(os.environ)
    old = env.get("LD_LIBRARY_PATH")
    env["LD_LIBRARY_PATH"] = os.path.dirname(server) + (":" + old if old else "")
    return env


def ask_engine(server, *args):
    try:
        r = subprocess.run([server, *args], capture_output=True, text=True, errors="replace",
                           timeout=60, env=engine_env(server))
        return r.stdout + "\n" + r.stderr, r.returncode
    except (OSError, subprocess.TimeoutExpired) as e:
        return str(e), 1


def parse_devices(text):
    """Lines like:  Vulkan0: NVIDIA GeForce RTX 5080 Laptop GPU (16303 MiB, 14788 MiB free)"""
    out = []
    for m in re.finditer(r"^\s*([A-Za-z]+\d+):\s+(.+?)\s+\((\d+) MiB,\s*(\d+) MiB free\)", text, re.M):
        dev, name, total, free = m.group(1), m.group(2), int(m.group(3)), int(m.group(4))
        if re.search(r"llvmpipe|lavapipe|swiftshader|softpipe", name, re.I): continue   # pretend graphics
        if dev.upper().startswith(("CPU", "BLAS", "RPC")): continue
        out.append({"id": dev, "name": name, "total": total * 1024 ** 2, "free": free * 1024 ** 2,
                    "builtin": builtin_gpu(name)})
    return out


def builtin_gpu(name):
    """Graphics built into the processor: borrows ordinary RAM, usually slow."""
    n = name.lower()
    if re.search(r"nvidia|geforce|quadro|tesla|\brtx\b|\bgtx\b", n): return False
    if "intel" in n: return not re.search(r"\barc\b.*\b[ab]\d{2,3}m?\b", n)
    if re.search(r"radeon\s+(rx|pro|r[579]\s+[mf]?\d|hd)", n): return False
    if re.search(r"radeon\s+(vega\s+\d+\s+)?(graphics|\d{3}m)\b|\bapu\b|vega \d+ (graphics|mobile)", n): return True
    return bool(re.search(r"mali|adreno|raphael|renoir|cezanne|phoenix|rembrandt|picasso|raven|lucienne|"
                          r"barcelo|hawk|strix|stoney|carrizo|kaveri", n))


def machine_id(devs=()):
    """Same computer -> same name. Uses the model and parts, not serial numbers."""
    name, cores, threads = cpu_info()
    ram = round(mem_info()[0] / G)
    maker = read("/sys/class/dmi/id/sys_vendor") + " " + read("/sys/class/dmi/id/product_name")
    return hashlib.sha256(f"{maker}|{name}|{cores}|{threads}|{ram}".encode()).hexdigest()[:12]


# ---------- which model? ----------

def parts_of(path):
    m = re.match(r"(.*)-00001-of-(\d{5})\.gguf$", path)
    if not m: return [path]
    return [f"{m.group(1)}-{i:05d}-of-{m.group(2)}.gguf" for i in range(1, int(m.group(2)) + 1)]


def model_size(path):
    try: return sum(os.path.getsize(p) for p in parts_of(path))
    except OSError: return 0            # a piece is missing


def is_moe(path):
    """Mixture-of-experts models (like 35B-A3B) say so near the start of the file."""
    try:
        with open(path, "rb") as f: return b".expert_count" in f.read(1024 ** 2)
    except OSError: return False


def find_models(folder):
    out = []
    for root, dirs, files in os.walk(folder, followlinks=True):
        if root[len(folder):].count(os.sep) >= 3: dirs[:] = []
        for f in files:
            if not f.endswith(".gguf"): continue
            if re.search(r"-(?!00001)\d{5}-of-\d{5}\.gguf$", f): continue
            if re.search(r"mmproj|draft|dflash|embed|rerank|imatrix", f, re.I): continue
            p = os.path.join(root, f)
            if model_size(p) >= 100 * 1024 ** 2: out.append(p)
    return sorted(out, key=model_size, reverse=True)


def room(devs):
    """Bytes a model may take, leaving some for everything else."""
    total, free = mem_info()
    avail = max(0, free - int((1.5 if total > 6 * G else 0.4) * G))   # a 4 GB phone can't spare 1.5 GB of headroom
    vram = sum(max(0, d["free"] - G) for d in devs if not d["builtin"])
    return avail + vram


def fits(path, devs):
    return 0 < model_size(path) * 1.1 <= room(devs)


# ---------- measuring ----------

class Failed(Exception): pass


WORDS = ("river camp water boil filter stove battery radio signal north trail shelter tarp rope knot fire "
         "bandage clean pressure wound cold snow layer dry wool boots map compass ridge valley creek "
         "engine fuel spare tire chain light morning night wind storm wait listen call help").split()


def prompt_text(n_words, nonce):
    out, x = [f"Note {nonce}."], 7 + nonce * 31
    for i in range(n_words):
        x = (x * 1103515245 + 12345) & 0x7fffffff
        out.append(WORDS[(x >> 8) % len(WORDS)] + ("." if i % 11 == 10 else ""))
    return " ".join(out)


class Bench:
    def __init__(self, server, model, log):
        self.server, self.model, self.log = server, model, log
        self.words, self.nonce, self.proc = 250, 0, None
        self.moe = is_moe(model)
        self.ctx = CTX
        self.vision = None if small_machine() else vision_file(model)

    def stop(self):
        p, self.proc = self.proc, None
        if not p or p.poll() is not None: return
        p.terminate()
        try: p.wait(15)
        except subprocess.TimeoutExpired: p.kill(); p.wait()

    def http(self, path, body=None, timeout=5):
        req = urllib.request.Request(f"http://127.0.0.1:{self.port}{path}",
                                     json.dumps(body).encode() if body is not None else None,
                                     {"Content-Type": "application/json"})
        opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
        with opener.open(req, timeout=timeout) as r: return json.load(r)

    def start(self, args):
        with socket.socket() as s:
            s.bind(("127.0.0.1", 0)); self.port = s.getsockname()[1]
        cmd = [self.server, "-m", self.model, "-c", str(self.ctx), "--host", "127.0.0.1", "--port", str(self.port), "--jinja"]
        if self.vision: cmd += ["--mmproj", self.vision]
        if small_machine() and "-ub" not in args: cmd += ["-b", "256", "-ub", "256"]
        cmd += list(args)
        self.log.write("\n=== " + " ".join(cmd) + "\n"); self.log.flush()
        try:
            self.proc = subprocess.Popen(cmd, stdout=self.log, stderr=self.log, stdin=subprocess.DEVNULL,
                                         env=engine_env(self.server), start_new_session=True)
        except OSError as e: raise Failed(f"engine won't run ({e})")
        limit = min(900, 90 + model_size(self.model) / (25 * 1024 ** 2))     # slow USB sticks are normal
        t0 = time.time()
        while time.time() - t0 < limit:
            if self.proc.poll() is not None: raise Failed("engine stopped while loading")
            try:
                if self.http("/health").get("status") == "ok": return
            except (OSError, ValueError): pass
            time.sleep(0.3)
        raise Failed("took too long to load")

    def ask(self, words, n):
        self.nonce += 1
        try:
            t = self.http("/completion", {"prompt": prompt_text(words, self.nonce), "n_predict": n,
                                          "ignore_eos": True, "cache_prompt": False, "temperature": 0}, 300)["timings"]
            read_s, write_s = float(t["prompt_per_second"]), float(t["predicted_per_second"])
        except (OSError, ValueError, KeyError, TypeError) as e:
            dead = self.proc is None or self.proc.poll() is not None
            raise Failed("engine crashed while answering" if dead else f"no answer ({type(e).__name__})")
        if read_s <= 0 or write_s <= 0: raise Failed("engine gave no timing")
        return read_s, write_s

    def measure(self, args, first=False):
        """-> (reading speed, writing speed) in tokens/s"""
        try:
            self.start(args)
            r, _ = self.ask(60, 8)                         # warm up
            if first and r > 150: self.words = 1000        # quick machine: a longer text shows more
            n = 24 if r < 60 else 200 if self.moe else 48  # an expert cache needs a while to fill
            runs = [self.ask(self.words, n) for _ in range(2)]
            return max(a for a, _ in runs), max(b for _, b in runs)
        finally:
            self.stop()


def answer_time(speed):
    """Seconds for a typical SPUD question: read 1500 tokens of library text, write 300."""
    return 1500 / speed[0] + 300 / speed[1]


# ---------- the tuning itself ----------

def pick_device(devs):
    real = [d for d in devs if not d["builtin"]]
    pool = real or devs
    return max(pool, key=lambda d: d["free"]) if pool else None


def tune_model(server, model, devs, helptext, deadline, log, say):
    """Returns the best result found, or None. Ctrl+C keeps the best so far (stopped=True)."""
    bench = Bench(server, model, log)
    _, cores, threads = cpu_info()
    has_fit = "--fit" in helptext
    dev = pick_device(devs)
    best, tests, stopped = None, [], False

    def attempt(label, args, first=False):
        nonlocal best
        if best and time.time() > deadline: return None
        say(f"  {label:<34}", end="")
        on_card = dev is not None and "--device" in args and args[args.index("--device") + 1] == dev["id"] and \
            ("-ngl" in args and args[args.index("-ngl") + 1] == "99")
        bench.ctx = spud_ctx(on_card, dev)
        try: sp = bench.measure(args, first)
        except Failed as e:
            say(f"no good: {e}"); tests.append({"label": label, "args": args, "failed": str(e)}); return None
        secs = answer_time(sp)
        win = best is None or best["seconds"] / secs >= BETTER
        say(f"reads {sp[0]:7.1f}  writes {sp[1]:6.1f} tok/s   answer ~{secs:.0f}s{'  <- best' if win else ''}")
        res = {"label": label, "args": args, "read": round(sp[0], 1), "write": round(sp[1], 1),
               "seconds": round(secs, 2), "ctx": bench.ctx, "vision": bool(bench.vision)}
        tests.append(res)
        if win: best = res
        return res

    cpu = ["-ngl", "0", "--device", "none"]
    try:
        # 1. Where should the model live?
        if dev:
            whole = model_size(model) * 1.1 + G < dev["free"]
            if has_fit:
                attempt(f"{'graphics' if whole else 'graphics + processor'} (auto fit)",
                        ["--device", dev["id"], "--fit", "on"], True)
            if whole or not has_fit:
                attempt("graphics (everything on it)", ["--device", dev["id"], "-ngl", "99"], best is None)
            if bench.moe and not whole and not dev["builtin"] and "--moe-cache-fit" in helptext:
                # Newest engines: keep the busiest experts on the card, the rest in ordinary memory.
                c = attempt("expert cache on the card", ["--device", dev["id"], "--moe-cache-fit"], best is None)
                if c and best is c:
                    attempt("expert cache + processor help", c["args"] + ["--moe-cache-cpu-share", "0.5"])
            # A strong card holding the whole model always beats the processor: don't waste time on it.
            if not (whole and best and not dev["builtin"]): attempt("processor only", cpu, best is None)
        else: attempt("processor only", cpu, True)

        # 2. How many processor threads? Pointless when the graphics card does everything.
        if best and not (dev and whole and best["args"][:2] != cpu[:2]) and "--moe-cache-fit" not in best["args"]:
            base = best["args"]
            for n in sorted({max(1, cores // 2), max(1, cores - 1), cores, min(threads, 32)} - {0}):
                attempt(f"{n} thread{'s' if n > 1 else ''}", base + ["-t", str(n), "-tb", str(n)])

        # 3. Bigger bites of text. Only shows on machines quick enough for the long test.
        if best and bench.words >= 1000 and "--moe-cache-fit" not in best["args"]:
            for ub in (1024, 2048): attempt(f"bites of {ub}", strip(best["args"], "-ub") + ["-ub", str(ub)])
    except KeyboardInterrupt:
        stopped = True; say("\n  Stopped. Keeping the best so far.")
    finally:
        bench.stop()
    if best:
        usual = next((t for t in tests if "failed" not in t and
                      t["label"] in ("graphics (everything on it)", "processor only")), None)
        best = dict(best, model=os.path.basename(model), tests=tests,
                    gain=round(usual["seconds"] / best["seconds"], 2) if usual else None)
    return best, stopped


def strip(args, flag):
    if flag not in args: return list(args)
    i = args.index(flag); return args[:i] + args[i + 2:]


# ---------- saving ----------

def load():
    try:
        with open(SAVE) as f: d = json.load(f)
        return d if isinstance(d, dict) else {}
    except (OSError, ValueError): return {}


def save(data):
    os.makedirs(os.path.dirname(SAVE) or ".", exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(SAVE) or ".", prefix=".tune-")
    with os.fdopen(fd, "w") as f:
        json.dump(data, f, indent=1); f.flush(); os.fsync(f.fileno())
    os.replace(tmp, SAVE)               # pulling the stick mid-save can't leave half a file


def engine_mark(server):
    try: s = os.stat(server); return f"{os.path.basename(os.path.dirname(server))}:{s.st_size}"
    except OSError: return ""


def tuned(model, server):
    """For spud.py: this machine's tested settings for this model and engine, or None:
    {"args": [...], "ctx": 8192, "vision": True, "label": "...", "gain": 1.6}"""
    try:
        r = load()[machine_id()]["models"][os.path.basename(model)]
        if r["engine"] == engine_mark(server) and r["size"] == model_size(model):
            return {"args": list(r["args"]), "ctx": int(r.get("ctx") or CTX), "vision": bool(r.get("vision")),
                    "label": r.get("label", ""), "gain": r.get("gain")}
    except (KeyError, TypeError, OSError, ValueError): pass
    return None


# ---------- main ----------

def pick_engines(wanted):
    """Every engine that actually runs here, best first: NVIDIA's own (CUDA), then Vulkan, then the rest.
    One built for another processor may crash: it gets skipped."""
    out = []
    for s in ([os.path.abspath(os.path.expanduser(wanted))] if wanted else ENGINES):
        if not os.path.exists(s): continue
        helptext, code = ask_engine(s, "--help")
        if code == 0 and "--port" in helptext:
            devs = parse_devices(ask_engine(s, "--list-devices")[0])
            if any(d["id"].startswith("CUDA") for d in devs):
                devs = [d for d in devs if d["id"].startswith("CUDA")]; rank = 0
            else: rank = 1 if devs else 2
            out.append((rank, len(out), s, helptext, devs))
        else: print(f"Skipping {s}: it doesn't run on this computer.")
    return [e[2:] for e in sorted(out, key=lambda e: e[:2])]


def main():
    ap = argparse.ArgumentParser(description="Tune this potato")
    ap.add_argument("--look", action="store_true"); ap.add_argument("--show", action="store_true")
    ap.add_argument("--forget", action="store_true"); ap.add_argument("--model"); ap.add_argument("--engine")
    ap.add_argument("--models-folder", default=os.path.join(HOME, "models"))
    ap.add_argument("--minutes", type=float, default=15)
    a = ap.parse_args()
    def say(*x, end="\n"): print(*x, end=end, flush=True)

    mid = machine_id()
    if a.forget:
        d = load()
        if d.pop(mid, None): save(d); say("Forgotten. SPUD goes back to its normal settings here.")
        else: say("Nothing was saved for this machine.")
        return 0
    if a.show:
        m = load().get(mid)
        if not m: say("Nothing saved for this machine yet."); return 0
        say(f"{m['name']}  (tuned {m['when']})")
        for name, r in m["models"].items():
            say(f"  {name}\n    {r['label']}: reads {r['read']}, writes {r['write']} tok/s\n    {' '.join(r['args'])}")
        return 0

    say("\n  TUNE THIS POTATO\n")
    name, cores, threads = cpu_info(); total, avail = mem_info()
    say(f"Processor: {name} ({cores} cores, {threads} threads)")
    say(f"Memory:    {total / G:.0f} GB, {avail / G:.1f} GB free")
    engines = pick_engines(a.engine)
    if not engines:
        say("No working AI engine (llama-server) found. SPUD's search still works without one."); return 1
    server, helptext, devs = engines[0]
    for d in devs:
        say(f"Graphics:  {d['name']} ({d['free'] / G:.1f} GB free{', built into the processor' if d['builtin'] else ''})")
    if not devs: say("Graphics:  none the AI can use")
    say(f"Engine:    {server}{'' if '--fit' in helptext else '  (older one, no auto fit)'}")

    if a.model:
        models = [os.path.abspath(os.path.expanduser(a.model))]
        if not model_size(models[0]): say(f"Can't find {a.model} (or part of it is missing)."); return 1
        if not fits(models[0], devs): say("Heads up: that model is bigger than the free memory. Trying anyway.")
    else:
        every = find_models(a.models_folder)
        models = [m for m in every if fits(m, devs)]
        for m in every: say(f"Model:     {os.path.basename(m)} ({model_size(m) / G:.1f} GB){'' if m in models else '  too big for this machine right now'}")
        small = min(every, key=model_size) if every else None
        if not models and small and model_size(small) <= total * 0.35:
            # Phones and tablets report little memory free (Android keeps closed apps parked, and lets them go when
            # something needs the room), and the engine reads the model from storage as it goes. Try the smallest.
            models = [small]
            say(f"\nLittle memory free right now, so trying the smallest, {os.path.basename(small)}. "
                "Closing other apps first helps.")
        if not models: say("No model here fits in the free memory. Close some programs and try again."); return 1
    if on_battery(): say("\n!! Running on battery: speeds will be lower. Plug in for a fair test.")
    if subprocess.run(["pgrep", "-x", "llama-server"], capture_output=True).returncode == 0:
        say("\n!! An AI engine is already running and using memory. Close it first for a fair test.")
    if a.look: return 0

    say(f"\nAbout {a.minutes:g} minutes at most, plus the test it's on. Ctrl+C stops and keeps the best so far.")
    deadline, results = time.time() + a.minutes * 60, []
    log_path = os.path.join(tempfile.gettempdir(), f"spud-tune-{os.getuid()}.log")
    with open(log_path, "w") as log:
        for m in models:
            if results and time.time() > deadline: break
            say(f"\n{os.path.basename(m)}")
            for server, helptext, devs in engines:
                best, stopped = tune_model(server, m, devs, helptext, deadline, log, say)
                if best or stopped: break
                if server != engines[-1][0]: say("  That engine didn't work here. Trying the next one.")
            if best:
                results.append(best)
                d = load()                      # save after every model, in case the stick gets pulled
                me = d.setdefault(mid, {}); me.setdefault("models", {})
                me.update(name=name, when=time.strftime("%Y-%m-%d %H:%M"), battery=on_battery())
                me["models"][best["model"]] = dict(best, engine=engine_mark(server), size=model_size(m))
                try: save(d)
                except OSError as e: say(f"!! Couldn't save ({e}).")
            if stopped or (best and best["write"] >= GOOD_ENOUGH): break
            if best and m != models[-1]: say(f"  Slow for chatting ({best['write']} tok/s). Trying the next model down.")
    if not results:
        say(f"\nNothing worked. SPUD keeps its normal settings. Details: {log_path}"); return 1
    ok = [r for r in results if r["write"] >= GOOD_ENOUGH]
    win = ok[0] if ok else max(results, key=lambda r: r["write"])
    d = load()
    if mid in d:
        d[mid]["pick"] = win["model"]
        try: save(d)
        except OSError: pass
    say(f"\nBest here: {win['model']}\n  {win['label']}: reads {win['read']}, writes {win['write']} tok/s")
    if (win.get("gain") or 0) >= BETTER: say(f"  Answers about {win['gain']:.1f}x as fast as SPUD's normal setup here.")
    say(f"  Settings: {' '.join(win['args'])}\n  Saved in {SAVE}")
    return 0


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: (_ for _ in ()).throw(KeyboardInterrupt()))
    try: sys.exit(main())
    except KeyboardInterrupt: print("\nStopped."); sys.exit(130)
