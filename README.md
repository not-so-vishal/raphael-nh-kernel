# RockzzZ v1 — Redmi K20 Pro (`raphael`) NetHunter Kernel (Android 17)

**RockzzZ v1** (`4.14.357-openela-RockzzZ-v1`) is a Kali NetHunter kernel & companion Magisk module for **Xiaomi Redmi K20 Pro / Mi 9T Pro (`raphael` / `raphaelin`)** on **Android 17** (and compatible custom ROMs) with **internal Wi-Fi monitor mode**, **internal Wi-Fi packet injection**, **internal Bluetooth (`hci0` / BT scanning & injection + lazy auto-start)**, **Safe USB HID**, **CARsenal (CAN bus)**, and **Magisk** compatibility (`CONFIG_KSU=n`).

---

## Key Features

- **Internal Wi-Fi Monitor Mode & Packet Injection (`qcacld-3.0` / `WCN3990`):**
  - `con_mode=4` monitor mode with live channel reporting (`iw dev wlan0 info`) and `100%` management-frame injection (`aireplay-ng`, `airodump-ng`, `wifite`, `mdk4`, `hcxdumptool`) plus AP/hotspot support.
  - Includes `airmon-ng` and `wifite` wrappers that automatically disable Android Wi-Fi on start and re-enable it on stop.
- **Internal Bluetooth (`WCN3990` `/dev/ttyHS0` -> `hci0`):**
  - Full Kali BlueZ `hci0` handoff (`powered`, BR/EDR + LE, scanning, L2CAP/BLE/HID/injection tools), lazy auto-start wrappers in `/usr/local/sbin/` (`bluetoothctl`, `btmgmt`, `hciconfig`, `hcitool`, `l2ping`, `spooftooph`, ...), `bt-on`/`bt-off`/`bt-scan`/`bt-status`/`bt-auto` commands in Kali & Android shell, and clean restore back to Android Bluetooth.
- **Safe USB Arsenal HID (`/dev/hidg0`, `/dev/hidg1`):**
  - Exposes HID keyboard & mouse via secondary gadget `g2` (`a600000.dwc3`) without triggering UDC unbind panics on `g1`, with Python 3 fixes and `/system/bin/hid-keyboard`.
- **CARsenal, SDR, Containers & External Adapters:**
  - `CONFIG_CAN*` / `vcan` / `slcan` / USB-CAN, `CONFIG_MEDIA_SDR_SUPPORT` (RTL-SDR, HackRF, Airspy), external USB Wi-Fi (`AR9271`, `RTL8188EUS`, `RTL8XXXU`, `MT7601U`) & USB BT (`btusb`), `SquashFS`, `CIFS`, `NFS`, `binfmt_misc`, namespaces, and `CONFIG_KSU=n`.

---

## Downloads & Installation

