# Re-enumerate the tablet's recovery USB device (18d1:d001), like unplugging and replugging it.
import ctypes, sys
u = ctypes.CDLL('/opt/homebrew/lib/libusb-1.0.dylib')
u.libusb_open_device_with_vid_pid.restype = ctypes.c_void_p
ctx = ctypes.c_void_p()
u.libusb_init(ctypes.byref(ctx))
vid, pid = (int(a, 16) for a in sys.argv[1:3]) if len(sys.argv) > 2 else (0x18d1, 0xd001)
h = u.libusb_open_device_with_vid_pid(ctx, vid, pid)
if not h: sys.exit('device not found')
rc = u.libusb_reset_device(ctypes.c_void_p(h))
print('reset rc', rc)
u.libusb_close(ctypes.c_void_p(h)); u.libusb_exit(ctx)
