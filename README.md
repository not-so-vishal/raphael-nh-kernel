Redmi K20 Pro (raphael) NetHunter Kernel — GitHub Actions Build Guide
=====================================================================

1. Create a new **Public** repository on GitHub (public repos get unlimited free Linux build minutes).
2. Add the file `.github/workflows/build-nethunter-kernel.yml` from this folder into your repo at the exact path:
   `.github/workflows/build-nethunter-kernel.yml`
3. Open your repo on GitHub -> **Actions** tab -> **Build Raphael NetHunter Kernel** -> **Run workflow**.
   - Leave `disable_ksu` = `true` to keep your existing **Magisk 31.1** root without KernelSU-Next conflicts.
   - Leave `disable_wext` = `false` first (if internal Wi-Fi breaks after flashing, rebuild with `disable_wext` = `true`).
4. When the workflow finishes, download the `raphael-nethunter-kernel` artifact `.zip` (extract once if GitHub wraps it in an outer artifact `.zip` so you have `raphael-nethunter-*.zip`).

BEFORE FLASHING (REQUIRED BACKUP):
5. Back up your current working boot image in Termux first:
   su -c "dd if=/dev/block/bootdevice/by-name/boot of=/sdcard/Download/boot-backup.img"
6. Keep `Project_Infinity-X-4.1-raphael-23.10.2026-GAPPS-OFFICIAL.zip` (already in /sdcard/Download) ready in case you need to restore.
7. Reboot to recovery (OrangeFox/TWRP) -> flash `raphael-nethunter-*.zip` -> reboot.
   - If it fails to boot or breaks hardware (this kernel base is from crDroid A16 4.14.357-openela, not Infinity-X A17 source), reboot to recovery and restore `boot-backup.img` to the Boot partition.
