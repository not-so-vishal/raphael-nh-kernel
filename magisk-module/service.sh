#!/system/bin/sh
# service.sh (raphael): idempotent boot setup for NetHunter Raphael Extras
# Built-in qcacld-3.0 is compiled into kernel Image, so no wlan.ko swapping is needed.
MODDIR=${0%/*}
LOG=/data/local/tmp/nh-bt-boot.log

(
echo "$(date) === nh_raphael_extras service.sh start ===" >> $LOG

N=0
while [ $N -lt 90 ]; do
  [ "$(getprop sys.boot_completed)" = "1" ] && break
  sleep 2; N=$((N+1))
done
sleep 10

M=0
while [ $M -lt 40 ]; do
  ls /sdcard/Download > /dev/null 2>&1 && break
  sleep 3; M=$((M+1))
done
[ -f /data/local/tmp/nh-bt-OFF ] && echo "disabled by flag" >> $LOG && exit 0

# ============ 1. helpers & launchers ============
cp $MODDIR/bt-dos.sh /sdcard/Download/ 2>/dev/null
cp $MODDIR/nh-bt-state.sh /sdcard/Download/ 2>/dev/null
cp $MODDIR/nh-bt-start.sh /data/local/tmp/ 2>/dev/null
cp $MODDIR/nh-bt-stop.sh /data/local/tmp/ 2>/dev/null
cp $MODDIR/nh-bt-scan.sh /data/local/tmp/ 2>/dev/null
cp $MODDIR/nh-bt-auto.sh /data/local/tmp/ 2>/dev/null
cp $MODDIR/nh-wifi-auto.sh /data/local/tmp/ 2>/dev/null
chmod 755 /data/local/tmp/nh-bt-*.sh /data/local/tmp/nh-wifi-auto.sh 2>/dev/null
echo "helpers deployed" >> $LOG

# ============ 2. safe usbarsenal (HID via g2 without panicking g1) ============
UA=/data/data/com.offsec.nethunter/scripts/usbarsenal
if [ -d /data/data/com.offsec.nethunter/scripts ] && [ -f $MODDIR/usbarsenal-safe.sh ]; then
  WANT=$(sed -n 's/^# SAFE usbarsenal \(v[0-9]*\).*/\1/p' $MODDIR/usbarsenal-safe.sh)
  HAVE=$(head -3 $UA 2>/dev/null | sed -n 's/^# SAFE usbarsenal \(v[0-9]*\).*/\1/p')
  if [ -z "$HAVE" ]; then
    [ -f /data/local/tmp/usbarsenal.orig ] || cp $UA /data/local/tmp/usbarsenal.orig 2>/dev/null
  fi
  if [ "$HAVE" != "$WANT" ]; then
    cp $MODDIR/usbarsenal-safe.sh $UA
    chown $(stat -c '%u:%g' /data/data/com.offsec.nethunter/scripts/bootkali 2>/dev/null) $UA 2>/dev/null
    chmod 755 $UA
    echo "usbarsenal replaced with SAFE version $WANT (was ${HAVE:-the original})" >> $LOG
  fi
fi

# ============ 2b. Python3 HID fixes ============
fix_hid() {
  [ -f "$2" ] && [ -f "$1" ] || return 0
  if ! grep -q "$3" "$1"; then
    [ -f "$1.orig" ] || cp "$1" "$1.orig"
    cp "$2" "$1"
    [ -x "$1.orig" ] && chmod 755 "$1"
    echo "hid: fixed copy installed: $1" >> $LOG
  fi
}
fix_hid /sdcard/nh_files/modules/keyseed.py $MODDIR/keyseed.py "underscore needs the shift key"
fix_hid /data/local/nhsystem/kali-arm64/usr/bin/hid-all.py $MODDIR/hid-all.py "for byte in f.read()"

FTH=/sdcard/nh_files/modules/filetohid.py
if [ -f "$FTH" ] && [ ! -x /system/xbin/hid-keyboard ] && grep -q "/system/xbin/hid-keyboard" "$FTH"; then
  [ -f "$FTH.orig" ] || cp "$FTH" "$FTH.orig"
  sed -i 's|/system/xbin/hid-keyboard|hid-keyboard|g; s|/system/xbin/dos2unixdos2unix|dos2unix|g' "$FTH"
  echo "hid: updated filetohid.py hid-keyboard path" >> $LOG
fi

# ============ 2c. Safe bootkali_init (/dev & /dev/binderfs private propagation) ============
BKI=/data/data/com.offsec.nethunter/scripts/bootkali_init
if [ -f "$BKI" ] && ! grep -q "make-rprivate" "$BKI"; then
  [ -f "$BKI.orig" ] || cp "$BKI" "$BKI.orig"
  sed -i \
    -e 's#\$BUSYBOX mount -o bind /dev "\$MNT/dev" && bklog "\[\+\] mounted /dev"#{ $BUSYBOX mountpoint -q "$MNT/dev" || { $BUSYBOX mount -o bind /dev "$MNT/dev" \&\& bklog "[+] mounted /dev"; }; $BUSYBOX mount --make-rprivate "$MNT/dev" 2>/dev/null; }#' \
    -e 's#\$BUSYBOX mount -t devpts devpts "\$MNT/dev/pts" && bklog "\[\+\] mounted /dev/pts"#$BUSYBOX mountpoint -q "$MNT/dev/pts" || { $BUSYBOX mount -t devpts devpts "$MNT/dev/pts" \&\& bklog "[+] mounted /dev/pts"; }#' \
    -e 's#\$BUSYBOX mount -o rw,nosuid,nodev,mode=1777 -t tmpfs tmpfs "\$MNT/dev/shm" && bklog "\[\+\] mounted /dev/shm"#$BUSYBOX mountpoint -q "$MNT/dev/shm" || { $BUSYBOX mount -o rw,nosuid,nodev,mode=1777 -t tmpfs tmpfs "$MNT/dev/shm" \&\& bklog "[+] mounted /dev/shm"; }#' \
    -e 's#\$BUSYBOX mount -t proc proc "\$MNT/proc" && bklog "\[\+\] mounted /proc"#$BUSYBOX mountpoint -q "$MNT/proc" || { $BUSYBOX mount -t proc proc "$MNT/proc" \&\& bklog "[+] mounted /proc"; }#' \
    -e 's#\$BUSYBOX mount -t sysfs sys "\$MNT/sys" && bklog "\[\+\] mounted /sys"#$BUSYBOX mountpoint -q "$MNT/sys" || { $BUSYBOX mount -t sysfs sys "$MNT/sys" \&\& bklog "[+] mounted /sys"; }#' \
    -e 's#\$BUSYBOX mount -o bind /system "\$MNT/system" && bklog "\[\+\] mounted /system"#$BUSYBOX mountpoint -q "$MNT/system" || { $BUSYBOX mount -o bind /system "$MNT/system" \&\& bklog "[+] mounted /system"; }#' \
    -e 's#\$BUSYBOX mount -r -o bind /dev/binderfs "\$MNT/dev/binderfs" && bklog "\[\+\] mounted /dev/binderfs"#{ $BUSYBOX mount --make-rprivate "$MNT/dev" 2>/dev/null; $BUSYBOX mountpoint -q "$MNT/dev/binderfs" || { $BUSYBOX mount -r -o bind /dev/binderfs "$MNT/dev/binderfs" \&\& bklog "[+] mounted /dev/binderfs"; }; $BUSYBOX mount --make-rprivate "$MNT/dev/binderfs" 2>/dev/null; }#' \
    "$BKI"
  echo "bootkali_init: added --make-rprivate guards for /dev and /dev/binderfs" >> $LOG
fi

# ============ 3. NetHunter Custom Commands (only if DB already initialized) ============
DB=/data/data/com.offsec.nethunter/databases/CustomCommandsFragment
SQLITE=/data/data/com.offsec.nethunter/scripts/bin/sqlite3
[ -x "$SQLITE" ] || SQLITE=$(command -v sqlite3 2>/dev/null)
if [ -s "$DB" ] && [ -n "$SQLITE" ]; then
  DB_OWNER=$(stat -c '%u:%g' "$DB" 2>/dev/null)
  UPSERT() {
    OLD="$1"; LBL="$2"; CMD="$3"; ENV="$4"
    OLD_SQL=$(printf '%s' "$OLD" | sed "s/'/''/g")
    LBL_SQL=$(printf '%s' "$LBL" | sed "s/'/''/g")
    CMD_SQL=$(printf '%s' "$CMD" | sed "s/'/''/g")
    if [ -n "$OLD" ] && "$SQLITE" "$DB" "SELECT 1 FROM CustomCommandsFragment WHERE CommandLabel='$OLD_SQL';" 2>/dev/null | grep -q 1; then
      if [ "$OLD" = "$LBL" ] && "$SQLITE" "$DB" "SELECT 1 FROM CustomCommandsFragment WHERE CommandLabel='$LBL_SQL' AND Command='$CMD_SQL' AND RuntimeEnv='$ENV';" 2>/dev/null | grep -q 1; then
        return
      fi
      "$SQLITE" "$DB" "UPDATE CustomCommandsFragment SET CommandLabel='$LBL_SQL', Command='$CMD_SQL', RuntimeEnv='$ENV', ExecutionMode='interactive', RunOnBoot=0 WHERE CommandLabel='$OLD_SQL';"
      echo "button updated: $LBL" >> $LOG
      return
    fi
    if "$SQLITE" "$DB" "SELECT 1 FROM CustomCommandsFragment WHERE CommandLabel='$LBL_SQL';" 2>/dev/null | grep -q 1; then
      if ! "$SQLITE" "$DB" "SELECT 1 FROM CustomCommandsFragment WHERE CommandLabel='$LBL_SQL' AND Command='$CMD_SQL' AND RuntimeEnv='$ENV';" 2>/dev/null | grep -q 1; then
        "$SQLITE" "$DB" "UPDATE CustomCommandsFragment SET Command='$CMD_SQL', RuntimeEnv='$ENV', ExecutionMode='interactive', RunOnBoot=0 WHERE CommandLabel='$LBL_SQL';"
        echo "button updated: $LBL" >> $LOG
      fi
      return
    fi
    "$SQLITE" "$DB" "INSERT INTO CustomCommandsFragment (id, CommandLabel, Command, RuntimeEnv, ExecutionMode, RunOnBoot) VALUES ((SELECT COALESCE(MAX(id),0)+1 FROM CustomCommandsFragment), '$LBL_SQL', '$CMD_SQL', '$ENV', 'interactive', 0);"
    echo "button added: $LBL" >> $LOG
  }
  # Replace rough stock Wi-Fi commands with auto-restoring raphael wrappers
  UPSERT "Start wlan0 in monitor mode" "WiFi: Start Monitor (wlan0)" \
    'echo -ne "\033]0;WiFi Monitor ON\007" && clear && airmon-ng start wlan0 && iw dev wlan0 info; echo; read -p "Press Enter to close..." _' kali
  UPSERT "Stop wlan0 monitor mode" "WiFi: Stop Monitor (Restore WiFi)" \
    'echo -ne "\033]0;WiFi Monitor OFF\007" && clear && airmon-ng stop wlan0; sleep 2 && exit' kali
  UPSERT "Launch Wifite" "WiFi: Launch Wifite" \
    'echo -ne "\033]0;Wifite\007" && clear && wifite -i wlan0; echo; read -p "Press Enter to close..." _' kali

  # Additional Wi-Fi commands
  UPSERT "" "WiFi: Status & Channel" \
    'echo -ne "\033]0;WiFi Status\007" && clear && iw dev wlan0 info 2>&1; echo "con_mode=$(cat /sys/module/wlan/parameters/con_mode 2>/dev/null)"; echo "auto-toggle=$([ "$(cat /etc/nh_internal_bt/wifi-auto 2>/dev/null)" = 0 ] && echo off || echo on)"; echo; read -p "Press Enter to close..." _' kali
  UPSERT "" "WiFi: Set Channel (wlan0)" \
    'echo -ne "\033]0;WiFi Set Channel\007" && clear && printf "Enter channel (1-14 / 36-165): "; read C && [ -n "$C" ] && iw dev wlan0 set channel "$C" && iw dev wlan0 info; echo; read -p "Press Enter to close..." _' kali
  UPSERT "" "WiFi: Quick Airodump Scan (wlan0)" \
    'echo -ne "\033]0;Airodump wlan0\007" && clear && trap '\''airmon-ng stop wlan0 >/dev/null 2>&1'\'' EXIT INT TERM && airmon-ng start wlan0 && airodump-ng wlan0' kali
  UPSERT "" "WiFi: Injection Test (wlan0)" \
    'echo -ne "\033]0;WiFi Injection Test\007" && clear && trap '\''airmon-ng stop wlan0 >/dev/null 2>&1'\'' EXIT INT TERM && airmon-ng start wlan0 && printf "Channel (default 1): "; read C && iw dev wlan0 set channel "${C:-1}" && aireplay-ng --test wlan0; echo; read -p "Press Enter to restore Wi-Fi..." _' kali
  UPSERT "WiFi auto (on/off)" "WiFi: Auto-toggle (on/off)" \
    'sh /data/local/tmp/nh-wifi-auto.sh && sleep 3 && exit' android

  # Bluetooth (WCN3990) commands
  UPSERT "BT: Start Internal" "BT: On (Start Internal hci0)" \
    'echo -ne "\033]0;BT On\007" && clear && bt-on; echo; read -p "Press Enter to close..." _' kali
  UPSERT "BT: Stop (restore Android BT)" "BT: Off (Restore Android BT)" \
    'echo -ne "\033]0;BT Off\007" && clear && bt-off; sleep 2 && exit' kali
  UPSERT "" "BT: Scan Devices" \
    'echo -ne "\033]0;BT Scan\007" && clear && bt-scan 8; echo; read -p "Press Enter to close..." _' kali
  UPSERT "" "BT: Status" \
    'echo -ne "\033]0;BT Status\007" && clear && bt-status; echo; read -p "Press Enter to close..." _' kali
  UPSERT "" "BT: DoS Flood (input MAC)" \
    'echo -ne "\033]0;BT DoS\007" && clear && printf "Enter target MAC: "; read M && [ -n "$M" ] && sh /usr/local/lib/nh-internal-bt/bt-dos.sh "$M"; echo; read -p "Press Enter to close..." _' kali
  UPSERT "" "BT: Auto-start (on/off)" \
    'echo -ne "\033]0;BT Auto-start\007" && clear && bt-auto && sleep 3 && exit' kali

  [ -n "$DB_OWNER" ] && chown "$DB_OWNER" "$DB" "${DB}-journal" 2>/dev/null || true
fi

# ============ 4. Kali chroot wrappers (airmon-ng, wifite, BT lazy wrappers, bt-*, KeX) ============
CH=/data/local/nhsystem/kali-arm64
LIB=usr/local/lib/nh-internal-bt
if [ -d $CH/usr/bin ]; then
  [ -e $CH/storage/emulated/0 ] || { mkdir -p $CH/storage/emulated && ln -s /sdcard $CH/storage/emulated/0 && echo "chroot: linked /storage/emulated/0 -> /sdcard" >> $LOG; }
  mkdir -p $CH/usr/local/sbin $CH/usr/local/bin $CH/$LIB
  if [ -f $MODDIR/nhbt-airmon-ng.sh ]; then
    cp $MODDIR/nhbt-airmon-ng.sh $CH/usr/local/sbin/airmon-ng && chmod 755 $CH/usr/local/sbin/airmon-ng
    echo "airmon-ng wrapper installed" >> $LOG
  fi
  if [ -f $MODDIR/nhbt-wifite.sh ]; then
    cp $MODDIR/nhbt-wifite.sh $CH/usr/local/sbin/wifite && chmod 755 $CH/usr/local/sbin/wifite
    echo "wifite wrapper installed" >> $LOG
  fi
  for f in nh-bt-attach.py nhbt-up.sh nh-bt-state.sh nh-bt-scan-inner.sh nh-bt-ka.sh nhbt-wrap.sh nh-bt-cmd.sh bt-dos.sh; do
    if [ -f $MODDIR/$f ]; then cp $MODDIR/$f $CH/$LIB/$f && chmod 755 $CH/$LIB/$f; fi
  done
  if [ -x $CH/$LIB/nhbt-wrap.sh ]; then
    BT_WRAPPED=0
    for t in bluetoothctl btmgmt hciconfig hcitool l2ping l2test sdptool rfcomm spooftooph bluelog bt-adapter bt-device; do
      if [ -x $CH/usr/bin/$t ] || [ -x $CH/usr/sbin/$t ]; then
        ln -sf /$LIB/nhbt-wrap.sh $CH/usr/local/sbin/$t
        BT_WRAPPED=$((BT_WRAPPED + 1))
      fi
    done
    echo "bt lazy wrappers installed: $BT_WRAPPED" >> $LOG
  fi
  if [ -x $CH/$LIB/nh-bt-cmd.sh ]; then
    for c in bt-on bt-off bt-scan bt-status bt-auto; do
      ln -sf /$LIB/nh-bt-cmd.sh $CH/usr/local/bin/$c
    done
    echo "bt convenience commands installed" >> $LOG
  fi
  if [ -f $MODDIR/nhbt-kex-setup.sh ] && [ ! -f $MODDIR/.kex_prepared ]; then
    chroot $CH /bin/sh < $MODDIR/nhbt-kex-setup.sh >> $LOG 2>&1 && touch $MODDIR/.kex_prepared && echo "kex: chroot prepared" >> $LOG
  fi
fi

echo "$(date) === nh_raphael_extras service.sh done ===" >> $LOG
) >/dev/null 2>&1 &
