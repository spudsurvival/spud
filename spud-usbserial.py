#!/usr/bin/env python3
"""A radio programming cable on an Android phone or tablet, with no root.

Android doesn't let apps open /dev/ttyUSB0 the way Linux does. With the Termux:API app, Termux can ask Android for
the cable ("termux-usb"), and Android hands over the raw USB device. This file then talks to the cable's chip
itself, the way the Linux kernel would, and looks like a serial port to CHIRP (read, write, timeout, baudrate...).

The four chip families programming cables use:
  CH340 / CH341   (1a86)  cheap Baofeng cables
  PL2303          (067b)  most Baofeng and Kenwood-style cables, genuine or not
  CP210x          (10c4)  Silicon Labs cables
  FTDI            (0403)  FTDI cables (often sold for Kenwood and Motorola)
plus radios with their own USB port that show up as a standard serial device (CDC-ACM).

How each chip is set up follows the Linux kernel drivers (ch341.c, pl2303.c, cp210x.c, ftdi_sio.c) and the open
usb-serial-for-android library. Standard library only; needs Termux's libusb package (SPUD's tablet store has it).

  termux-usb -l                                     list USB devices
  termux-usb -r -e ./spud-usbserial.py /dev/bus/usb/001/002     (probe: prints the chip it found)
"""
import ctypes, ctypes.util, glob, os, sys, time

VENDOR_CHIPS = {0x1a86: "ch34x", 0x067b: "pl2303", 0x10c4: "cp210x", 0x0403: "ftdi"}
LIBUSB_ERROR_TIMEOUT = -7


class USBError(IOError):
    pass


# ---- libusb through ctypes ----
class _DevDesc(ctypes.Structure):
    _fields_ = [("bLength", ctypes.c_uint8), ("bDescriptorType", ctypes.c_uint8), ("bcdUSB", ctypes.c_uint16),
                ("bDeviceClass", ctypes.c_uint8), ("bDeviceSubClass", ctypes.c_uint8), ("bDeviceProtocol", ctypes.c_uint8),
                ("bMaxPacketSize0", ctypes.c_uint8), ("idVendor", ctypes.c_uint16), ("idProduct", ctypes.c_uint16),
                ("bcdDevice", ctypes.c_uint16), ("iManufacturer", ctypes.c_uint8), ("iProduct", ctypes.c_uint8),
                ("iSerialNumber", ctypes.c_uint8), ("bNumConfigurations", ctypes.c_uint8)]


class _EpDesc(ctypes.Structure):
    _fields_ = [("bLength", ctypes.c_uint8), ("bDescriptorType", ctypes.c_uint8), ("bEndpointAddress", ctypes.c_uint8),
                ("bmAttributes", ctypes.c_uint8), ("wMaxPacketSize", ctypes.c_uint16), ("bInterval", ctypes.c_uint8),
                ("bRefresh", ctypes.c_uint8), ("bSynchAddress", ctypes.c_uint8),
                ("extra", ctypes.c_void_p), ("extra_length", ctypes.c_int)]


class _IfDesc(ctypes.Structure):
    _fields_ = [("bLength", ctypes.c_uint8), ("bDescriptorType", ctypes.c_uint8), ("bInterfaceNumber", ctypes.c_uint8),
                ("bAlternateSetting", ctypes.c_uint8), ("bNumEndpoints", ctypes.c_uint8), ("bInterfaceClass", ctypes.c_uint8),
                ("bInterfaceSubClass", ctypes.c_uint8), ("bInterfaceProtocol", ctypes.c_uint8), ("iInterface", ctypes.c_uint8),
                ("endpoint", ctypes.POINTER(_EpDesc)), ("extra", ctypes.c_void_p), ("extra_length", ctypes.c_int)]


class _Iface(ctypes.Structure):
    _fields_ = [("altsetting", ctypes.POINTER(_IfDesc)), ("num_altsetting", ctypes.c_int)]


