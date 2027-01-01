#!/usr/bin/env python3
"""spud-mapdata.py - the "Land and access" layers for SPUD's map, for an area you pick.

Everywhere: springs, drinking water, huts and shelters (OpenStreetMap). Outside BC also campsites, hospitals, police,
fire halls, ambulance, pharmacies, airstrips and helipads (OpenStreetMap).
In Canada: cell towers (ISED's licensed cell sites) and terrain contour lines (NRCan's elevation model; needs GDAL).
In BC, from the Province of BC's open data (Open Government Licence - British Columbia):
  shelter and access : recreation sites, forest and resource roads (active only)
  land               : parks and protected areas
  water              : community water-system wells (no private home wells: those are people's property)
  help               : hospitals, emergency rooms, RCMP, fire halls, ambulance stations, pharmacies, airports and heliports
  wildfire           : current fire perimeters (a dated snapshot: stale fast, the map says when it was taken)

Saved as small GeoJSON files in ~/maps/layers, with layers.json listing what's there and when it was fetched.
SpudNet's map shows them as layers you switch on and off, offline.

  python3 spud-mapdata.py                      asks for the area (a place name or lat,lon) and how far around it
  python3 spud-mapdata.py 49.30 -115.11 100    centre and radius in km, no questions
  python3 spud-mapdata.py --again              the same area as last time (refreshes it: fires especially)
"""
import csv, io, json, math, os, re, shutil, subprocess, sys, time, urllib.error, urllib.parse, urllib.request, zipfile

HOME = os.path.expanduser("~")
OUT = os.path.join(HOME, "maps", "layers")
AREA_FILE = os.path.join(HOME, ".spud", "mapdata-area.json")
UA = "SPUD/1.0 (offline survival library; +https://spudsurvival.github.io/spud/)"
WFS = "https://openmaps.gov.bc.ca/geo/pub/wfs"
GEOCODER = "https://geocoder.api.gov.bc.ca/addresses.json"
LICENCE = "Open Government Licence - British Columbia"
LICENCE_URL = "https://www2.gov.bc.ca/gov/content/data/open-data/open-government-licence-bc"
PAGE = 10000                      # the server's most per request
CACHE = os.path.join(HOME, ".spud", "cache")
TOWERS_ZIP = "https://www.ic.gc.ca/engineering/SMS_TAFL_Files/Site_Data_Extract_FX.zip"   # ISED: every licensed cell site
DEM = "/vsicurl/https://canelevation-dem.s3.ca-central-1.amazonaws.com/mrdem-30/mrdem-30-dtm.tif"  # NRCan MRDEM, 30 m
OVERPASS = ["https://overpass-api.de/api/interpreter", "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
            "https://overpass.kumi.systems/api/interpreter", "https://overpass.private.coffee/api/interpreter"]
OGL_CA = "Open Government Licence - Canada"
ODBL = "OpenStreetMap contributors (ODbL)"


def clean(v):
    """Text fit for a popup: no HTML line breaks, no runs of blank lines, trimmed."""
    if v is None: return None
    if isinstance(v, (int, float)): return v
    v = re.sub(r"<br\s*/?>", "\n", str(v), flags=re.I)
    v = re.sub(r"<[^>]+>", "", v).replace("\r", "")
    v = re.sub(r"\n\s*\n+", "\n", v).strip()
    return v or None


def date(v):
    return clean(v)[:10] if clean(v) else None


def simplify(pts, tol):
    """Fewer points along a line or ring, none moved more than tol (degrees): Douglas-Peucker, without recursion."""
    if len(pts) < 3: return pts
    keep = [False] * len(pts); keep[0] = keep[-1] = True
    stack = [(0, len(pts) - 1)]
    while stack:
        a, b = stack.pop()
        ax, ay = pts[a]; bx, by = pts[b]; dx, dy = bx - ax, by - ay; L = dx * dx + dy * dy
        far, fi = -1.0, -1
        for i in range(a + 1, b):
            px, py = pts[i]
            if L == 0: d = (px - ax) ** 2 + (py - ay) ** 2
            else:
                t = max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / L))
                d = (px - ax - t * dx) ** 2 + (py - ay - t * dy) ** 2
            if d > far: far, fi = d, i
        if fi > 0 and far > tol * tol:
            keep[fi] = True; stack += [(a, fi), (fi, b)]
    out = [p for p, k in zip(pts, keep) if k]
    return out if len(out) >= 2 else pts[:1] + pts[-1:]


