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

# ============ 3. NetHunter Custom Commands (only if DB already initialized) ============
DB=/data/data/com.offsec.nethunter/databases/CustomCommandsFragment
SQLITE=/data/data/com.offsec.nethunter/scripts/bin/sqlite3
[ -x "$SQLITE" ] || SQLITE=$(command -v sqlite3 2>/dev/null)
if [ -s "$DB" ] && [ -n "$SQLITE" ]; then
  ADD() {
    "$SQLITE" "$DB" "SELECT 1 FROM CustomCommandsFragment WHERE CommandLabel='$1';" 2>/dev/null | grep -q 1 && return
    "$SQLITE" "$DB" "INSERT INTO CustomCommandsFragment (id, CommandLabel, Command, RuntimeEnv, ExecutionMode, RunOnBoot) VALUES ((SELECT COALESCE(MAX(id),0)+1 FROM CustomCommandsFragment), '$1', '$2', '$3', 'interactive', 0);"
    echo "button added: $1" >> $LOG
  }
  ADD "BT: Start Internal"   "sh /data/local/tmp/nh-bt-start.sh" android
  ADD "BT: Scan Devices"     "sh /data/local/tmp/nh-bt-scan.sh" android
  ADD "BT: DoS Flood (input MAC)" "echo Enter MAC and press Enter:; read M; sh /sdcard/Download/bt-dos.sh \$M" kali
  ADD "BT: Status"           "sh /sdcard/Download/nh-bt-state.sh" kali
  ADD "BT: Stop (restore Android BT)" "sh /data/local/tmp/nh-bt-stop.sh" android
  ADD "BT: Auto-start (on/off)" "sh /data/local/tmp/nh-bt-auto.sh && sleep 4 && exit" android
  ADD "WiFi auto (on/off)" "sh /data/local/tmp/nh-wifi-auto.sh && sleep 4 && exit" android
fi

# ============ 4. Kali chroot wrappers (airmon-ng, wifite, BT lazy wrappers, bt-*, KeX) ============
CH=/data/local/nhsystem/kali-arm64
LIB=usr/local/lib/nh-internal-bt
if [ -d $CH/usr/bin ]; then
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
