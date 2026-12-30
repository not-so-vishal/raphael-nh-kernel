# Raphael NetHunter Kernel for Android 17 (`4.14.357-openela-Linyx-NH`)

GitHub Actions build workflow and prebuilt releases for a **Kali NetHunter** `4.14.357-openela` kernel for **Xiaomi Redmi K20 Pro / Mi 9T Pro (`raphael` / `raphaelin`)**, built with **KernelSU-Next disabled (`CONFIG_KSU=n`)** so **Magisk** stays your root manager cleanly, and patched for **internal `qcacld-3.0` (`WCN3990`) management-frame injection**.

---

## Tested & Verified Environment

| Component | Verified Version / Value |
|---|---|
| **Device** | Xiaomi Redmi K20 Pro (`raphaelin` / `raphael`, SM8150) |
| **ROM** | `Project_Infinity-X-4.1-raphael-23.10.2026` (Android `17`, API `37`) |
| **Kernel** | `4.14.357-openela-Linyx-NH` (`#1 SMP PREEMPT`, Proton Clang `13.0.0`, LLD `13.0.0`) |
| **Kernel Base** | [`haroldfinthewriter/raphael-nethunter-kernel`](https://github.com/haroldfinthewriter/raphael-nethunter-kernel) (`4.14.357-openela`, `clone3` glibc fixes, `mac80211` injection, `rtl8188eus`, `ath9k_htc`, embedded Wi-Fi firmware, `CONFIG_KSU=n`) |
| **Internal Wi-Fi Injection** | Kali `add-qcacld-3.0-injection-4.14.patch` (`CONFIG_FEATURE_FRAME_INJECTION_SUPPORT=y`, `monitor_sta_vdev_tx_v7`) |
| **Root** | `Magisk v31.1` (`31100`, `Zygisk=1`, `Enforce DenyList=0`) |
| **Root / App Hiding** | `Nohello v0.0.7` (`zygisk_nohello`) + `HMA-OSS Zygisk oss-179` (`hma_oss_zygisk`) *(Vector disabled to avoid ART/Dalvik cache boot hangs)* |
| **NetHunter Chroot** | `Kali NetHunter v1.4.0` (`kali-nethunter-2026.3-generic-arm64-full.zip`) |

### Verified Working on Device
- Boots Android `17` cleanly with **Magisk 31.1** root and Zygisk modules intact
- Internal Wi-Fi (`wlan0` / `qcacld`) up and working (`<BROADCAST,MULTICAST,UP,LOWER_UP>`)
- **Internal `wlan0` monitor mode (`con_mode=4`) + `airodump-ng`:** captures APs & stations cleanly
- **Internal `wlan0` packet injection (`aireplay-ng --test wlan0`):** **`30/30: 100%`** across 4/4 APs (`Injection is working!`, min ping `1.26–1.49 ms`)
- **Internal `AP` mode:** `#{ AP } <= 3`, `#{ managed } <= 2, #{ AP } <= 2` (supports `hostapd` / Clone Hotspot standalone)
- NetHunter kernel options verified in `/proc/config.gz`:
  - `CONFIG_MAC80211=y` (Kali packet injection patch) & `CONFIG_CFG80211_WEXT=y`
  - `CONFIG_ATH9K_HTC=y` (AR9271 / AR7010), `CONFIG_RTL8188EU=y` (aircrack-ng TL-WN722N v2/v3), `CONFIG_RTL8XXXU=y`, `CONFIG_MT7601U=y`
  - `CONFIG_BT_HCIBTUSB=y` (USB Bluetooth adapters)
  - `CONFIG_USB_CONFIGFS_F_HID=y` (USB HID gadget / DuckHunter HID)
  - `CONFIG_DVB_USB_RTL28XXU=y` (RTL-SDR)

---

## Internal Wi-Fi Injection Rules & Limitations

1. **Always set the channel/frequency after enabling `con_mode=4`:**
   ```bash
   su -c 'ip link set wlan0 down && echo 4 > /sys/module/wlan/parameters/con_mode && ip link set wlan0 up'
   # inside Kali chroot:
   iw dev wlan0 set channel 11   # or: iw dev wlan0 set freq 2462
   aireplay-ng --test wlan0
   ```
   *(If no channel/frequency is set, `WMA` drops TX with `zero channel frequency`.)*
2. **Management frames work; Control/Data frames are filtered:**
   - The `qcacld-3.0` patch transmits via Qualcomm's **`WMI mgmt-tx`** path (`hdd_frame_inject` -> `wma_frame_inject`), so **Management frames** (deauth, probes, auth, beacons, handshake capture) work `100%`, while non-management Control/Data frames (`fc_type=0x04`/`0x08`) are dropped by `hdd_process_frame_injection`.
   - For raw Data/Control injection (e.g. legacy WEP ARP-replay), use a supported USB OTG Wi-Fi adapter (`AR9271`, `RTL8188EUS`, `MT7601U`, `RT2800USB`).
3. **One radio (`phy#0`):** `monitor` (`con_mode=4`) cannot run simultaneously alongside `managed` or `AP` (`hostapd`) on the internal radio.

---

## Downloads (Releases)

1. **`raphael-nethunter-*.zip` (Recommended — Universal `AnyKernel3` zip):**
   - Replaces **only** the kernel `Image` inside your current `boot` partition (`split_boot` / `flash_boot`), preserving your own ROM's `dtb` and Magisk ramdisk.
2. **`raphael-nethunter-*-magisk31.1-infinityx4.1-boot.img` (Raw `boot.img`):**
   - Pre-repacked `128 MiB` `boot.img` (`HEADER_VER 2`, `OS_VERSION 17.0.0`) containing `4.14.357-openela-Linyx-NH` (with `qcacld-3.0` management injection) + `Project_Infinity-X-4.1` `dtb` + `Magisk v31.1` ramdisk.
   - Only flash the `.img` directly if you are on **`Project_Infinity-X-4.1-raphael-23.10.2026`** (other ROMs should use the `AnyKernel3` `.zip` instead).

---

## Flashing & Safety Notes

1. **Back up your current working `boot` first:**
   ```bash
   su -c "dd if=/dev/block/bootdevice/by-name/boot of=/sdcard/Download/boot-backup.img"
   ```
2. Flash the `AnyKernel3` `.zip` in recovery (OrangeFox / TWRP), **wipe Dalvik/ART cache** if you use Xposed/ART-hooking modules, and reboot.
3. If anything fails to boot or breaks hardware, boot to recovery → **Install Image** → flash `boot-backup.img` to **Boot**.

---

## Rebuilding via GitHub Actions

Go to **Actions** → **Build Raphael NetHunter Kernel** → **Run workflow**:
- `disable_ksu = true` (keeps Magisk as your root manager without KernelSU-Next conflicts)
- `disable_wext = false` (set `true` only if internal Wi-Fi breaks on your ROM)
- `enable_qcacld_injection = true` (applies `add-qcacld-3.0-injection-4.14.patch` with header symlink/`ccflags-y` fixes)