def rnd(geom, tol=0.0):
    """Coordinates to 5 decimals (about 1 m), and lines thinned to within tol degrees (0.00008 is about 8 m):
    files a fraction of the size, and phones draw them without choking."""
    def pt(c): return [round(c[0], 5), round(c[1], 5)]
    def line(c):
        c = [pt(x) for x in c]
        if tol:
            ring = len(c) > 3 and c[0] == c[-1]
            c = simplify(c, tol)
            if ring and len(c) < 4: return None
        return c
    t = geom.get("type") if geom else None
    g = geom.get("coordinates") if geom else None
    if t == "Point": return {"type": t, "coordinates": pt(g)}
    if t == "MultiPoint": return {"type": t, "coordinates": [pt(x) for x in g]}
    if t == "LineString": return {"type": t, "coordinates": line(g)}
    if t in ("MultiLineString", "Polygon"):
        parts = [p for p in (line(x) for x in g) if p]
        if t == "Polygon" and not parts: return None
        return {"type": t, "coordinates": parts}
    if t == "MultiPolygon":
        polys = [pp for pp in ([p for p in (line(x) for x in poly) if p] for poly in g) if pp]
        return {"type": t, "coordinates": polys} if polys else None
    return geom


# --- what each layer keeps (popups show these, in this order). Never people's names, home phones or home addresses.
def rec_site(p):
    acts = [p.get(f"ACTIVITY_DESC{i}") for i in (1, 2, 3)]
    stuff = [p.get(f"STRUCTURE_DESC{i}") for i in range(1, 11)]
    access = [p.get(f"SUB_ACCESS_DESC{i}") or p.get(f"ACCESS_DESC{i}") for i in (1, 2, 3)]
    return {"name": clean(p.get("PROJECT_NAME")), "area": clean((p.get("SITE_LOCATION") or "").title()),
            "campsites": p.get("NUM_CAMP_SITES"), "access": ", ".join(a for a in access if a) or None,
            "has": ", ".join(s for s in stuff if s) or None, "activities": ", ".join(a for a in acts if a) or None,
            "closed": clean(p.get("CLOSURE_DESCRIPTION")), "directions": clean(p.get("DRIVING_DIRECTIONS")),
            "about": clean(p.get("PROJECT_DESCRIPTION")), "kept up": clean(p.get("MAINTAIN_STD_DESC"))}

def road(p):
    if (p.get("LIFE_CYCLE_STATUS_CODE") or "").upper() == "RETIRED": return None      # deactivated: may be gone
    fsr = "Forest Service Road" in (p.get("FILE_TYPE_DESCRIPTION") or "")
    return {"name": clean(p.get("LOCATION")) or clean(p.get("MAP_LABEL")), "kind": "Forest Service Road" if fsr else
            "Resource road (permit)", "fsr": 1 if fsr else 0, "road id": clean(p.get("MAP_LABEL"))}

def park(p):
    return {"name": clean(p.get("PROTECTED_LANDS_NAME")), "kind": clean((p.get("PROTECTED_LANDS_DESIGNATION") or "").title()),
            "hectares": p.get("OFFICIAL_AREA_HA")}

def well(p):
    if not p.get("WATER_SUPPLY_SYSTEM_NAME"): return None        # private home wells stay out: someone's property
    if (p.get("WELL_STATUS") or "").lower() in ("closure", "abandoned"): return None
    return {"name": clean(p.get("WATER_SUPPLY_SYSTEM_NAME")), "well": clean(p.get("WATER_SUPPLY_SYSTEM_WELL_NAME")),
            "depth (ft)": p.get("FINISHED_WELL_DEPTH"), "water level (ft down)": p.get("STATIC_WATER_LEVEL"),
            "yield (US gal/min)": p.get("YIELD"), "use": clean(p.get("INTENDED_WATER_USE"))}

def hospital(p):
    return {"name": clean(p.get("OCCUPANT_NAME")), "kind": "Hospital", "address": clean(p.get("STREET_ADDRESS")),
            "town": clean(p.get("LOCALITY")), "phone": clean(p.get("CONTACT_PHONE"))}

def er(p):
    return {"name": clean(p.get("ORGANIZATION_NAME") or p.get("SERVICE_NAME")), "kind": "Emergency room",
            "hours": clean(p.get("HOURS_OF_OPERATION")), "address": clean(p.get("STREET_ADDRESS")),
            "town": clean(p.get("LOCALITY")), "phone": clean(p.get("CONTACT_PHONE"))}

