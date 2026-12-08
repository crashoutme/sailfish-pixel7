#!/bin/sh
# Bring up Wi-Fi. If a previous attempt never finished (kernel crash), skip so the phone cannot loop.
guard=/userdata/wifi-boot-pending
if [ -e $guard ]; then echo "skipped: the last attempt did not finish; delete $guard to retry"; exit 0; fi
touch $guard; sync
python3 /usr/local/share/sfos-ram/load-wifi.py || exit 1
sleep 10
# Bring wlan0 up first: until the firmware loads it reports a placeholder MAC, and saved
# networks are filed under the real one.
ip link set wlan0 up; sleep 5
systemctl restart wpa_supplicant connman
sleep 8
dbus-send --system --print-reply --dest=net.connman /net/connman/technology/wifi \
    net.connman.Technology.SetProperty string:Powered variant:boolean:true >/dev/null 2>&1
sleep 30
rm $guard; sync
echo "Wi-Fi started"
