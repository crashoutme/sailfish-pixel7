#!/bin/sh
# Pixel 7: ofono often starts before the modem is ready and then gives up on it.
# Restart it until the modem shows up (at most four times).
have() { dbus-send --system --print-reply --dest=org.ofono / org.ofono.Manager.GetModems 2>/dev/null | grep -q /ril_0; }
for try in 1 2 3 4; do
    sleep 60
    have && exit 0
    echo "no modem, restarting ofono ($try)"
    systemctl reset-failed ofono; systemctl restart ofono
done