def responder(p):
    n = clean(p.get("FACILITY_NAME")) or ""
    kind = ("Police (RCMP)" if re.search(r"rcmp|police|traffic services", n, re.I) else
            "Ambulance station" if re.match(r"stn\s*\d", n, re.I) or "ambulance" in n.lower() else
            "Fire hall" if re.search(r"fire|firehall", n, re.I) else "Emergency services")
    return {"name": n, "kind": kind, "k": {"Police (RCMP)": "police", "Ambulance station": "ambulance",
            "Fire hall": "fire"}.get(kind, "other"), "town": clean(p.get("LOCALITY")), "phone": clean(p.get("CONTACT_PHONE"))}

def pharmacy(p):
    return {"name": clean(p.get("SERVICE_NAME") or p.get("ORGANIZATION_NAME")), "kind": "Pharmacy",
            "address": clean(p.get("STREET_ADDRESS")), "town": clean(p.get("LOCALITY")), "phone": clean(p.get("CONTACT_PHONE"))}

def airport(p):
    return {"name": clean(p.get("AIRPORT_NAME")), "kind": clean((p.get("DESCRIPTION") or "airstrip").capitalize()),
            "heli": 1 if "heli" in (p.get("DESCRIPTION") or "").lower() else 0, "town": clean(p.get("LOCALITY"))}

def fire(p):
    return {"name": "Wildfire " + (clean(p.get("FIRE_NUMBER")) or ""), "status": clean(p.get("FIRE_STATUS")),
            "out": 1 if (p.get("FIRE_STATUS") or "").lower() == "out" else 0, "hectares": p.get("FIRE_SIZE_HECTARES"),
            "mapped": date(p.get("TRACK_DATE"))}


# id, label, group, shape, [(source layer, converter)], what to say about it
LAYERS = [
    ("recsites", "Rec sites (camping)", "Shelter and access", "point",
     [("WHSE_FOREST_TENURE.FTEN_REC_SITE_POINTS_SVW", rec_site)],
     "Recreation Sites and Trails BC campgrounds and day sites. A site can close any time."),
    ("roads", "Forest and resource roads", "Shelter and access", "line",
     [("WHSE_FOREST_TENURE.FTEN_ROAD_SECTION_LINES_SVW", road)],
     "Active forest tenure roads. Thick brown: Forest Service Roads. Thin: permit roads, often gated or rough. "
     "Many are radio-controlled: call your km on the posted channel."),
    ("parks", "Parks and protected areas", "Land", "polygon",
     [("WHSE_TANTALIS.TA_PARK_ECORES_PA_SVW", park)], "Provincial parks, ecological reserves and protected areas."),
    ("water", "Community wells", "Water", "point",
     [("WHSE_WATER_MANAGEMENT.GW_WATER_WELLS_WRBC_SVW", well)],
     "Wells that feed a community or public water system. Private home wells are left out on purpose."),
    ("medical", "Hospitals, ERs, pharmacies", "Help", "point",
     [("WHSE_IMAGERY_AND_BASE_MAPS.GSR_HOSPITALS_SVW", hospital), ("WHSE_IMAGERY_AND_BASE_MAPS.GSR_EMERGENCY_ROOMS_SV", er),
      ("WHSE_IMAGERY_AND_BASE_MAPS.GSR_PHARMACIES_SV", pharmacy)], "Hours and services change: call ahead when you can."),
    ("responders", "RCMP, fire halls, ambulance", "Help", "point",
     [("WHSE_IMAGERY_AND_BASE_MAPS.GSR_FIRST_RESPONDERS_SVW", responder)], "Police detachments, fire halls, ambulance stations."),
    ("air", "Airports and heliports", "Help", "point",
     [("WHSE_IMAGERY_AND_BASE_MAPS.GSR_AIRPORTS_SVW", airport)], "Airports, airstrips, water aerodromes and hospital helipads."),
    ("fires", "Wildfires (snapshot)", "Wildfire", "polygon",
     [("WHSE_LAND_AND_NATURAL_RESOURCE.PROT_CURRENT_FIRE_POLYS_SP", fire)],
     "This season's fire perimeters as of the date shown. Out of date fast: check BC Wildfire when you can."),
]


