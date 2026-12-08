# Guide for AI agents

For an AI coding agent helping someone try this port on their own Pixel 7. Humans are
welcome to read it too. Read [README.md](README.md) first: it has the status table and what
was fixed for each feature.

## What to tell your user before anything else

- This is **not an installer**. The scripts record how one phone was brought up. Several
  inputs are missing from the repo (see "What you have to supply").
- Installing **erases the phone** and can leave it unbootable.
- Only a Pixel 7 (`panther`) with an unlocked bootloader. Not the 7 Pro or 7a: partition
  names, driver offsets, UARTs and audio configuration differ.
- Developed on a single spare phone with stock Android 17 vendor partitions. A different
  firmware build may break things, the patched GPU driver in particular.
- Mobile service does not work. Do not use this as anyone's only phone.

## Rules for the agent

1. **Ask before** downloading, formatting, flashing, erasing, or writing to any partition.
   One approval covers that one action.
2. Check `fastboot getvar product` says `panther` before any fastboot write.
3. Before the install, have the user back up `efs`, `efs_backup`, `modem_userdata` and
   `persist`. They hold the IMEI and calibration data: keep them private, off GitHub and out
   of the chat. Never display, type or edit an IMEI.
4. Never ask for a password in chat. `out/wifi-connect.sh` prompts in the user's own
   terminal. Do not read back the file it writes on the phone.
5. Never commit or upload Jolla packages, Google or vendor binaries, images, signing keys,
   `adb_keys`, serial numbers, MAC addresses or partition dumps.
6. Do not run an OS update on the phone; it overwrites the fixes.
7. Do not boot Android again without telling the user it may wipe the Sailfish install.
8. Do not place emergency calls as a test.
9. Say what you verified and what you did not. A service that starts is not a feature that
   works: ask the user to check sound, picture and touch.

## What you have to supply

| Needed | Where the scripts expect it |
| --- | --- |
| Pixel 7 GKI kernel source (commit in `kbuild/build.sh`), shipped kernel config, ABI symbol list | VM mounts at `/mnt/kernel-source.git`, `/mnt/kbuild` |
| LuneOS Pixel 7 bring-up: initramfs, `adbd`, container files, Android rootfs | `/path/to/luneos-work`, `/build/luneos.img` |
| Sailfish SDK target and Jolla packages you are entitled to | see `out/setup.sh` (5.1.0.11 repositories) |
| `libhybris`, `android-headers`, `qt5-qpa-hwcomposer-plugin` sources | `/mnt/target/src` |
| Package folders: `camera-rpms`, `bt-rpms`, `radio-rpms`, `cellular-rpms`, `z25` | under `out/` |
| The phone's own `mali_kbase.ko`, patched with `out/patch-mali.py` | `out/mali_kbase.ko` |
| Your `adb_keys`, vendor init overrides | `out/overlay/` |

Replace `YOUR_SERIAL` and `/path/to/luneos-work` locally, and keep those edits out of commits.
The build ran in two arm64 Linux VMs (one for the kernel, one for the root filesystem) on a
Mac, with this repository's `out/` mounted at `/mnt/out`.

## Order of work

Do not skip the RAM-boot stage: it proves the kernel and userspace without writing anything.

1. **Kernel.** `kbuild/build.sh`, then `kbuild/pack.py`. Keep the signing key from this
   build: later modules must be signed with it.
2. **Root filesystem.** `out/rebuild.sh`, `out/devroot.sh`, `out/build-hybris.sh`,
   `out/build-qpa.sh`, `out/build-audio.sh`, `out/container-pkgs.sh`.
3. **Extra pieces.**
   - Video: `out/gstfix/` (apply the patch to gst-droid, then `build.sh`).
   - Bluetooth: `kbuild/bt.sh`, then copy `bluetooth`, `rfcomm`, `hidp` and `hci_vhci`
     to `out/bt/`.
   - `rfkill.ko`: use the one from `kbuild/rfkill.sh` (patched) as `out/rfkill.ko`, not the
     unpatched one `bt.sh` also produces.
4. **Image.** `out/mkimage.sh` (RAM image), or with `PERSIST=1` for the install image.
5. **RAM boot.** `out/boot-sailfish.sh`. Writes nothing to the phone.
6. **Install.** Only with the user's explicit yes: `out/persist/install.sh --erase-android`.
   It formats `userdata` and RAM-boots the kernel. `out/persist/boot.sh` starts the
   installed system from the bootloader. Flashing the kernel to `boot_a` so the phone
   boots by itself is a separate, deliberate step.
7. **Test with the user**, one feature at a time.

The newest `mkimage.sh` has **not** been test-built and installed from scratch: camera and
Bluetooth changes were applied to a running phone, then added to the script. Expect to fix
things there.

## Debugging

- Shell: `adb` (the device appears as `SFOS-PANTHER`). There is no `insmod`, `strings` or
  `bluetoothctl`; load modules with the Python scripts.
- Android side: `lxc-attach -n android -- /system/bin/logcat -d`. Read this first when a
  hardware feature fails; the real error is usually there.
- Sailfish side: `journalctl -b`, and `su - defaultuser -c "..."` for PulseAudio and user
  services.
- Kernel panics from the previous boot: `/sys/fs/pstore/console-ramoops-0`.
- Before `reboot`, remove `/userdata/wifi-boot-pending` and `sync`, or Wi-Fi may be
  skipped once.
- Files created by boot scripts get a tight umask. Android's init ignores group- or
  world-writable `.rc` files, and apps cannot read root-only ones.
- Test after a reboot, not only on the running system. Several fixes first failed there on
  ordering or permissions.
- Keep a copy of every file you replace on the phone.

## Good next tasks

Untested or unfinished: wired headphones, microphone, Bluetooth calls and file transfer,
mobile network registration and IMS, GPS, sensors, fingerprint, suspend and battery life,
and a from-scratch run of the build and install.
