#!/bin/sh
# Loads the out-of-tree rtl8188fu driver (RTL8188FTV / RTL8188FU, USB 0BDA:F179).
# Called from /media/fat/linux/user-startup.sh on boot.
DIR=/media/fat/linux/wifi-driver

# Firmware lives in the temporary root filesystem, so copy it on every boot
mkdir -p /lib/firmware/rtlwifi
cp "$DIR/rtl8188fufw.bin" /lib/firmware/rtlwifi/

# The stock kernel's rtl8xxxu also claims 0BDA:F179; keep it out of the way
mkdir -p /etc/modprobe.d
echo "blacklist rtl8xxxu" > /etc/modprobe.d/rtl8188fu.conf
rmmod rtl8xxxu 2>/dev/null

# Wireless stack dependency, then the Realtek driver
modprobe cfg80211
if ! grep -q '^rtl8188fu ' /proc/modules && ! insmod "$DIR/rtl8188fu.ko"; then
  # Usually a kernel version mismatch after a MiSTer update (see dmesg).
  # Fall back to the built-in driver so the dongle isn't left without one.
  echo "rtl8188fu: insmod failed, falling back to rtl8xxxu" > /dev/kmsg
  rm -f /etc/modprobe.d/rtl8188fu.conf
  modprobe rtl8xxxu
fi

exit 0