# ---------------------------------------------------------------- anywhere: OpenStreetMap (water, shelter, help)
OSM_KINDS = [  # tag, value, layer, kind shown, k (colour key)
    ("natural", "spring", "osmwater", "Spring", "spring"), ("amenity", "drinking_water", "osmwater", "Drinking water", "tap"),
    ("amenity", "water_point", "osmwater", "Water point (fill up)", "tap"),
    ("tourism", "wilderness_hut", "osmwater", "Backcountry hut", "hut"), ("tourism", "alpine_hut", "osmwater", "Alpine hut", "hut"),
    ("amenity", "shelter", "osmwater", "Shelter", "shelter"),
    ("tourism", "camp_site", "osmcamp", "Campsite", "camp"),
    ("amenity", "hospital", "osmhelp", "Hospital", "medical"), ("amenity", "clinic", "osmhelp", "Clinic", "medical"),
    ("amenity", "pharmacy", "osmhelp", "Pharmacy", "medical"), ("amenity", "police", "osmhelp", "Police", "police"),
    ("amenity", "fire_station", "osmhelp", "Fire hall", "fire"), ("emergency", "ambulance_station", "osmhelp", "Ambulance station", "ambulance"),
    ("aeroway", "aerodrome", "osmhelp", "Airport or airstrip", "air"), ("aeroway", "helipad", "osmhelp", "Helipad", "air"),
]

def overpass(box, in_bc):
    """Water, shelter and help points from OpenStreetMap for the box. In BC the government's own camps and help
    layers are better, so there only water and shelter come from here."""
    s, w, n, e = box
    want = [k for k in OSM_KINDS if not (in_bc and k[2] != "osmwater")]
    parts = "".join(f'nwr["{t}"="{v}"]({s},{w},{n},{e});' for t, v, *_ in want)
    q = f"[out:json][timeout:180];({parts});out center tags;"
    last = None
    for url in OVERPASS:                          # the main server is busy at times: the mirrors carry the same data
        try:
            req = urllib.request.Request(url, data=urllib.parse.urlencode({"data": q}).encode(), headers={"User-Agent": UA})
            with urllib.request.urlopen(req, timeout=240) as r: d = json.load(r)
            break
        except Exception as ex: last = ex
    else: raise last
    out = {}
    for el in d.get("elements", []):
        t = el.get("tags") or {}
        k = next((k for k in want if t.get(k[0]) == k[1]), None)
        lat, lon = (el.get("lat"), el.get("lon")) if el.get("type") == "node" else \
                   ((el.get("center") or {}).get("lat"), (el.get("center") or {}).get("lon"))
        if not k or lat is None: continue
        props = {"name": t.get("name") or k[3], "kind": k[3], "k": k[4]}
        for src, dst in (("drinking_water", "drinkable"), ("capacity", "capacity"), ("fee", "fee"), ("access", "access"),
                         ("opening_hours", "hours"), ("phone", "phone"), ("description", "about"), ("seasonal", "seasonal"),
                         ("addr:city", "town"), ("ele", "elevation (m)")):
            if t.get(src): props[dst] = t[src]
        if k[4] == "spring" and "drinkable" not in props: props["note"] = "Not tested: filter or boil it"
        out.setdefault(k[2], []).append({"type": "Feature", "geometry": {"type": "Point", "coordinates": [round(lon, 5), round(lat, 5)]},
                                         "properties": props})
    return out


# ---------------------------------------------------------------- Canada: cell sites (ISED spectrum licence site data)
CARRIER = [(r"telus|koodo", "TELUS"), (r"rogers|fido", "Rogers"), (r"bell|virgin", "Bell"), (r"freedom|shaw|vid.otron|videotron", "Freedom/Videotron"),
           (r"sasktel", "SaskTel"), (r"xplore|xplornet", "Xplore"), (r"eastlink", "Eastlink"), (r"ice wireless", "Ice Wireless")]
CELL_TECH = {"LTE", "5GNR", "5GDSS", "HSPA", "GSM", "UMTS", "CDMA", "NR", "WCDMA"}