class _CfgDesc(ctypes.Structure):
    _fields_ = [("bLength", ctypes.c_uint8), ("bDescriptorType", ctypes.c_uint8), ("wTotalLength", ctypes.c_uint16),
                ("bNumInterfaces", ctypes.c_uint8), ("bConfigurationValue", ctypes.c_uint8), ("iConfiguration", ctypes.c_uint8),
                ("bmAttributes", ctypes.c_uint8), ("MaxPower", ctypes.c_uint8),
                ("interface", ctypes.POINTER(_Iface)), ("extra", ctypes.c_void_p), ("extra_length", ctypes.c_int)]


def find_libusb():
    prefix = os.environ.get("PREFIX", "/data/data/com.termux/files/usr")
    for p in [os.path.join(prefix, "lib", "libusb-1.0.so"), ctypes.util.find_library("usb-1.0") or ""] + \
             glob.glob("/usr/lib/*/libusb-1.0.so*") + glob.glob("/usr/lib/libusb-1.0.so*"):
        if p and (os.path.exists(p) or not p.startswith("/")):
            try: return ctypes.CDLL(p)
            except OSError: continue
    return None


class LibUSB:
    """The few libusb calls a serial cable needs, on a device Android handed over as a file descriptor."""
    def __init__(self):
        self.lib = find_libusb()
        if not self.lib:
            raise USBError("libusb isn't installed. On the tablet: apt install libusb (SPUD's tablet store has it).")
        L = self.lib
        L.libusb_init.argtypes = [ctypes.POINTER(ctypes.c_void_p)]
        L.libusb_wrap_sys_device.argtypes = [ctypes.c_void_p, ctypes.c_ssize_t, ctypes.POINTER(ctypes.c_void_p)]
        L.libusb_get_device.argtypes = [ctypes.c_void_p]; L.libusb_get_device.restype = ctypes.c_void_p
        L.libusb_get_device_descriptor.argtypes = [ctypes.c_void_p, ctypes.POINTER(_DevDesc)]
        L.libusb_get_active_config_descriptor.argtypes = [ctypes.c_void_p, ctypes.POINTER(ctypes.POINTER(_CfgDesc))]
        L.libusb_free_config_descriptor.argtypes = [ctypes.POINTER(_CfgDesc)]
        L.libusb_claim_interface.argtypes = [ctypes.c_void_p, ctypes.c_int]
        L.libusb_release_interface.argtypes = [ctypes.c_void_p, ctypes.c_int]
        for fn in ("libusb_detach_kernel_driver", "libusb_kernel_driver_active", "libusb_set_auto_detach_kernel_driver"):
            if hasattr(L, fn): getattr(L, fn).argtypes = [ctypes.c_void_p, ctypes.c_int]
        L.libusb_control_transfer.argtypes = [ctypes.c_void_p, ctypes.c_uint8, ctypes.c_uint8, ctypes.c_uint16,
                                              ctypes.c_uint16, ctypes.c_void_p, ctypes.c_uint16, ctypes.c_uint]
        L.libusb_bulk_transfer.argtypes = [ctypes.c_void_p, ctypes.c_ubyte, ctypes.c_void_p, ctypes.c_int,
                                           ctypes.POINTER(ctypes.c_int), ctypes.c_uint]
        L.libusb_close.argtypes = [ctypes.c_void_p]; L.libusb_exit.argtypes = [ctypes.c_void_p]
        try:          # Android: don't look around for devices, only use the one we're given
            L.libusb_set_option.argtypes = [ctypes.c_void_p, ctypes.c_int]
            L.libusb_set_option(None, 2)
        except AttributeError: pass
        self.ctx = ctypes.c_void_p()
        r = L.libusb_init(ctypes.byref(self.ctx))
        if r < 0: raise USBError(f"libusb wouldn't start ({r})")
        self.h = None

    def wrap(self, fd):
        h = ctypes.c_void_p()
        r = self.lib.libusb_wrap_sys_device(self.ctx, fd, ctypes.byref(h))
        if r < 0: raise USBError(f"couldn't open the USB device Android handed over ({r})")
        self.h = h
        # Some tablets have the chip's own driver built in, and it grabs the cable first (claiming then says "busy").
        # Ask the kernel to let go while we use it and take it back after, the way Android's own apps do.
        try: self.lib.libusb_set_auto_detach_kernel_driver(h, 1)
        except AttributeError: pass
        d = _DevDesc()
        self.lib.libusb_get_device_descriptor(self.lib.libusb_get_device(h), ctypes.byref(d))
        return d

    def interfaces(self):
        """[(number, class, [(address, attributes, max packet)])]"""
        cfg = ctypes.POINTER(_CfgDesc)()
        if self.lib.libusb_get_active_config_descriptor(self.lib.libusb_get_device(self.h), ctypes.byref(cfg)) < 0: return []
        out = []
        try:
            for i in range(cfg.contents.bNumInterfaces):
                alt = cfg.contents.interface[i].altsetting[0]
                eps = [(alt.endpoint[k].bEndpointAddress, alt.endpoint[k].bmAttributes, alt.endpoint[k].wMaxPacketSize)
                       for k in range(alt.bNumEndpoints)]
                out.append((alt.bInterfaceNumber, alt.bInterfaceClass, eps))
        finally:
            self.lib.libusb_free_config_descriptor(cfg)
        return out

    def claim(self, n):
        r = self.lib.libusb_claim_interface(self.h, n)
        if r == -6:                                     # busy: the kernel's driver has it; take it over, then try again
            try:
                if self.lib.libusb_kernel_driver_active(self.h, n) == 1: self.lib.libusb_detach_kernel_driver(self.h, n)
            except AttributeError: pass
            r = self.lib.libusb_claim_interface(self.h, n)
        if r == -6:
            raise USBError("the tablet's own system is holding the cable (busy). Close any app it was offered to "
                           "(Car Scanner, Torque...), unplug it, plug it back in, close the 'Choose an app' box, try again")
        if r < 0: raise USBError(f"couldn't claim the cable ({r}); unplug it, plug it back in, try again")

    def ctrl(self, rtype, req, value, index, data=b"", length=None, timeout=1000):
        if rtype & 0x80:          # device to us
            n = length or 0; buf = ctypes.create_string_buffer(n)
            r = self.lib.libusb_control_transfer(self.h, rtype, req, value & 0xFFFF, index & 0xFFFF, buf, n, timeout)
            if r < 0: raise USBError(f"cable didn't answer setup request {req:#x} ({r})")
            return buf.raw[:r]
        buf = ctypes.create_string_buffer(bytes(data), len(data)) if data else None
        r = self.lib.libusb_control_transfer(self.h, rtype, req, value & 0xFFFF, index & 0xFFFF, buf, len(data), timeout)
        if r < 0: raise USBError(f"cable refused setup request {req:#x} ({r})")
        return r

    def clear_halt(self, ep):
        try:
            self.lib.libusb_clear_halt.argtypes = [ctypes.c_void_p, ctypes.c_ubyte]
            self.lib.libusb_clear_halt(self.h, ep)
        except Exception: pass

    def bulk_in(self, ep, n, timeout_ms):
        buf = ctypes.create_string_buffer(n); got = ctypes.c_int(0)
        r = self.lib.libusb_bulk_transfer(self.h, ep, buf, n, ctypes.byref(got), max(1, int(timeout_ms)))
        if r < 0 and r != LIBUSB_ERROR_TIMEOUT: raise USBError(f"reading from the cable failed ({r})")
        return buf.raw[:got.value]

    def bulk_out(self, ep, data, timeout_ms):
        buf = ctypes.create_string_buffer(bytes(data), len(data)); done = ctypes.c_int(0)
        r = self.lib.libusb_bulk_transfer(self.h, ep, buf, len(data), ctypes.byref(done), max(1, int(timeout_ms)))
        if r < 0 and not (r == LIBUSB_ERROR_TIMEOUT and done.value): raise USBError(f"writing to the cable failed ({r})")
        return done.value

    def close(self, claimed=()):
        for n in claimed:
            try: self.lib.libusb_release_interface(self.h, n)
            except Exception: pass
        if self.h: self.lib.libusb_close(self.h); self.h = None
        if self.ctx: self.lib.libusb_exit(self.ctx); self.ctx = None


