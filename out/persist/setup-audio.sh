#!/bin/sh
# Run on the phone as root: connect PulseAudio to the Pixel's Android audio HAL.
set -e
d=/etc/pulse/panther-audio
mkdir -p $d
cp /android/vendor/etc/audio_policy_configuration.xml /android/vendor/etc/bluetooth_audio_policy_configuration_7_0.xml \
   /android/vendor/etc/r_submix_audio_policy_configuration.xml /android/vendor/etc/audio_policy_volumes.xml \
   /android/vendor/etc/default_volume_tables.xml $d/
# The module cannot parse the spatializer and Bluetooth LE entries and crashes on them,
# so drop those ports and every route reference to them from our copy.
python3 - $d/audio_policy_configuration.xml <<'PY'
import re, sys, xml.etree.ElementTree as ET
tree = ET.parse(sys.argv[1])
root = tree.getroot()
bad = lambda e: "BLE" in e.get("type", "") or "SPATIALIZER" in e.get("flags", "")
gone = {e.get("name", e.get("tagName")) for e in root.iter() if e.tag in ("mixPort", "devicePort") and bad(e)}
gone |= {e.get("tagName") for e in root.iter("devicePort") if bad(e)}
for parent in list(root.iter()):
    for e in list(parent):
        if e.tag in ("mixPort", "devicePort") and bad(e):
            parent.remove(e)
        elif e.tag == "route":
            sources = [n for n in e.get("sources").split(",") if n not in gone]
            if e.get("sink") in gone or not sources:
                parent.remove(e)
            else:
                e.set("sources", ",".join(sources))
        elif e.tag == "item" and (e.text or "") in gone:
            parent.remove(e)
# The outputs advertise float samples, which the module cannot open; the HAL accepts 16 bit.
for m in root.iter("mixPort"):
    if m.get("name") in ("primary output", "deep buffer"):
        for profile in m.findall("profile"):
            profile.set("format", "AUDIO_FORMAT_PCM_16_BIT")
tree.write(sys.argv[1], encoding="UTF-8", xml_declaration=True)
PY
chmod 755 $d; chmod 644 $d/*
f=/etc/pulse/default.pa
[ -e $f.stock ] || cp -p $f $f.stock
# Generic ALSA detection would grab the raw sound card; the droid card module owns it.
sed "s/^load-module module-udev-detect.*/load-module module-droid-card config=\/etc\/pulse\/panther-audio\/audio_policy_configuration.xml/; \
     s/^load-module module-detect\$/#&/; s/^load-module module-jackdbus-detect.*/#&/" $f.stock > $f
# Sailfish's volume control and system sounds talk to PulseAudio over D-Bus.
sed -i 's/^load-module module-stream-restore$/load-module module-stream-restore-nemo/' $f
sed -i '/^load-module module-default-device-restore/i load-module module-dbus-protocol\nload-module module-meego-mainvolume' $f
# Move sound to Bluetooth headphones when they connect (see bt-audio-switch.sh).
sed -i 's/^load-module module-bluetooth-discover$/&\nload-module module-switch-on-connect/' $f
