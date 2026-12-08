#!/bin/sh
# Pixel 7 port: Bluetooth audio cards appear with profile "off" and nothing here switches
# them on (stock Sailfish does it from its policy module). Select A2DP when one appears;
# module-switch-on-connect then moves the sound to it.
export LC_ALL=C
pick() {
    sleep 1
    pactl list cards | awk '
        /^Card #/ { name = ""; has = 0 }
        /^\tName: bluez_card/ { name = $2 }
        /^\t\ta2dp_sink:.*available: yes/ { has = 1 }
        /^\tActive Profile: off/ && name && has { print name }' |
    while read -r card; do
        pactl set-card-profile "$card" a2dp_sink
    done
}
pick
pactl subscribe | while read -r line; do
    case "$line" in
        *"'new' on card"*) pick ;;
    esac
done
