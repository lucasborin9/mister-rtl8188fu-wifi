#!/bin/sh
# Adds the rtl8188fu Wi-Fi driver loader to /media/fat/linux/user-startup.sh,
# creating that file if it doesn't exist. Safe to run more than once.
#   sh install_rtl8188fu_wifi.sh            install / update
#   sh install_rtl8188fu_wifi.sh uninstall  remove the block again

US="${USER_STARTUP:-/media/fat/linux/user-startup.sh}"
DRV="${DRIVER_DIR:-/media/fat/linux/wifi-driver}"
BEGIN="# BEGIN rtl8188fu wifi driver"
END="# END rtl8188fu wifi driver"

block() {
  echo "$BEGIN"
  echo "[ \"\$1\" = \"start\" ] && [ -f $DRV/load.sh ] && sh $DRV/load.sh"
  echo "$END"
}

if [ "$1" != "uninstall" ]; then
  for f in rtl8188fu.ko rtl8188fufw.bin load.sh; do
    [ -f "$DRV/$f" ] || { echo "Missing $DRV/$f - copy the wifi-driver folder first."; exit 1; }
  done
fi

if [ -f "$US" ]; then
  cp "$US" "$US.bak" || { echo "Could not back up $US"; exit 1; }
  echo "Backup: $US.bak"
  sed -i 's/\r$//' "$US"                    # Windows line endings break the script
  sed -i "/^$BEGIN\$/,/^$END\$/d" "$US"     # drop an older copy of the block
elif [ "$1" = "uninstall" ]; then
  echo "$US does not exist, nothing to remove."; exit 0
else
  printf '#!/bin/sh\n' > "$US"
  echo "Created $US"
fi

if [ "$1" = "uninstall" ]; then
  echo "Removed rtl8188fu block from $US"
  exit 0
fi

# Insert right after the shebang so an existing 'exit' or 'case' can't skip it
TMP="$US.tmp"
if head -n 1 "$US" | grep -q '^#!'; then
  { head -n 1 "$US"; block; tail -n +2 "$US"; } > "$TMP"
else
  { printf '#!/bin/sh\n'; block; cat "$US"; } > "$TMP"
fi
mv "$TMP" "$US"
chmod +x "$US" 2>/dev/null

echo "Added rtl8188fu block to $US"
echo "Reboot the MiSTer to load the driver, then run wifi.sh."
