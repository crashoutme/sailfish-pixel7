#!/bin/zsh
# Start the installed Sailfish (phone in the bootloader). Loads only the kernel; flashes nothing.
here=${0:A:h}
fastboot -s YOUR_SERIAL boot "$here/../../kbuild/persist/boot.img"