def towers_zip():
    """The national file (about 75 MB), kept in a cache and only fetched again when ISED publishes a new one."""
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, "Site_Data_Extract_FX.zip")
    req = urllib.request.Request(TOWERS_ZIP, headers={"User-Agent": UA})
    if os.path.exists(path):
        req.add_header("If-Modified-Since", time.strftime("%a, %d %b %Y %H:%M:%S GMT", time.gmtime(os.path.getmtime(path))))
    try:
        with urllib.request.urlopen(req, timeout=300) as r, open(path + ".part", "wb") as fh:
            total = int(r.headers.get("Content-Length") or 0); got = 0
            while True:
                b = r.read(1 << 20)
                if not b: break
                fh.write(b); got += len(b)
                if total: print(f"\r     downloading {got * 100 // total}%", end="", flush=True)
        print()
        os.replace(path + ".part", path)
    except urllib.error.HTTPError as e:
        if e.code != 304: raise                     # 304: the copy we have is still the newest
        print("     (the copy from before is still the newest)")
    return path

def towers(box):
    s, w, n, e = box
    sites = {}
    with zipfile.ZipFile(towers_zip()) as z, z.open(z.namelist()[0]) as fh:
        r = csv.reader(io.TextIOWrapper(fh, encoding="utf-8-sig", errors="replace"))
        ix = {h.strip("*"): i for i, h in enumerate(next(r))}
        LA, LO, LIC, TE, HT, LOC, TX = (ix[k] for k in ("latitude", "longitude", "licensee_name", "technology",
                                                          "structure_height", "location", "tx_frequency"))
        for row in r:
            try: y = float(row[LA]); x = float(row[LO])
            except (ValueError, IndexError): continue
            if not (s <= y <= n and w <= x <= e): continue
            tech = (row[TE] or "").upper()
            if tech not in CELL_TECH: continue          # railway radio, fixed wireless internet and the like: not phones
            lic = row[LIC]
            name = next((c for pat, c in CARRIER if re.search(pat, lic, re.I)), lic.split(" ")[0].title())
            d = sites.setdefault((round(y, 4), round(x, 4)), {"c": set(), "t": set(), "low": False, "h": row[HT], "at": row[LOC]})
            d["c"].add(name); d["t"].add({"5GNR": "5G", "5GDSS": "5G", "NR": "5G", "HSPA": "3G", "UMTS": "3G", "WCDMA": "3G",
                                          "GSM": "2G", "CDMA": "2G"}.get(tech, tech))
            try: d["low"] = d["low"] or float(row[TX]) < 1000       # 600/700/850 MHz: the bands that reach farthest
            except ValueError: pass
    out = []
    for (y, x), d in sites.items():
        props = {"name": " + ".join(sorted(d["c"])), "networks": ", ".join(sorted(d["t"], reverse=True)),
                 "long range": "yes: has a low band (600-850 MHz), reaches farthest" if d["low"] else "no (higher bands: shorter reach)",
                 "low": 1 if d["low"] else 0}
        if d["h"] and d["h"] not in ("0", ""): props["structure (m)"] = d["h"]
        if d["at"] and d["at"].strip(". "): props["place"] = d["at"].strip().title()
        out.append({"type": "Feature", "geometry": {"type": "Point", "coordinates": [x, y]}, "properties": props})
    return out


# ---------------------------------------------------------------- Canada: terrain contours (NRCan elevation model)
def have_tool(name):
    return shutil.which(name) is not None

def get_tools():
    """GDAL makes the contour lines (tippecanoe, if it's there, packs them so phones stay quick). Offer to install."""
    if have_tool("gdalwarp") and have_tool("gdal_contour"): return True
    print("   Terrain needs GDAL (free map tools, about 30 MB).")
    if not sys.stdin.isatty(): print("   Run this pack where you can answer to install it."); return False
    if input("   Install it now? [Y/n]: ").strip().lower() in ("n", "no"): return False
    if os.path.isdir("/data/data/com.termux"): cmd = ["pkg", "install", "-y", "gdal"]
    else: cmd = ["sudo", "apt-get", "install", "-y", "gdal-bin"] + (["tippecanoe"] if not have_tool("tippecanoe") else [])
    subprocess.call(cmd)
    return have_tool("gdalwarp") and have_tool("gdal_contour")

