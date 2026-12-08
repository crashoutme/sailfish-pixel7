# This file is sourced by LuneOS's initramfs after the stock early modules load.
start_ram_boot() {
    export HOME=/root ADB_EXTERNAL_STORAGE=/tmpmnt
    local module name total loaded status gadget udc flash
    total=0
    loaded=0
    while read -r module; do
        [ -n "$module" ] || continue
        total=$((total + 1))
        name=$(basename "$module" .ko | tr '-' '_')
        if grep -q "^$name .* Live " /proc/modules; then
            loaded=$((loaded + 1))
        else
            tell_kmsg "RAM boot: missing module $name"
        fi
    done </lib/modules/modules.load
    status="LuneOS RAM $loaded of $total modules"
    tell_kmsg "$status"

    # Installed boot: userdata is the only partition that may be written.
    local ud pn disk
    ud=""
    for flash in /sys/class/block/sd*; do
        pn=$(sed -n 's/^PARTNAME=//p' "$flash/uevent")
        [ "$pn" = userdata ] && ud=${flash##*/}
    done
    [ -n "$ud" ] || { tell_kmsg "no userdata partition"; return 1; }
    disk=${ud%%[0-9]*}
    for flash in /sys/class/block/sd*; do
        name=${flash##*/}
        [ "$name" = "$ud" ] || [ "$name" = "$disk" ] && continue
        blockdev --setro "/dev/$name" || return 1
        [ "$(blockdev --getro "/dev/$name")" = 1 ] || return 1
    done
    mkdir -p /tmpmnt /config /dev/usb-ffs/adb /data/misc/adb
    cp /adb_keys /data/misc/adb/adb_keys
    mount -t configfs none /config || return 1
    gadget=/config/usb_gadget/luneos_ram
    mkdir "$gadget"
    write "$gadget/idVendor" 0x18d1
    write "$gadget/idProduct" 0xd002
    mkdir "$gadget/strings/0x409" "$gadget/configs/c.1"
    write "$gadget/strings/0x409/manufacturer" LuneOS
    write "$gadget/strings/0x409/product" "$status"
    write "$gadget/strings/0x409/serialnumber" LUNEOS-RAM-PANTHER
    mkdir "$gadget/functions/ffs.adb"
    ln -s "$gadget/functions/ffs.adb" "$gadget/configs/c.1/"
    mount -o uid=2000,gid=2000 -t functionfs adb /dev/usb-ffs/adb || return 1
    /usr/bin/adbd &
    ram_adbd=$!

    # ADB creates the endpoints after it has written the FunctionFS descriptors.
    local attempt
    attempt=0
    while [ ! -e /dev/usb-ffs/adb/ep1 ] && [ "$attempt" -lt 30 ]; do
        sleep 1
        attempt=$((attempt + 1))
    done
    if [ ! -e /dev/usb-ffs/adb/ep1 ]; then
        tell_kmsg "RAM boot: adbd did not open FunctionFS; exposing module count by USB serial"
        rm "$gadget/configs/c.1/ffs.adb"
        mkdir "$gadget/functions/acm.usb0"
        ln -s "$gadget/functions/acm.usb0" "$gadget/configs/c.1/"
    fi

    while [ -z "$(cat "$gadget/UDC")" ]; do
        for udc in /sys/class/udc/*; do
            [ -e "$udc" ] && write "$gadget/UDC" "${udc##*/}" && break
        done
        [ -n "$(cat "$gadget/UDC")" ] || sleep 1
    done
    # Never format here: userdata must already be ext4 (the installer does that).
    mount -t ext4 -o noatime "/dev/$ud" /tmpmnt || { tell_kmsg "userdata is not ext4"; return 1; }
    # Until the installer has marked the images complete, wait for it over USB.
    [ -e /tmpmnt/installed ] || rm -f /tmpmnt/start-luneos
    while [ ! -e /tmpmnt/installed ] && [ ! -e /tmpmnt/start-luneos ]; do
        sleep 1
    done
    [ -s /tmpmnt/rootfs.img ] && [ -s /tmpmnt/android-rootfs.img ] || return 1
    touch /tmpmnt/.writable_image
    return 0
}
