# Raphael NetHunter Kernel for Android 17 (`4.14.357-openela-Linyx-NH`)

GitHub Actions build workflow and prebuilt releases for a **Kali NetHunter** `4.14.357-openela` kernel for **Xiaomi Redmi K20 Pro / Mi 9T Pro (`raphael` / `raphaelin`)**, built with **KernelSU-Next disabled (`CONFIG_KSU=n`)** so **Magisk** stays your root manager cleanly.

---

## Tested & Verified Environment

| Component | Verified Version / Value |
|---|---|
| **Device** | Xiaomi Redmi K20 Pro (`raphaelin` / `raphael`, SM8150) |
| **ROM** | `Project_Infinity-X-4.1-raphael-23.10.2026` (Android `17`, API `37`) |
| **Kernel** | `4.14.357-openela-Linyx-NH` (`#1 SMP PREEMPT`, Proton Clang `13.0.0`, LLD `13.0.0`) |
| **Kernel Base** | [`haroldfinthewriter/raphael-nethunter-kernel`](https://github.com/haroldfinthewriter/raphael-nethunter-kernel) (`4.14.357-openela`, `clone3` glibc fixes, `mac80211` injection, `rtl8188eus`, `ath9k_htc`, embedded Wi-Fi firmware, `CONFIG_KSU=n`) |
| **Root** | `Magisk v31.1` (`31100`, `Zygisk=1`, `Enforce DenyList=0`) |
| **Root / App Hiding** | `Nohello v0.0.7` (`zygisk_nohello`) + `Vector v2.2` (`zygisk_vector`, LSPosed) + `HMA-OSS Zygisk oss-179` (`hma_oss_zygisk`) |
| **NetHunter Chroot** | `Kali NetHunter v1.4.0` (`kali-nethunter-2026.3-generic-arm64-full.zip`) |

### Verified Working on Device
- Boots Android `17` cleanly with **Magisk 31.1** root and Zygisk modules intact
- Internal Wi-Fi (`wlan0` / `qcacld`) up and working (`<BROADCAST,MULTICAST,UP,LOWER_UP>`)
- NetHunter kernel options verified in `/proc/config.gz`:
  - `CONFIG_MAC80211=y` (Kali packet injection patch) & `CONFIG_CFG80211_WEXT=y`
  - `CONFIG_ATH9K_HTC=y` (AR9271 / AR7010), `CONFIG_RTL8188EU=y` (aircrack-ng TL-WN722N v2/v3), `CONFIG_RTL8XXXU=y`, `CONFIG_MT7601U=y`
  - `CONFIG_BT_HCIBTUSB=y` (USB Bluetooth adapters)
  - `CONFIG_USB_CONFIGFS_F_HID=y` (USB HID gadget / DuckHunter HID)
  - `CONFIG_DVB_USB_RTL28XXU=y` (RTL-SDR)

---

## Downloads (Releases)

1. **`raphael-nethunter-*.zip` (Recommended — Universal `AnyKernel3` zip):**
   - Replaces **only** the kernel `Image` inside your current `boot` partition (`split_boot` / `flash_boot`), preserving your own ROM's `dtb` and Magisk ramdisk.
2. **`raphael-nethunter-*-magisk31.1-infinityx4.1-boot.img` (Raw `boot.img`):**
   - Pre-repacked `128 MiB` `boot.img` (`HEADER_VER 2`, `OS_VERSION 17.0.0`) containing `4.14.357-openela-Linyx-NH` + `Project_Infinity-X-4.1` `dtb` + `Magisk v31.1` ramdisk.
   - Only flash the `.img` directly if you are on **`Project_Infinity-X-4.1-raphael-23.10.2026`** (other ROMs should use the `AnyKernel3` `.zip` instead).

---

## Flashing & Safety Notes

1. **Back up your current working `boot` first:**
   ```bash
   su -c "dd if=/dev/block/bootdevice/by-name/boot of=/sdcard/Download/boot-backup.img"
   ```
2. Flash the `AnyKernel3` `.zip` in recovery (OrangeFox / TWRP) and reboot.
3. If anything fails to boot or breaks hardware, boot to recovery → **Install Image** → flash `boot-backup.img` to **Boot**.

> **Note on NetHunter hardware features:** The phone's internal `wlan0` (`qcacld`) does not support monitor mode or packet injection—use a supported USB OTG Wi-Fi adapter (`AR9271`, `RTL8188EUS`, `MT7601U`, `RT2800USB`, etc.). For USB HID attacks, plug the USB cable into the target first before enabling HID in the NetHunter app.

---

## Rebuilding via GitHub Actions

Go to **Actions** → **Build Raphael NetHunter Kernel** → **Run workflow**:
- `disable_ksu = true` (keeps Magisk as your root manager without KernelSU-Next conflicts)
- `disable_wext = false` (set `true` only if internal Wi-Fi breaks on your ROM)