def contours(box, km):
    """Elevation lines for the box: every 100 m (50 m for small areas), each 500 m marked, from Canada's 30 m
    elevation model read straight from the cloud: only the part needed comes down."""
    s, w, n, e = box
    tmp = os.path.join(CACHE, "terrain"); shutil.rmtree(tmp, ignore_errors=True); os.makedirs(tmp)
    step = 50 if km <= 40 else 100
    res = 0.0004 if km <= 40 else 0.0008 if km <= 120 else 0.0012
    dem = os.path.join(tmp, "dem.tif")
    subprocess.run(["gdalwarp", "-q", "-overwrite", "-t_srs", "EPSG:4326", "-te", str(w), str(s), str(e), str(n),
                    "-tr", str(res), str(res), "-r", "bilinear", DEM, dem], check=True, timeout=1800)
    raw = os.path.join(tmp, "c.geojson")
    subprocess.run(["gdal_contour", "-q", "-a", "elev", "-i", str(step), "-f", "GeoJSON", dem, raw], check=True, timeout=1800)
    d = json.load(open(raw))
    out = []
    for f in d["features"]:
        g = rnd(f["geometry"], res * 0.35)
        if not g or not g.get("coordinates") or len(g["coordinates"]) < 2: continue
        m = int(round(f["properties"]["elev"]))
        out.append({"type": "Feature", "geometry": g, "properties": {"m": m, "major": 1 if m % 500 == 0 else 0}})
    shutil.rmtree(tmp, ignore_errors=True)
    return out, step