Get the files from [**Latest Releases**](https://github.com/not-so-vishal/raphael-nh-kernel/releases/latest):

1. **`raphael-nethunter-*.zip`** *(Recommended)* — Universal AnyKernel3 zip; replaces only the kernel `Image`, preserving your ROM `dtb` and Magisk ramdisk.
2. **`nh-raphael-extras-v1.0.zip`** — Companion Magisk module (internal WCN3990 BT scripts, auto-Wi-Fi `airmon-ng`/`wifite` wrappers, Safe USB HID `g2`, `/system/bin/hid-keyboard`).
3. **`raphael-nethunter-*-boot.img`** — Prebuilt `boot.img` only for `Project_Infinity-X-4.1` (Android 17) + `Magisk v31.1`.

### Quick Install
1. Back up your working boot image first (`dd if=/dev/block/bootdevice/by-name/boot of=/sdcard/Download/boot-backup.img`).
2. Flash `raphael-nethunter-*.zip` in recovery (wipe Dalvik/ART cache if using Zygisk ART hooks).
3. Install `nh-raphael-extras-v1.0.zip` in Magisk Manager -> Modules and reboot.

---

## Quick Usage

```bash
# Internal Bluetooth (Kali hci0 <-> Android BT; lazy auto-start wrappers also activate hci0 on first tool use)
bt-on          # or: su -c bt-on / su -c "sh /data/local/tmp/nh-bt-start.sh"
bt-scan 5      # auto-starts hci0 if off; scans BLE + Classic
bt-status      # read-only status (never auto-starts)
bt-auto off    # optional: disable lazy auto-start (e.g. for USB BT adapters)
bt-off         # restores Android Bluetooth (State: ON)

# Internal Wi-Fi Monitor & Packet Injection (inside Kali chroot; auto-toggles Android Wi-Fi)
airmon-ng start wlan0
iw dev wlan0 set channel 1
aireplay-ng --test wlan0
airmon-ng stop wlan0

# Safe USB HID (/dev/hidg0, /dev/hidg1)
su -c "/data/data/com.offsec.nethunter/scripts/usbarsenal hid"
su -c "/data/data/com.offsec.nethunter/scripts/usbarsenal reset"
```

> **Note:** On internal `qcacld-3.0`, Management frames (deauth, probe, beacon, handshake capture) inject via `WMI mgmt-tx`; raw Data/Control injection or simultaneous `managed` + `monitor` requires a supported OTG USB Wi-Fi adapter.

---

## Tested Environment

| Component | Version / Configuration |
|---|---|
| Device | Xiaomi Redmi K20 Pro (`raphaelin` / `raphael`, SM8150) |
| ROM | `Project_Infinity-X-4.1-raphael-23.10.2026` (Android 17, API 37) |
| Kernel | `4.14.357-openela-RockzzZ-v1` (Proton Clang `13.0.0`, `CONFIG_KSU=n`) |
| Root Stack | `Magisk v31.1` (`Zygisk=1`), `Nohello v0.0.7`, `HMA-OSS oss-179` |
| NetHunter Chroot | `Kali NetHunter v1.4.0` (`2026.3` arm64-full) |

> **Development & Verification Note:** AI tools were used to assist with kernel debugging, patch adaptation, Magisk module scripting, and documentation in this project. Every kernel build, wrapper, and hardware feature (internal WCN3990 Bluetooth, internal Wi-Fi monitor/management injection, Safe USB HID `g2`, CARsenal/SDR subsystems, and Magisk/Zygisk stability) was self-tested live on a real `raphaelin` device and verified 100% working.

---

## Screenshots

| Kernel (`About Phone`) | NetHunter Home & Safe HID (`g2`) |
| :---: | :---: |
| ![RockzzZ v1 About Phone](docs/screenshots/01-about-kernel.png) | ![NetHunter Home and HID](docs/screenshots/02-nethunter-home-hid.png) |

| Internal Wi-Fi Monitor & Injection | Internal WCN3990 BT (`bt-scan` + `bt-off`) |
| :---: | :---: |
| ![Internal Wi-Fi Injection](docs/screenshots/03-wifi-monitor-injection.png) | ![Internal Bluetooth Scan and Restore](docs/screenshots/04-bluetooth-scan-restore.png) |

---

## References & Credits

- **[haroldfinthewriter/raphael-nethunter-kernel](https://github.com/haroldfinthewriter/raphael-nethunter-kernel)** — `4.14.357-openela` Redmi K20 Pro NetHunter kernel base (`clone3`, `mac80211` injection, external Wi-Fi drivers, build system).
- **[Hotelk52339/nethunter_kernel_google_redbull](https://github.com/Hotelk52339/nethunter_kernel_google_redbull)** — Inspiration and reference implementation for internal `hci_qca` Bluetooth bring-up, `airmon-ng`/`wifite` auto-Wi-Fi wrappers, Safe USB HID (`g2`), Python 3 HID fixes, and NetHunter subsystem configs (adapted here for `SM8150` / `WCN3990` / `msm_geni_serial`).
- **[Kali Linux NetHunter](https://gitlab.com/kalilinux/nethunter/build-scripts/kali-nethunter-kernel)** — `add-qcacld-3.0-injection-4.14.patch` (`qcacld-3.0` monitor & management-frame injection) and Kali arm64 NetHunter chroot / tools.
- **[kdrag0n/proton-clang](https://github.com/kdrag0n/proton-clang)** — Clang 13 toolchain used for GitHub Actions builds.
- **[osm0sis/AnyKernel3](https://github.com/osm0sis/AnyKernel3)** — Universal flashable kernel packaging (`AnyKernel3`).
- **Qualcomm / Linux `btqca` & `hci_qca` maintainers** (Ben Young Tae Kim & upstream WCN3990 contributors) — Base QCA UART/TLV firmware loading architecture.
- **Root & Android ecosystem maintainers** — Magisk (`topjohnwu`), Nohello, HMA-OSS, and Project Infinity-X (`raphael`).
