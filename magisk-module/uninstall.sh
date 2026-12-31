#!/system/bin/sh
CH=/data/local/nhsystem/kali-arm64
UA=/data/data/com.offsec.nethunter/scripts/usbarsenal

for f in /sdcard/nh_files/modules/keyseed.py /sdcard/nh_files/modules/filetohid.py $CH/usr/bin/hid-all.py; do
  [ -f "$f.orig" ] && mv -f "$f.orig" "$f"
done
[ -f /data/local/tmp/usbarsenal.orig ] && mv -f /data/local/tmp/usbarsenal.orig "$UA"

rm -f $CH/usr/local/sbin/airmon-ng $CH/usr/local/sbin/wifite
rm -rf $CH/usr/local/lib/nh-internal-bt $CH/etc/nh_internal_bt $CH/run/nh_internal_bt
rm -f /data/local/tmp/nh-bt-* /data/local/tmp/nh-wifi-auto.sh
rm -f /sdcard/Download/bt-dos.sh /sdcard/Download/nh-bt-state.sh
mountpoint -q /vendor/firmware && umount /vendor/firmware 2>/dev/null
rm -rf /data/local/tmp/nhfw-overlay
