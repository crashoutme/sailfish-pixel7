# Sailfish OS on the Google Pixel 7 (panther), experimental

An unofficial bring-up of Sailfish OS 5.1.0.11 on a Pixel 7, installed to internal storage
and booting on its own. Not affiliated with or supported by Jolla or Google.

**This erases the phone and can leave it unbootable.** It needs an unlocked bootloader and
was developed on one spare device. These are working notes and scripts, not an installer
you can run as-is.

Trying it with an AI coding agent? Point it at [AGENTS.md](AGENTS.md).

## Status

| Feature | State |
| --- | --- |
| Boot from internal storage | Works |
| Display, touch, power button | Works |
| 2.5x scaling, camera cutout | Works (cutout position is an estimate) |
| Wi-Fi, web browser | Works, with a workaround below |
| Apps (including sandboxed ones) | Load; not each one tested |
| Speaker sound, volume buttons, tones | Works |
| Bluetooth: pairing, headphone audio, switching off and on | Works (tested with one headset; calls and file transfer untested) |
| Wired headphones | Untested |
| Mobile network (calls, texts, data) | **Does not work**; see below |
| Camera: preview, photos, front camera, video with sound | Works |

## How it fits together

- A self-built GKI 6.1 kernel with SysV IPC (KMI preserved), with the initramfs built in,
  flashed to `boot_a`. Apart from `userdata`, only the three radio partitions below are
  written to.
- Sailfish lives on `userdata` as a loop-mounted `rootfs.img`.
- The Pixel's own Android vendor stack runs in an LXC container; libhybris and
  qt5-qpa-hwcomposer-plugin connect Lipstick to it.

## Problems solved

- **Kernel panic when a sandboxed app uses the GPU.** The stock `mali_kbase` looks up the
  caller's global PID inside its PID namespace and dereferences NULL
  (`gpu_dvfs_kctx_init`). `out/patch-mali.py` patches your own copy of the module and
  `out/load-mali.py` loads it before Android does. The offsets match one specific build.
- **Wi-Fi panic in the PMKSA flush path.** `out/persist/no-pmksa.c` is a preload shim for
  `wpa_supplicant` that drops those requests.
- **Apps stuck loading.** setgid launchers ignore `HYBRIS_LD_LIBRARY_PATH`, so the vendor
  library paths are built into libhybris (`out/build-hybris.sh`).
- **Blank screen.** Lipstick draws only once the real `mce` enables updates, and its setgid
  bit drops the TLS padding preload, so it runs from a plain copy.
- **Endless spinner on the home screen.** It waits for `/run/systemd/boot-status/init-done`.
- **No sound.** PulseAudio reaches the Android audio HAL through pulseaudio-modules-droid
  (`out/build-audio.sh`). The module crashes on the Pixel's Bluetooth LE and spatializer
  entries and cannot open float outputs, so `out/persist/setup-audio.sh` edits a copy of
  the audio policy at boot.
- **Sound policy service crashing.** It needs the ohm resolver and rule engine packages
  plus a D-Bus permission (`out/persist/resource-manager.conf`).
- **Greyed-out tones.** The stock profile defaults name missing files;
  `out/persist/20.pixel7-sounds.ini` points them at the Jolla tones.
- **Setup wizard blocking boot.** Several apps pull it in; `out/persist/setup-user.sh`
  marks it done. Extra apps are listed in `out/more-apps-list.txt`. Do not run an OS
  update: it could overwrite the changes above.
- **Boot loops.** Marker files on `userdata` skip the UI or Wi-Fi after a failed start.
  Wait about 3 minutes after boot before restarting, or Wi-Fi is skipped once.
  Previous-boot panics are in `/sys/fs/pstore/console-ramoops-0`.

## Bluetooth

Android's Bluetooth service (AIDL) drives the chip, and `bluebinder` (from Jolla's repository) connects it to BlueZ. Also needed:

