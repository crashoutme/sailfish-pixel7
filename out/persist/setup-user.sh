#!/bin/sh
# Normal Sailfish user session on the Pixel 7. Safe to run twice; run on the phone or in the image.
set -e
getent passwd 100000 >/dev/null || useradd -u 100000 -U -d /home/defaultuser -s /bin/sh defaultuser
for g in users input video audio render privileged; do getent group $g >/dev/null && usermod -a -G $g defaultuser; done

# The GPU driver needs this padding in every process, including setgid ones, which ignore LD_PRELOAD.
echo /opt/ramadb/tls-padding.so > /etc/ld.so.preload
/bin/true

mkdir -p /var/lib/environment/nemo /var/lib/environment/compositor /etc/udev/rules.d
cat > /var/lib/environment/nemo/70-pixel7.conf <<'E'
HYBRIS_LD_LIBRARY_PATH=/system/lib64:/vendor/lib64:/odm/lib64:/vendor/lib64/hw:/vendor/lib64/egl
E
cat > /var/lib/environment/compositor/70-pixel7.conf <<'E'
EGL_PLATFORM=hwcomposer
QT_QPA_PLATFORM=hwcomposer
QT_QPA_EGLFS_WIDTH=1080
QT_QPA_EGLFS_HEIGHT=2400
QT_QPA_EGLFS_PHYSICAL_WIDTH=65
QT_QPA_EGLFS_PHYSICAL_HEIGHT=144
QSG_RENDER_LOOP=basic
QMLSCENE_DEVICE=
LIPSTICK_OPTIONS="-plugin evdevtouch:/dev/input/event4 -plugin evdevkeyboard:/dev/input/event0"
E
echo 'SUBSYSTEM=="dma_heap", KERNEL=="system|system-uncached", MODE="0666"' > /etc/udev/rules.d/90-pixel7-gpu.rules

# Lipstick is setgid, which makes libhybris ignore HYBRIS_LD_LIBRARY_PATH. Run a plain copy;
# the user's membership of "privileged" stands in for the setgid bit.
mkdir -p /etc/systemd/user/lipstick.service.d
printf '[Service]\nExecStart=\nExecStart=/usr/local/share/sfos-ram/lipstick $LIPSTICK_OPTIONS --systemd\n' \
    > /etc/systemd/user/lipstick.service.d/90-pixel7.conf

# Root-side preparation, then log the user in (their session starts Lipstick).
cat > /usr/local/sbin/start-user-ui <<'E'
#!/bin/sh
# Loop guard: if the last session crashed the kernel, stay at a USB shell instead of looping.
guard=/userdata/ui-boot-pending
[ -e $guard ] && { echo "skipped: the last start did not finish; delete $guard to retry"; exit 1; }
touch $guard; sync
/usr/local/sbin/start-container || exit 1
. /usr/local/share/sfos-ram/hybris-env.sh
unset LD_PRELOAD EGL_PLATFORM HYBRIS_LD_LIBRARY_PATH
chmod 666 /dev/dma_heap/system /dev/dma_heap/system-uncached
# Sound needs the vendor partition, so it is configured once Android is mounted.
/usr/local/sbin/setup-audio || echo "audio setup failed"
systemctl start autologin@100000
(sleep 45; rm -f $guard; sync) &
E
chmod 755 /usr/local/sbin/start-user-ui
cat > /etc/systemd/system/sailfish-ui.service <<'E'
[Unit]
Description=Android container and Sailfish user session
After=multi-user.target dbus.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/start-user-ui

[Install]
WantedBy=multi-user.target
E
rm -f /etc/systemd/system/autologin@100000.service

mkdir -p /etc/systemd/system/wpa_supplicant.service.d
printf '[Service]\nEnvironment=LD_PRELOAD=/usr/local/share/sfos-ram/no-pmksa.so\n' \
    > /etc/systemd/system/wpa_supplicant.service.d/90-pixel7.conf

find /etc/systemd -type f -exec chmod go-w {} +

# The home screen spins until this marker exists (normally provided by a device's config package).
cat > /etc/systemd/system/sailfish-init-done.service <<'UNIT'
[Unit]
Description=Mark boot as finished for the home screen
After=multi-user.target sailfish-ui.service
Requires=sailfish-ui.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/sh -c 'for i in $(seq 60); do pidof lipstick >/dev/null && break; sleep 1; done; mkdir -p /run/systemd/boot-status; touch /run/systemd/boot-status/init-done'

[Install]
WantedBy=multi-user.target
UNIT
mkdir -p /etc/systemd/system/multi-user.target.wants
ln -sfn ../sailfish-init-done.service /etc/systemd/system/multi-user.target.wants/sailfish-init-done.service
chmod 644 /etc/systemd/system/sailfish-init-done.service

# The first-run wizard (a dependency of several apps) blocks the home screen here; mark it done.
h=$(getent passwd defaultuser | cut -d: -f6)
mkdir -p $h/.config
touch $h/.config/jolla-startupwizard-done $h/.config/jolla-startupwizard-usersession-done
chown defaultuser: $h/.config $h/.config/jolla-startupwizard-done $h/.config/jolla-startupwizard-usersession-done