def get_json(url, tries=4):
    last = None
    for n in range(tries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": UA})
            with urllib.request.urlopen(req, timeout=180) as r: return json.load(r)
        except urllib.error.HTTPError as e:
            if 400 <= e.code < 500: raise              # a wrong question: asking again won't help
            last = e; time.sleep(3 + 4 * n)
        except Exception as e:
            last = e; time.sleep(3 + 4 * n)
    raise last


def fetch(typename, box):
    """Every feature of one source layer inside the box, page by page."""
    s, w, n, e = box
    feats, start, sort = [], 0, True
    while True:
        q = {"service": "WFS", "version": "2.0.0", "request": "GetFeature", "typeName": "pub:" + typename,
             "outputFormat": "application/json", "srsName": "EPSG:4326", "count": PAGE,
             "bbox": f"{s},{w},{n},{e},urn:ogc:def:crs:EPSG:4326"}
        if sort: q.update(sortBy="OBJECTID", startIndex=start)   # pages need a steady order; layers without an
                                                                  # OBJECTID are small: one page, no paging
        try: d = get_json(WFS + "?" + urllib.parse.urlencode(q))
        except urllib.error.HTTPError as err:
            if err.code == 400 and sort and start == 0: sort = False; continue
            raise
        got = d.get("features") or []
        feats += got
        if len(got) < PAGE or not sort: return feats
        start += PAGE
        print(f"     ... {len(feats)} so far", flush=True)


def box_around(lat, lon, km):
    dlat = km / 111.0
    dlon = km / (111.0 * max(0.2, math.cos(math.radians(lat))))
    return (round(lat - dlat, 4), round(lon - dlon, 4), round(lat + dlat, 4), round(lon + dlon, 4))


def geocode(text):
    m = re.match(r"\s*(-?\d+(?:\.\d+)?)[\s,]+(-?\d+(?:\.\d+)?)\s*$", text)
    if m: return float(m.group(1)), float(m.group(2)), f"{m.group(1)}, {m.group(2)}"
    q = {"addressString": text, "maxResults": 1, "locationDescriptor": "any", "outputSRS": 4326}
    d = get_json(GEOCODER + "?" + urllib.parse.urlencode(q))
    f = (d.get("features") or [None])[0]
    if not f or (f["properties"].get("score") or 0) < 50: return None
    lon, lat = f["geometry"]["coordinates"][:2]
    return lat, lon, f["properties"].get("fullAddress") or text


def ask_area():
    last = None
    try: last = json.load(open(AREA_FILE))
    except Exception: pass
    print("\nWhich area? Type a BC place (Elko, Fernie, Williams Lake...) or a latitude and longitude (49.30, -115.11).")
    if last: print(f"Press Enter for the same as last time: {last['label']}, {last['km']} km around.")
    while True:
        t = input("Place: ").strip()
        if not t and last: return last["lat"], last["lon"], last["km"], last["label"]
        if not t: continue
        try: g = geocode(t)
        except Exception as e:
            print(f"  Couldn't look that up ({e}). Type a latitude and longitude instead."); continue
        if not g: print("  Didn't find that place. Try a nearby town, or a latitude and longitude."); continue
        lat, lon, label = g
        print(f"  Found: {label}  ({lat:.4f}, {lon:.4f})")
        break
    print("\nHow far around it, in km? 100 covers a big valley and the roads out of it. The bigger the area, the more\n"
          "space and the slower the map on a phone (250 km at most).")
    t = input("km [100]: ").strip()
    km = max(10, min(250, int(t))) if t.isdigit() else 100
    return lat, lon, km, label


# The BC-Alberta line: the Rockies' divide from the US border up to Mount Robson country, then 120 degrees west
BC_AB = [(49.0, -114.06), (49.6, -114.69), (50.3, -115.36), (50.8, -115.78), (51.2, -116.25), (51.8, -116.9),
         (52.3, -117.55), (52.9, -118.3), (53.2, -118.75), (53.8, -119.88), (54.0, -120.0), (60.0, -120.0)]

def in_bc_at(lat, lon):
    if not (48.2 <= lat <= 60.0 and -139.1 <= lon <= -114.0): return False
    if lat <= BC_AB[0][0]: return lon < BC_AB[0][1]
    for (a, x1), (b, x2) in zip(BC_AB, BC_AB[1:]):
        if a <= lat <= b: return lon < x1 + (x2 - x1) * (lat - a) / (b - a)
    return lon < -120.0


def save(index, lid, label, group, shape, feats, about, source, pm=False):
    path = os.path.join(OUT, lid + ".geojson")
    with open(path + ".part", "w") as fh: json.dump({"type": "FeatureCollection", "features": feats}, fh, separators=(",", ":"))
    os.replace(path + ".part", path)
    entry = {"id": lid, "label": label, "group": group, "shape": shape, "file": lid + ".geojson", "count": len(feats),
             "fetched": time.strftime("%Y-%m-%d"), "about": about, "source": source, "size": os.path.getsize(path)}
    if pm and have_tool("tippecanoe") and feats:             # big line layers: tiles, so phones only load what they show
        pmt = os.path.join(OUT, lid + ".pmtiles")
        r = subprocess.run(["tippecanoe", "-q", "-o", pmt + ".part.pmtiles", "-l", lid, "-Z6", "-z13", "--force",
                            "--drop-densest-as-needed", "--simplification=4", path], capture_output=True)
        if r.returncode == 0:                                  # the tiles replace the big file
            os.replace(pmt + ".part.pmtiles", pmt); entry["pmtiles"] = entry["file"] = lid + ".pmtiles"
            entry["size"] = os.path.getsize(pmt); os.remove(path)
    index["layers"].append(entry)
    print(f"   {len(feats)} on the map  ({entry['size'] // 1024} KB{', as tiles' if entry.get('pmtiles') else ''})")


def keep(index, prev_index, lid):
    if lid in prev_index and os.path.exists(os.path.join(OUT, prev_index[lid]["file"])):
        index["layers"].append(prev_index[lid]); print("   (kept the copy from before)")


def main():
    a = sys.argv[1:]
    if a[:1] == ["--again"]:
        try: last = json.load(open(AREA_FILE))
        except Exception: sys.exit("No area picked yet: run this once without --again.")
        lat, lon, km, label = last["lat"], last["lon"], last["km"], last["label"]
    elif len(a) >= 2:
        lat, lon = float(a[0]), float(a[1]); km = max(10, min(250, int(a[2]) if len(a) > 2 else 100)); label = f"{lat}, {lon}"
    elif sys.stdin.isatty():
        lat, lon, km, label = ask_area()
    else:
        try:
            last = json.load(open(AREA_FILE)); lat, lon, km, label = last["lat"], last["lon"], last["km"], last["label"]
        except Exception: sys.exit("No area picked yet: run this from Get more where you can answer, once.")
    if not in_bc_at(lat, lon):
        print("Outside BC: you get OpenStreetMap camps, water, shelters and help, and in Canada cell towers and terrain.\n"
              "(BC's government layers and the wildfire snapshot are BC only for now.)")
    box = box_around(lat, lon, km)
    os.makedirs(OUT, exist_ok=True); os.makedirs(os.path.dirname(AREA_FILE), exist_ok=True)
    json.dump({"lat": lat, "lon": lon, "km": km, "label": label}, open(AREA_FILE, "w"))
    print(f"\nArea: {label}, {km} km around  (box {box})\n")
    index = {"area": {"label": label, "lat": lat, "lon": lon, "km": km, "box": box}, "layers": [],
             "attribution": "Province of BC (OGL-BC), ISED Canada and NRCan (OGL-Canada), OpenStreetMap contributors (ODbL)"}
    failed = 0
    in_bc = in_bc_at(lat, lon)
    prev_index = {}
    try:                                           # a layer that fails this time keeps its last copy: same area only
        prev = json.load(open(os.path.join(OUT, "layers.json")))
        if tuple(prev.get("area", {}).get("box", ())) == tuple(box):
            prev_index = {l["id"]: l for l in prev.get("layers", [])}
    except Exception: pass
    for lid, label_, group, shape, sources, about in (LAYERS if in_bc else []):
        print(f"==> {label_}", flush=True)
        out = []
        try:
            for typename, conv in sources:
                for f in fetch(typename, box):
                    props = conv(f.get("properties") or {})
                    if props is None or not f.get("geometry"): continue
                    geom = rnd(f["geometry"], 0.0 if shape == "point" else 0.00008 if shape == "line" else 0.0002)
                    if not geom: continue
                    out.append({"type": "Feature", "geometry": geom,
                                "properties": {k: v for k, v in props.items() if v not in (None, "")}})
        except Exception as e:
            failed += 1
            print(f"   !! couldn't get it this time ({e}). Run this again later: the rest still works.")
            keep(index, prev_index, lid)
            continue
        save(index, lid, label_, group, shape, out, about, "Province of BC open data (OGL-BC)")

    # --- water and shelter everywhere (and camps and help outside BC), from OpenStreetMap
    print("==> Springs, water, huts and shelters" + ("" if in_bc else "; campsites; help"), flush=True)
    try:
        got = overpass(box, in_bc)
        for lid, label_, group, about in (
                ("osmwater", "Springs, water, huts, shelters", "Water", "From OpenStreetMap (mapped by volunteers). "
                 "Springs and streams aren't tested: filter or boil."),
                ("osmcamp", "Campsites", "Shelter and access", "From OpenStreetMap. Check fees and seasons."),
                ("osmhelp", "Hospitals, police, fire, airstrips", "Help", "From OpenStreetMap. Call ahead when you can.")):
            if in_bc and lid != "osmwater": continue
            save(index, lid, label_, group, "point", got.get(lid, []), about, "OpenStreetMap contributors (ODbL)")
    except Exception as ex:
        failed += 1; print(f"   !! couldn't get it this time ({ex})")
        for lid in ("osmwater", "osmcamp", "osmhelp"): keep(index, prev_index, lid)

    in_canada = 41.6 <= lat <= 83.2 and -141.1 <= lon <= -52.5
    if in_canada:
        print("==> Cell towers (Canada's licensed cell sites: a big national file, kept for next time)", flush=True)
        try:
            save(index, "cells", "Cell towers", "Help", "point", towers(box),
                 "Licensed cell sites. Green ring: has a low band (600-850 MHz) that reaches farthest. Climb toward one "
                 "with a clear line of sight for your best chance of a bar. Bell phones use TELUS sites in much of the West.",
                 "ISED Canada (OGL-Canada)")
        except Exception as ex:
            failed += 1; print(f"   !! couldn't get it this time ({ex})"); keep(index, prev_index, "cells")

        print("==> Terrain: contour lines", flush=True)
        try:
            if get_tools():
                out, step = contours(box, km)
                save(index, "terrain", f"Contour lines (every {step} m)", "Terrain", "line", out,
                     f"Elevation lines every {step} m, thicker every 500 m. Lines close together: steep.",
                     "NRCan MRDEM (OGL-Canada)", pm=True)
            else:
                print("   skipped (no GDAL)"); keep(index, prev_index, "terrain")
        except Exception as ex:
            failed += 1; print(f"   !! couldn't make it this time ({ex})"); keep(index, prev_index, "terrain")
    # old layers from a different area are cleared out, so the map never mixes two places
    wanted = {l["file"] for l in index["layers"]} | {l.get("pmtiles") for l in index["layers"] if l.get("pmtiles")}
    for f in os.listdir(OUT):
        if f.endswith((".geojson", ".pmtiles")) and f not in wanted:
            try: os.remove(os.path.join(OUT, f))
            except OSError: pass
    index["attribution"] = ", ".join(dict.fromkeys(l.get("source", "") for l in index["layers"] if l.get("count"))) or index["attribution"]
    with open(os.path.join(OUT, "layers.json"), "w") as fh: json.dump(index, fh, indent=1)
    print("\n" + ("Done. " if not failed else f"Done, but {failed} layer(s) didn't come: run this again later. ") +
          "Open the map (SpudNet > Map) and tap Layers to switch them on.")
    print("Sources: " + index["attribution"] + ".")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    try: main()
    except KeyboardInterrupt: sys.exit(130)
