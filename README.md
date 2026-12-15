# RTL8188FU / RTL8188FTV Wi-Fi driver for MiSTer FPGA

Ready-to-use build of the out-of-tree **`rtl8188fu`** Linux driver for the
[MiSTer FPGA](https://github.com/MiSTer-devel) (DE10-Nano). It covers cheap USB Wi-Fi
dongles with the Realtek **RTL8188FU / RTL8188FTV** chip (USB ID **`0BDA:F179`**).

This project only packages the driver for MiSTer. The driver itself was written and is
maintained by others: see [Credits](#credits).

| | |
|---|---|
| MiSTer kernel | `6.18.38-MiSTer` (branch `MiSTer-v6.18`) |
| Driver | [kelebek333/rtl8188fu](https://github.com/kelebek333/rtl8188fu) |
| Dongle | RTL8188FTV / RTL8188FU, `0BDA:F179` |

## Install

1. Download the zip from the [latest release](../../releases/latest).
2. Extract it to the root of your MiSTer SD card (`/media/fat`). It adds:
   ```
   Scripts/install_rtl8188fu_wifi.sh
   linux/wifi-driver/rtl8188fu.ko
   linux/wifi-driver/rtl8188fufw.bin
   linux/wifi-driver/load.sh
   ```
3. On the MiSTer, open the OSD, go to **Scripts** and run **install_rtl8188fu_wifi**.
4. Reboot, plug in the dongle, then run **wifi.sh** from **Scripts** to connect.

Check your kernel first with `uname -r` (SSH or F9 console). It must print `6.18.38-MiSTer`.
A module built for a different kernel won't load.

### What the installer does

It adds three marked lines near the top of `/media/fat/linux/user-startup.sh`, creating
the file if it doesn't exist. **If you already have a `user-startup.sh`, everything else
in it is kept**:

- a backup is saved as `user-startup.sh.bak`
- Windows (CRLF) line endings are converted, since they break the script
- running the installer again replaces the block, it never adds a second copy

On each boot those lines run `linux/wifi-driver/load.sh`, which:

1. copies the firmware to `/lib/firmware/rtlwifi/` (the root filesystem is rebuilt at every boot)
2. blacklists and unloads the kernel's built-in `rtl8xxxu` driver, which also claims `0BDA:F179`
3. loads `cfg80211` and then `rtl8188fu.ko`; if that fails (e.g. after a kernel update) it
   reloads `rtl8xxxu` so the dongle still works

### Uninstall

```sh
sh /media/fat/Scripts/install_rtl8188fu_wifi.sh uninstall
```

Then delete `linux/wifi-driver/` and the script, and reboot.

### Troubleshooting

```sh
uname -r                   # must match the kernel in the release name
lsmod | grep rtl8188fu     # driver loaded?
dmesg | grep -i -E 'rtl|8188|firmware' | tail -20
```

> **Tip:** the stock MiSTer kernel already includes `rtl8xxxu`, which supports this chip
> since Linux 6.2. If that works for your dongle, you may not need this package at all.

## After a MiSTer Linux update

If a MiSTer update moves to a new kernel version, `rtl8188fu.ko` must be rebuilt for it.
Check for a newer release here, or build it yourself.

### Build on Windows (WSL) or Linux

```sh
sudo apt install -y build-essential git bc bison flex libssl-dev libelf-dev libncurses-dev curl xz-utils kmod file
./build-local.sh                         # default: MiSTer-v6.18 kernel, driver master
./build-local.sh MiSTer-v6.18 cefa9185   # specific kernel branch / driver commit
./build-local.sh MiSTer-v6.18 master ""  # kernel without the default "-MiSTer" suffix
```

The script works in `~/mister-wifi-build` and puts the finished files in
`sdcard/linux/wifi-driver/`. The first build takes 1–2 minutes and rebuilds take
seconds. On Windows, run it from WSL; the work directory stays on the Linux filesystem
because builds on `/mnt/c` are slow.

How it builds:
- the kernel tree is prepared with `MiSTer_defconfig` and the same Arm GNU toolchain
  (10.2-2020.11) used for the official MiSTer kernel
- only `modules_prepare` runs, with no full kernel build; this is safe because the MiSTer
  kernel has `CONFIG_MODVERSIONS` off, and the `vermagic` is checked against the kernel
  release
- the module is checked for the `0BDA:F179` device alias

### Build on GitHub

**Actions → Build rtl8188fu for MiSTer → Run workflow**, then download the artifact.
It runs the same `build-local.sh`.

## Credits

- **[kelebek333/rtl8188fu](https://github.com/kelebek333/rtl8188fu)**: the driver source
  used here, kept building on current kernels (4.15 – 7.0). GPL-2.0.
- **[ulli-kroll/rtl8188fu](https://github.com/ulli-kroll/rtl8188fu)**: the original
  cleaned-up Linux port that kelebek333's driver is forked from.
- **Realtek Semiconductor Corp.**: the original vendor driver
  (`RTL8188FU_Linux_v4.3.23.6`) and the `rtl8188fufw.bin` firmware.
- **[MiSTer-devel/Linux-Kernel_MiSTer](https://github.com/MiSTer-devel/Linux-Kernel_MiSTer)**
  and the MiSTer FPGA project: the kernel source and `MiSTer_defconfig` this is built against.
- **[Arm GNU Toolchain](https://developer.arm.com/downloads/-/gnu-a)**: the cross-compiler.

## Licenses

- Scripts in this repository: [GPL-2.0](LICENSE), the same license as the driver.
- `rtl8188fu.ko` is built unmodified from GPL-2.0 source. The exact source commit is
  listed in each release and in `driver_commit.txt` in the build output.
- `rtl8188fufw.bin` is Realtek firmware, redistributed unmodified under
  [Realtek's license](licenses/LICENCE.rtlwifi-firmware.txt). It is identical to
  `rtlwifi/rtl8188fufw.bin` in the official
  [linux-firmware](https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git)
  repository.

Not affiliated with Realtek or the MiSTer FPGA project.
