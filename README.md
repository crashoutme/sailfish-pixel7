# Sailfish OS on the Google Pixel 7 (panther), experimental

An unofficial bring-up of Sailfish OS 5.1.0.11 on a Pixel 7, installed to internal storage
and booting on its own. Not affiliated with or supported by Jolla or Google.

**This erases the phone and can leave it unbootable.** It needs an unlocked bootloader and
was developed on one spare device. These are working notes and scripts, not an installer
you can run as-is.

## Status

| Feature | State |
| --- | --- |
| Boot from internal storage | Works |
| Display, touch, power button | Works |
| 2.5x scaling, camera cutout | Works (cutout position is an estimate) |
| Wi-Fi, web browser | Works, with a workaround below |
| Apps (including sandboxed ones) | Load; not each one tested |
| Speaker sound, volume buttons, tones | Works |
| Microphone, calls, headphones, Bluetooth audio | Untested |
| Mobile network | Untested |
| Camera | Untested, unlikely to work |

## How it fits together

- A self-built GKI 6.1 kernel with SysV IPC (KMI preserved), with the initramfs built in,
  flashed to `boot_a`. Other partitions are left alone apart from `userdata`.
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
