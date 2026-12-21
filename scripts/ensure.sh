# source me:  . scripts/ensure.sh ; ensure
# Reconnects the tablet (booted Android) if the USB link dropped. The SM-P600 + Mac USB link drops
# often during long transfers; resetting the USB device from the host recovers it without replugging.
# Needs: brew install libusb. Find the ids with:  ioreg -p IOUSB -w0 -l | grep -E 'idVendor|idProduct'
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ensure() {
  for n in 1 2 3 4 5 6; do
    [ "$(adb get-state 2>/dev/null)" = device ] && return 0
    echo "  (reconnecting USB)" >&2
    python3 -I "$HERE/usbreset.py" ${TABLET_USB_ID:-4e8 6860} >/dev/null 2>&1; sleep 6
    [ "$(adb get-state 2>/dev/null)" = device ] || { adb kill-server >/dev/null 2>&1; adb start-server >/dev/null 2>&1; sleep 4; }
  done
  return 1
}
