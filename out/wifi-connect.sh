#!/bin/zsh
# Connect the Sailfish Pixel to your Wi-Fi. You type the password here; it goes straight to the phone.
S=SFOS-PANTHER
read "ssid?Wi-Fi name (exact, case matters): "
read -s "pass?Password (hidden): "; print
[[ -n $ssid && -n $pass ]] || { print "name and password are both needed"; exit 1 }
# Send it as a file: this phone's adb shell echoes piped input to the screen and never sees its end.
tmp=$(mktemp); trap 'rm -f $tmp' EXIT INT TERM
printf '[service_home]\nType=wifi\nName=%s\nPassphrase=%s\n' "$ssid" "$pass" > $tmp
unset pass
adb -s $S shell 'mkdir -p /home/.system/var/lib/connman' </dev/null
adb -s $S push $tmp /home/.system/var/lib/connman/home.config >/dev/null
adb -s $S shell 'chmod 600 /home/.system/var/lib/connman/home.config' </dev/null
hex=$(printf %s "$ssid" | xxd -p | tr -d '\n')
adb -s $S shell "sleep 3; d='dbus-send --system --print-reply --reply-timeout=40000 --dest=net.connman'
\$d /net/connman/technology/wifi net.connman.Technology.Scan >/dev/null
p=\$(\$d / net.connman.Manager.GetServices | grep -o '/net/connman/service/wifi_[0-9a-f]*_${hex}_managed_psk' | head -1)
[ -n \"\$p\" ] || { echo 'That network was not found.'; exit 1; }
pw=\$(sed -n 's/^Passphrase=//p' /home/.system/var/lib/connman/home.config)
\$d \$p net.connman.Service.SetProperty string:Passphrase variant:string:\"\$pw\" >/dev/null
unset pw
\$d \$p net.connman.Service.Connect >/dev/null
sleep 8
ip -4 addr show wlan0 | grep inet && ping -c 2 -W 3 releases.jolla.com" </dev/null