- Kernel modules `bluetooth`, `rfcomm`, `hidp` and `hci_vhci` (`kbuild/bt.sh`).
- Google's `nitrous` power driver has to load before the Wi-Fi driver: both want netlink protocol 31.
- The service runs as uid 1002 and needs the power rfkill and `/proc/bluetooth/sleep` files (`out/load-bt.py`).
- Its "accelerated" start crashes it here, so it is switched off by property.
- Switching Bluetooth off must not cut chip power, or the service cannot restart it. `kbuild/rfkill-pixel7.py` patches `rfkill` for that. The chip stays powered while "off".
- Headphones appear with their audio profile off; `out/persist/bt-audio-switch.sh` selects A2DP.
- Packages `bluebinder` and `jolla-settings-bluetooth` come from Jolla and are not included here.

## Camera

- Google's camera provider and Halium's minimediaservice need the stock `libcamera_metadata.so` (copied from your own phone at start), or no cameras are listed.
- The camera HAL needs the stock `ro.product.product.*` properties, or taking a photo hangs.
- Video recording needs a `/dev/ashmem<boot_id>` node and Android's software codec list on the host side.
- `QT_GSTREAMER_CAMERABIN_FLAGS=6` keeps preview frames as GPU buffers.
- The Exynos H.264 encoder puts SPS/PPS in the same buffer as key frames, which gst-droid does not unpack. `out/gstfix/` has the patch (against gst-droid tag 0.20251025.0, LGPL-2.1+) and the script that rebuilds `libgstdroid` in a Sailfish build chroot with the matching `-devel` packages.

## Mobile network (unfinished)

**Back up `efs`, `efs_backup`, `modem_userdata` and `persist` before trying this, and keep
the copies private.** The modem writes to the first three. In testing it rewrote
`efs/nv_protected.bin` and then reported an all-zero IMEI; restoring that file and its
checksum from the phone's own backup brought the IMEI back.

What works: the modem boots, ofono talks to the AIDL radio HAL, the SIM is detected and
the cellular settings pages appear. What does not: the one carrier tried (AT&T, a SIM
that works in another phone) refuses registration on LTE with reject cause 15. The reason
is unknown. IMS/VoLTE is not set up, and no other carrier has been tried.

- `out/persist/mount-radio.sh`: mounts the radio partitions before Android starts, and
  `persist` read-only.
- `out/persist/binder.conf`, `gbinder.conf`: AIDL setup. It also needs a `radio` user
  (uid 1001).
- `out/radio-patches/`, built by `out/build-radio.sh`: accept the vendor RIL's indication
  type 4; stop replacing the pending IMEI request; no SIM logical channels (ofono
  crashed); ask the modem to be data centric (did not fix registration).
- `out/persist/radio-watch.sh`: restarts ofono if no modem appears after boot.
- Also needed from Jolla's repositories: `ofono-binder-plugin` and its libraries,
  `jolla-settings-networking-cellular` and `patterns-sailfish-cellular-apps`.

## Layout

- `kbuild/`: kernel build, packing and the SysV IPC patch
- `out/`: root filesystem, libhybris and image builds, device scripts
- `out/persist/`: install to storage, user session, boot services
- `out/overlay/`: Android container and early-boot files

## What is not included

No images, kernel binaries, Jolla packages, or Google/vendor files. Jolla's proprietary
packages are not redistributable; get what you are entitled to yourself. The scripts also
expect pieces that are not here:

- the earlier LuneOS Pixel 7 bring-up work (initramfs, kernel source, `adbd`), referred to
  as `/path/to/luneos-work`
- vendor init overrides and an `adb_keys` file in `out/overlay/`
- build VMs that mount `out/` at `/mnt/out`

Replace `YOUR_SERIAL` with your device's serial. The latest install image build has not
been test-installed from scratch.

## Credits

- [mer-hybris](https://github.com/mer-hybris) and [Halium](https://github.com/Halium)
- LuneOS, whose Pixel 7 bring-up this builds on
- `out/overlay/mount-android.sh` is ported from Droidian's `lxc-android`
- SysV IPC patch: [Herrie82/meta-smartphone#3](https://github.com/Herrie82/meta-smartphone/pull/3)

## License

GPL-3.0-only, except where [THIRD-PARTY.md](THIRD-PARTY.md) says otherwise.
