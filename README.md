# Raphael NetHunter Kernel for Android 17 (`4.14.357-openela-Linyx-NH`)

GitHub Actions build workflow, kernel patches, companion Magisk module (`nh_raphael_extras`), and prebuilt releases for a **Kali NetHunter** `4.14.357-openela` kernel for **Xiaomi Redmi K20 Pro / Mi 9T Pro (`raphael` / `raphaelin`)** running Android 17, built with **KernelSU-Next disabled (`CONFIG_KSU=n`)** so **Magisk** remains your root manager cleanly.

---

## Tested & Verified Environment

| Component | Verified Version / Value |
|---|---|
| **Device** | Xiaomi Redmi K20 Pro (`raphaelin` / `raphael`, SM8150) |
| **ROM** | `Project_Infinity-X-4.1-raphael-23.10.2026` (Android `17`, API `37`) |
| **Kernel** | `4.14.357-openela-Linyx-NH` (`#1 SMP PREEMPT Thu Dec 31 03:39:14 UTC 2026`, Proton Clang `13.0.0`, LLD `13.0.0`) |
| **Kernel Base** | [`haroldfinthewriter/raphael-nethunter-kernel`](https://github.com/haroldfinthewriter/raphael-nethunter-kernel) (`4.14.357-openela`, `clone3` glibc fixes, `mac80211` injection, `rtl8188eus`, `ath9k_htc`, embedded Wi-Fi firmware, `CONFIG_KSU=n`) |
| **Internal Wi-Fi Injection** | Kali `add-qcacld-3.0-injection-4.14.patch` (`CONFIG_FEATURE_FRAME_INJECTION_SUPPORT=y`) + `airmon-ng`/`wifite` auto-Wi-Fi wrappers |
| **Internal Bluetooth (WCN3990)** | `0001-bt-wcn3990-internal-bt.patch` (`hci_qca`/`btqca` Cherokee WCN3990 `soc=0x40010224 rom=0x1001` at `3200000` baud over `/dev/ttyHS0`) |
| **Root & Hiding Stack** | `Magisk v31.1` (`31100`, `Zygisk=1`, `Enforce DenyList=0`) + `Nohello v0.0.7` (`zygisk_nohello`) + `HMA-OSS Zygisk oss-179` *(Vector disabled to avoid ART/Dalvik cache boot hangs)* |
| **NetHunter Chroot & Extras** | `Kali NetHunter v1.4.0` (`kali-nethunter-2026.3-generic-arm64-full.zip`) + **`nh-raphael-extras-v1.0.zip`** |

---

## Verified Working on Device

- **Clean Android 17 Boot:** Boots smoothly with Magisk 31.1, Zygisk, Nohello, HMA-OSS, and async `nh_raphael_extras` (`service.sh`) with no pstore panics or boot hangs.
- **Internal WCN3990 Bluetooth (`hci0` over `/dev/ttyHS0`) in Kali chroot:**
  - `nh-bt-start.sh` stops Android BT cleanly, powers up WCN3990 via `2400`/`115200` -> `3200000` baud, downloads `qca/crbtfw21.tlv` (`229,812` bytes) and `qca/crnv21.bin` (`4,710` bytes), completes `HCI_RESET` (`QCA setup on UART is completed`), and brings up `hci0` (`powered br/edr le`, selftest `5/5`, BlueZ running).
  - `nh-bt-scan.sh` verified live (discovered 12 BLE devices + Classic BT devices).
  - `nh-bt-stop.sh` releases `/dev/ttyHS0` and restores Android Bluetooth (`State: ON`) in ~3s.
- **Internal Wi-Fi Monitor Mode, Channel Reporting & Management Injection (`qcacld-3.0` / `icnss`):**
  - `airmon-ng start wlan0` wrapper (`nhbt-airmon-ng.sh`) automatically switches Android Wi-Fi off first (preventing `WifiNative Failure` bugreports), enables `con_mode=4`, and restores Android Wi-Fi automatically on `airmon-ng stop wlan0`.
  - `iw dev wlan0 info` reports monitor frequency & channel cleanly (e.g. `channel 1 (2412 MHz)` after `iw dev wlan0 set channel 1`).
  - `aireplay-ng --test wlan0` verified live: `Injection is working!` (`30/30: 100%` against multiple nearby APs, min ping `1.29–1.56 ms`).
  - Supports internal `AP` mode (`hostapd` / Clone Hotspot standalone).
- **Safe USB Arsenal HID (`usbarsenal` v5 via secondary gadget `g2`):**
  - Creates `/dev/hidg0` (keyboard) and `/dev/hidg1` (mouse) with `0666` permissions on `g2` (`a600000.dwc3`) without panicking `g1`, and restores stock ADB/MTP (`g1`) cleanly on `reset`.
  - Includes Python 3 fixes for `keyseed.py`, `hid-all.py`, and `filetohid.py` + `/system/bin/hid-keyboard`.
- **Extra Kernel Subsystems (verified `=y` in `/proc/config.gz`):**
  - **CARsenal (CAN bus):** `CONFIG_CAN`, `CONFIG_CAN_RAW`, `CONFIG_CAN_BCM`, `CONFIG_CAN_GW`, `CONFIG_CAN_VCAN`, `CONFIG_CAN_SLCAN`, USB CAN adapters (`gs_usb`, `peak_usb`, `8dev`, `kvaser`, `ems`, `esd_usb2`, `mcba`).
  - **USB / Gadget / HID / Storage:** `CONFIG_USB_CONFIGFS_F_HID`, `CONFIG_USB_CONFIGFS_RNDIS`, `CONFIG_USB_CONFIGFS_SERIAL`, `CONFIG_USB_CONFIGFS_ACM`, `CONFIG_USB_CONFIGFS_ECM`, `CONFIG_USB_UAS`, `CONFIG_USB_SERIAL_*`, extra `CONFIG_HID_*` drivers.
  - **SDR & External USB Wi-Fi / BT:** `CONFIG_MEDIA_SDR_SUPPORT`, `CONFIG_USB_AIRSPY`, `CONFIG_USB_HACKRF`, `CONFIG_DVB_USB_RTL28XXU`, `CONFIG_ATH9K_HTC`, `CONFIG_RTL8188EU`, `CONFIG_RTL8XXXU`, `CONFIG_RTL8192CU`, `CONFIG_MT7601U`, `CONFIG_BRCMFMAC_USB`, `CONFIG_BT_HCIBTUSB`.
  - **Filesystems, Containers & IPC:** `CONFIG_SQUASHFS`, `CONFIG_CIFS`, `CONFIG_NFS_FS`, `CONFIG_BINFMT_MISC`, `CONFIG_POSIX_MQUEUE`, `CONFIG_USER_NS`, `CONFIG_PID_NS`.

---

## Usage Notes

### 1. Internal WCN3990 Bluetooth (Kali Chroot)
Run as root (`nh-bt-start.sh` / `nh-bt-stop.sh` are deployed to `/data/local/tmp/` and `/sdcard/Download/` by `nh_raphael_extras`):
```bash
su -c 'sh /data/local/tmp/nh-bt-start.sh'   # Switches from Android BT to Kali hci0
su -c 'sh /data/local/tmp/nh-bt-scan.sh 5'  # Test BLE + Classic scan
su -c 'sh /data/local/tmp/nh-bt-stop.sh'    # Restores normal Android Bluetooth
```

### 2. Internal Wi-Fi Monitor & Injection Rules
- Inside Kali chroot with `nh_raphael_extras` active, `airmon-ng` and `wifite` automatically toggle Android Wi-Fi off on `start` and back on when stopped:
  ```bash
  airmon-ng start wlan0
  iw dev wlan0 set channel 1
  aireplay-ng --test wlan0
  airmon-ng stop wlan0
  ```
- **Management frames vs Control/Data frames:** Qualcomm `WMI mgmt-tx` injects Management frames cleanly (deauth, probes, auth, beacons, handshake capture), while raw non-management Control/Data frames are dropped by `qcacld-3.0`. Use a USB OTG Wi-Fi adapter (`AR9271`, `RTL8188EUS`, `MT7601U`, etc.) if you need Data-frame injection or simultaneous `managed` + `monitor`.

### 3. Safe USB HID
- Do **not** use stock `usbarsenal` raw function removal on `g1` (which triggers UDC unbind panics on `a600000.dwc3`). `nh_raphael_extras` automatically installs `usbarsenal v5` using gadget `g2`:
  ```bash
  su -c '/data/data/com.offsec.nethunter/scripts/usbarsenal hid'
  su -c '/data/data/com.offsec.nethunter/scripts/usbarsenal reset'
  ```

---

## Downloads (Releases)

1. **`raphael-nethunter-*.zip` (Recommended — Universal `AnyKernel3` zip):**
   - Replaces **only** the kernel `Image` inside your current `boot` partition (`split_boot` / `flash_boot`), preserving your own ROM's `dtb` and Magisk ramdisk.
2. **`nh-raphael-extras-v1.0.zip` (Companion Magisk Module):**
   - Flash in Magisk Manager -> Modules to get internal WCN3990 BT helpers, `airmon-ng`/`wifite` auto-Wi-Fi wrappers, Safe USB HID (`g2`), Python 3 HID fixes, and `/system/bin/hid-keyboard`.
3. **`raphael-nethunter-*-magisk31.1-infinityx4.1-boot.img` (Raw `boot.img`):**
   - Pre-repacked `128 MiB` `boot.img` (`HEADER_VER 2`, `OS_VERSION 17.0.0`) containing `4.14.357-openela-Linyx-NH` + `Project_Infinity-X-4.1` `dtb` + `Magisk v31.1` ramdisk. Only flash directly if you are on **`Project_Infinity-X-4.1-raphael-23.10.2026`** (other ROMs should use the `AnyKernel3` `.zip`).

---

## Flashing & Safety Notes

1. **Back up your working `boot` first:**
   ```bash
   su -c "dd if=/dev/block/bootdevice/by-name/boot of=/sdcard/Download/boot-backup.img"
   ```
2. Flash the `AnyKernel3` `.zip` in recovery (OrangeFox / TWRP) — wipe Dalvik/ART cache if you use Xposed/Zygisk ART hooks — and flash `nh-raphael-extras-v1.0.zip` in Magisk.
3. If anything fails to boot or breaks hardware, boot to recovery -> **Install Image** -> flash `boot-backup.img` to **Boot**.

---

## Rebuilding via GitHub Actions

Go to **Actions** -> **Build Raphael NetHunter Kernel** -> **Run workflow**:
- `disable_ksu = true` (keeps Magisk cleanly without KernelSU-Next conflicts)
- `disable_wext = false` (set `true` only if internal Wi-Fi breaks on your ROM)
- `enable_qcacld_injection = true` (applies `add-qcacld-3.0-injection-4.14.patch`)
- `enable_internal_bt_extras = true` (applies WCN3990 BT patch `0001`, Clang varargs patch `0002`, and `configs/raphael-nh-extras.config`)