# ---- the serial port CHIRP sees ----
class UsbSerial:
    """Enough of pyserial's Serial for CHIRP's radio drivers: read, write, timeout, baudrate, rts, dtr, flushes."""

    def __init__(self, fd, baudrate=9600, timeout=0.5, write_timeout=2, usb=None):
        self.usb = usb or LibUSB()
        d = self.usb.wrap(fd)
        self.vid, self.pid, self.bcd = d.idVendor, d.idProduct, d.bcdDevice
        self.port = f"usb {self.vid:04x}:{self.pid:04x}"
        self.timeout, self.write_timeout = timeout, write_timeout
        self._baud, self._rts, self._dtr = int(baudrate), True, True
        self._buf = bytearray(); self.is_open = True; self._claimed = []
        self.sent = self.got = 0                 # byte counts, so a failure can say which side went quiet
        self.heard = b""                          # the first bytes the radio sent, for the error message
        self.said = b""                           # the first bytes we sent (to spot the cable echoing them back)
        ifs = self.usb.interfaces()
        self.chip = VENDOR_CHIPS.get(self.vid) or ("acm" if any(c == 0x0A for _, c, _ in ifs) else None)
        if not self.chip:
            self.usb.close(); raise USBError(f"this USB device ({self.vid:04x}:{self.pid:04x}) isn't a cable SPUD knows")
        self._pick_endpoints(ifs)
        getattr(self, "_init_" + self.chip)()
        # A byte the radio sent at the end of the last read can still be waiting in the cable. CHIRP would take it as
        # the radio's answer and everything after is off by one ("got 9 bytes, wanted 8"). Throw away anything waiting.
        time.sleep(0.05); self.reset_input_buffer(); self.got = 0; self.heard = b""

    def _pick_endpoints(self, ifs):
        data = [i for i in ifs if i[1] == 0x0A] if self.chip == "acm" else ifs[:1]
        comm = [i for i in ifs if i[1] == 0x02]
        self.iface = (comm or data or [(0, 0, [])])[0][0]          # requests go to the control interface
        self.ep_in, self.ep_out, self.packet = None, None, 64
        for n, _, eps in (data or ifs):
            for addr, attrs, size in eps:
                if attrs & 3 != 2: continue                         # bulk only
                if addr & 0x80 and self.ep_in is None: self.ep_in, self.packet = addr, size or 64
                elif not addr & 0x80 and self.ep_out is None: self.ep_out = addr
            if self.ep_in is not None and self.ep_out is not None:
                self.data_iface = n; break
        else:
            known = {"ch34x": (0x82, 0x02), "pl2303": (0x83, 0x02), "cp210x": (0x81, 0x01), "ftdi": (0x81, 0x02)}
            self.ep_in, self.ep_out = known.get(self.chip, (0x81, 0x01)); self.data_iface = 0
        for n in dict.fromkeys([self.iface, self.data_iface]):
            self.usb.claim(n); self._claimed.append(n)

    # -- CH340 / CH341
    def _ch_out(self, req, value, index=0): self.usb.ctrl(0x40, req, value, index)
    def _ch_in(self, req, value, index=0): return self.usb.ctrl(0xC0, req, value, index, length=2)
    def _ch_baud(self):
        factor, divisor = 1532620800 // self._baud, 3
        while factor > 0xFFF0 and divisor > 0: factor >>= 3; divisor -= 1
        if factor > 0xFFF0: raise USBError(f"the cable can't do {self._baud} baud")
        factor = 0x10000 - factor; divisor |= 0x80
        self._ch_out(0x9A, 0x1312, (factor & 0xFF00) | divisor); self._ch_out(0x9A, 0x0F2C, factor & 0xFF)
    def _ch_lines(self): self._ch_out(0xA4, ~((0x20 if self._dtr else 0) | (0x40 if self._rts else 0)) & 0xFFFF)
    def _init_ch34x(self):
        self._ch_in(0x5F, 0); self._ch_out(0xA1, 0, 0); self._ch_baud()
        self._ch_in(0x95, 0x2518); self._ch_out(0x9A, 0x2518, 0xC3)       # 8 data bits, receive and send on
        self._ch_in(0x95, 0x0706); self._ch_out(0xA1, 0x501F, 0xD90A); self._ch_baud(); self._ch_lines()

    # -- PL2303
    def _pl_vin(self, value, index=0): return self.usb.ctrl(0xC0, 0x01, value, index, length=1)
    def _pl_vout(self, value, index): self.usb.ctrl(0x40, 0x01, value, index)
    def _pl_coding(self):
        self.usb.ctrl(0x21, 0x20, 0, self.iface, self._baud.to_bytes(4, "little") + bytes([0, 0, 8]))
    def _pl_lines(self): self.usb.ctrl(0x21, 0x22, (1 if self._dtr else 0) | (2 if self._rts else 0), self.iface)
    def _init_pl2303(self):
        # Older chips (HX, TA, HXD: most Baofeng cables) need a fixed start-up sequence. The newer G series (HXN)
        # refuses its first request, which is how Linux's pl2303.c tells them apart too: then the sequence is skipped.
        try: self._pl_vin(0x8484); hxn = False
        except USBError: hxn = True
        if not hxn:
            self._pl_vout(0x0404, 0); self._pl_vin(0x8484); self._pl_vin(0x8383)
            self._pl_vin(0x8484); self._pl_vout(0x0404, 1); self._pl_vin(0x8484); self._pl_vin(0x8383)
            self._pl_vout(0, 1); self._pl_vout(1, 0); self._pl_vout(2, 0x44)
        self.pl_hxn = hxn
        self._pl_coding(); self._pl_lines()

    # -- CP210x
    def _cp(self, req, value, data=b""): self.usb.ctrl(0x41, req, value, self.iface, data)
    def _cp_baud(self): self._cp(0x1E, 0, self._baud.to_bytes(4, "little"))
    def _cp_lines(self): self._cp(0x07, (1 if self._dtr else 0) | (2 if self._rts else 0) | 0x0300)
    def _init_cp210x(self):
        self._cp(0x00, 1)                 # switch the port on
        self._cp(0x03, 0x0800)            # 8 data bits, no parity, 1 stop bit
        self._cp_baud(); self._cp_lines()

    # -- FTDI
    def _ft(self, req, value, index=0): self.usb.ctrl(0x40, req, value, index)
    def _ft_baud(self):
        base = 3000000; div8 = (base * 8 + self._baud // 2) // self._baud
        frac = [0, 3, 2, 4, 1, 5, 6, 7][div8 & 7]                 # FTDI's odd way of writing eighths
        val = (div8 >> 3) | (frac << 14); idx = frac >> 2
        if div8 >> 3 == 1: val, idx = (1 if (div8 & 7) else 0), 0       # 2M and 3M baud: special codes
        self._ft(3, val & 0xFFFF, idx)
    def _ft_lines(self): self._ft(1, 0x0300 | (1 if self._dtr else 0) | (2 if self._rts else 0))
    def _init_ftdi(self):
        self._ft(0, 0); self._ft_baud(); self._ft(4, 0x0008); self._ft(2, 0); self._ft_lines()
        self._ft(9, 2)                    # answer quickly: clone protocols are a lot of little back-and-forth

    # -- standard USB serial (radios with their own USB port)
    def _acm_coding(self): self.usb.ctrl(0x21, 0x20, 0, self.iface, self._baud.to_bytes(4, "little") + bytes([0, 0, 8]))
    def _acm_lines(self): self.usb.ctrl(0x21, 0x22, (1 if self._dtr else 0) | (2 if self._rts else 0), self.iface)
    def _init_acm(self): self._acm_coding(); self._acm_lines()

    # -- pyserial's interface
    @property
    def baudrate(self): return self._baud
    @baudrate.setter
    def baudrate(self, b):
        self._baud = int(b)
        {"ch34x": self._ch_baud, "pl2303": self._pl_coding, "cp210x": self._cp_baud, "ftdi": self._ft_baud,
         "acm": self._acm_coding}[self.chip]()
    def _lines(self):
        {"ch34x": self._ch_lines, "pl2303": self._pl_lines, "cp210x": self._cp_lines, "ftdi": self._ft_lines,
         "acm": self._acm_lines}[self.chip]()
    @property
    def rts(self): return self._rts
    @rts.setter
    def rts(self, v): self._rts = bool(v); self._lines()
    @property
    def dtr(self): return self._dtr
    @dtr.setter
    def dtr(self, v): self._dtr = bool(v); self._lines()
    def setRTS(self, v=True): self.rts = v
    def setDTR(self, v=True): self.dtr = v

    def _fill(self, timeout_ms):
        raw = self.usb.bulk_in(self.ep_in, max(self.packet, 64) * 4, timeout_ms)
        if self.chip == "ftdi":           # every packet starts with 2 status bytes: not data
            raw = b"".join(raw[i + 2:i + self.packet] for i in range(0, len(raw), self.packet))
        self._buf += raw; self.got += len(raw)
        if len(self.heard) < 24: self.heard += raw[:24 - len(self.heard)]
        return len(raw)

    def read(self, n=1):
        end = None if self.timeout is None else time.time() + self.timeout
        while len(self._buf) < n:
            left = 1000 if end is None else (end - time.time()) * 1000
            if left <= 0: break
            self._fill(min(left, 200))
        out = bytes(self._buf[:n]); del self._buf[:n]
        return out

    def write(self, data):
        data = bytes(data); sent = 0
        end = time.time() + (self.write_timeout or 2)
        while sent < len(data):
            if time.time() > end: raise USBError("the cable stopped taking data (write timeout)")
            sent += self.usb.bulk_out(self.ep_out, data[sent:sent + 4096], max(50, (end - time.time()) * 1000))
        self.sent += sent
        if len(self.said) < 256: self.said += data[:256 - len(self.said)]
        return sent

    @property
    def in_waiting(self):
        self._fill(5); return len(self._buf)
    def inWaiting(self): return self.in_waiting

    def reset_input_buffer(self):
        self._buf.clear()
        end = time.time() + 0.3                         # read and throw away until the cable is empty, never longer
        while time.time() < end and self._fill(5): self._buf.clear()
        self._buf.clear()
    flushInput = reset_input_buffer
    def reset_output_buffer(self): pass
    flushOutput = reset_output_buffer
    def flush(self): pass
    def log(self, message): pass                        # CHIRP's own serial wrapper has this; some radio drivers call it
    def read_until(self, expected=b"\n", size=None):
        out = bytearray(); end = time.time() + (self.timeout or 0) + 0.001
        while time.time() < end and (size is None or len(out) < size):
            b = self.read(1)
            if not b: continue
            out += b
            if out.endswith(expected): break
        return bytes(out)
    def readline(self, size=-1): return self.read_until(b"\n", None if size is None or size < 0 else size)
    def close(self):
        if self.is_open: self.usb.close(self._claimed); self.is_open = False
    def __enter__(self): return self
    def __exit__(self, *a): self.close()


def fd_from_args(args):
    """termux-usb puts the device's file descriptor last on the command line (and newer Termux:API in TERMUX_USB_FD)."""
    for a in reversed(args):
        if a.isdigit(): return int(a)
    v = os.environ.get("TERMUX_USB_FD", "")
    return int(v) if v.isdigit() else None


if __name__ == "__main__":
    fd = fd_from_args(sys.argv[1:])
    if fd is None:
        print("Run through termux-usb:  termux-usb -r -e ./spud-usbserial.py /dev/bus/usb/001/002"); sys.exit(1)
    try:
        s = UsbSerial(fd)
        print(f"OK: {s.chip} cable ({s.vid:04x}:{s.pid:04x}), in {s.ep_in:#x} out {s.ep_out:#x}, {s.baudrate} baud"); s.close()
    except Exception as e:
        print(f"!! {e}"); sys.exit(1)
