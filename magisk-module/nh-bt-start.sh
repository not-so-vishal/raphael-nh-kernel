#!/system/bin/sh
# nh-bt-start (raphael): hand the internal WCN3990 Bluetooth controller over to the Kali chroot.
CH=/data/local/nhsystem/kali-arm64
LIB=usr/local/lib/nh-internal-bt
MOD=/data/adb/modules/nh_raphael_extras
FW=/data/local/tmp/nhfw-overlay
LOG=/data/local/tmp/nh-bt-start.log
ALOG=/data/local/tmp/nh-bt-attach.log
HAL=vendor.bluetooth-1-0-qti
KA=/sys/module/hci_uart/parameters/keepalive
T0=$(date +%s)
unset LD_PRELOAD

say() { echo "[$(( $(date +%s) - T0 ))s] $*"; echo "$(date +%H:%M:%S) $*" >> $LOG; }
K() { chroot $CH /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin HOME=/root "$@"; }
pids_of() {
  for p in $(pgrep -f "$1" 2>/dev/null); do
    [ "$p" = "$$" ] || [ "$p" = "$PPID" ] && continue
    echo "$p"
  done
}
hci_present() { [ -e /sys/class/bluetooth/hci0 ] && echo 1 || echo 0; }
tty_holders() { ls -l /proc/[0-9]*/fd 2>/dev/null | grep -c ttyHS0; }
wait_free() {
  n=0
  while [ $n -lt $1 ] && [ "$($2)" != "0" ]; do sleep 0.25; n=$((n+1)); done
  [ "$($2)" = "0" ]
}
deploy() {
  [ -d $MOD ] && SRC=$MOD || SRC=/data/local/tmp
  mkdir -p $CH/$LIB
  for f in nh-bt-attach.py nhbt-up.sh nh-bt-state.sh nh-bt-scan-inner.sh nh-bt-ka.sh nhbt-wrap.sh nh-bt-cmd.sh bt-dos.sh; do
    if [ -f $SRC/$f ]; then cp $SRC/$f $CH/$LIB/$f && chmod 755 $CH/$LIB/$f; fi
  done
}
android_bt_on() {
  [ -w $KA ] && echo 0 > $KA
  settings put secure bluetooth_on 1 </dev/null >/dev/null 2>&1
  [ "$(getprop init.svc.$HAL)" = running ] || start $HAL
  svc bluetooth enable </dev/null >/dev/null 2>&1
}

echo "=== Kali Bluetooth (raphael WCN3990): start ===" | tee $LOG
[ -x $CH/usr/bin/python3 ] || { say "X Kali chroot not found at $CH."; exit 1; }
[ -c /dev/ttyHS0 ] || { say "X /dev/ttyHS0 not found: this kernel lacks the Bluetooth UART driver."; exit 1; }
deploy

if [ -n "$(pids_of 'nh-bt-attach\.py')" ] && K sh /$LIB/nh-bt-state.sh 2>/dev/null | grep -q "controller: answers"; then
  say "OK: Kali Bluetooth is already running."
  K sh /$LIB/nh-bt-state.sh 2>/dev/null
  exit 0
fi

say "[1/4] Releasing the controller from Android..."
for pat in "nh-bt-attach\.py" "ka-daemon\.sh" "bt-dos\.sh"; do
  for p in $(pids_of $pat); do kill -9 $p 2>/dev/null; done
done
wait_free 24 hci_present
svc bluetooth disable </dev/null >/dev/null 2>&1
settings put secure bluetooth_on 0 </dev/null >/dev/null 2>&1
if ! wait_free 24 tty_holders; then
  stop $HAL
  wait_free 24 tty_holders || android_bt_on
fi
if [ "$(tty_holders)" != "0" ]; then
  say "X Android Bluetooth still holds /dev/ttyHS0. Switch Bluetooth off and try again."
  exit 1
fi

say "[2/4] Preparing WCN3990 firmware and chroot mounts..."
if [ ! -f $FW/qca/crbtfw21.tlv ] || [ ! -f $FW/qca/crnv21.bin ]; then
  rm -rf $FW
  mkdir -p $FW
  cp -a /vendor/firmware/. $FW/ 2>/dev/null
  mkdir -p $FW/qca
  for f in crbtfw21.tlv crnv21.bin crbtfw20.tlv crnv20.bin crnv21.b44 crnv21.b46 crnv21.b47 crnv21.b55 crnv21.b71; do
    [ -f "/vendor/bt_firmware/image/$f" ] && cp "/vendor/bt_firmware/image/$f" "$FW/qca/" 2>/dev/null
  done
  chmod 644 $FW/qca/* 2>/dev/null
fi
chcon -R u:object_r:vendor_firmware_file:s0 $FW 2>/dev/null || true
chmod 755 $FW $FW/qca 2>/dev/null
chmod 644 $FW/qca/* 2>/dev/null
[ -f $FW/qca/crbtfw21.tlv ] && [ -f $FW/qca/crnv21.bin ] || { say "X Firmware crbtfw21.tlv / crnv21.bin not found in /vendor/bt_firmware/image."; android_bt_on; exit 1; }
if nsenter -t 1 -m -- true 2>/dev/null; then
  nsenter -t 1 -m -- mountpoint -q /vendor/firmware || nsenter -t 1 -m -- mount --bind $FW /vendor/firmware
else
  mountpoint -q /vendor/firmware || mount --bind $FW /vendor/firmware
fi
BB=/data/data/com.offsec.nethunter/scripts/bin/busybox_nh
[ -x "$BB" ] || BB=$(command -v busybox_nh 2>/dev/null)
for m in dev proc sys; do
  if ! grep -q " $CH/$m " /proc/mounts 2>/dev/null; then
    mount --bind /$m $CH/$m 2>/dev/null
  fi
  [ -x "$BB" ] && "$BB" mount --make-rprivate $CH/$m 2>/dev/null || true
done
[ -c $CH/dev/ttyHS0 ] || { say "X $CH/dev is not mounted: /dev/ttyHS0 is not visible in the chroot."; android_bt_on; exit 1; }

say "[3/4] Loading controller firmware..."
[ -w $KA ] && echo 1 > $KA
C0=$(dmesg | grep -c "QCA setup on UART is completed")
DONE=0
N=1
while [ $N -le 3 ] && [ $DONE = 0 ]; do
  setsid chroot $CH /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin HOME=/root /usr/bin/python3 /$LIB/nh-bt-attach.py > $ALOG 2>&1 < /dev/null &
  sleep 1
  DEAD=0
  i=0
  while [ $i -lt 100 ]; do
    if [ "$(dmesg | grep -c 'QCA setup on UART is completed')" -gt "$C0" ]; then DONE=1; break; fi
    if [ -z "$(pids_of 'nh-bt-attach\.py')" ]; then DEAD=1; break; fi
    sleep 0.25
    i=$((i+1))
  done
  [ $DONE = 1 ] && break
  if [ $DEAD = 1 ]; then say "   attempt $N: $(tail -1 $ALOG 2>/dev/null | cut -c1-120)"; else say "   attempt $N: controller setup timed out."; fi
  for p in $(pids_of 'nh-bt-attach\.py'); do kill -9 $p 2>/dev/null; done
  wait_free 24 hci_present
  N=$((N+1))
done
[ $DONE = 1 ] || { say "X Controller could not be started. Details: $ALOG"; android_bt_on; exit 1; }

say "[4/4] Bringing hci0 up..."
ULOG=/data/local/tmp/nh-bt-up.log
N=1
while [ $N -le 2 ]; do
  K sh /$LIB/nhbt-up.sh > $ULOG 2>&1
  UPRC=$?
  cat $ULOG | tee -a $LOG
  [ $UPRC = 0 ] && break
  N=$((N+1))
done
if [ $UPRC != 0 ]; then
  for p in $(pids_of 'nh-bt-attach\.py'); do kill -9 $p 2>/dev/null; done
  say "X Controller did not come up; handed back to Android."
  android_bt_on
  exit 1
fi
K sh -c "service dbus start; service bluetooth start" >> $LOG 2>&1
R=$(K sh /$LIB/nh-bt-state.sh --selftest 2>/dev/null | tail -1)
if ! echo "$R" | grep -q passed; then
  K sh /$LIB/nh-bt-ka.sh >> $LOG 2>&1
  R=$(K sh /$LIB/nh-bt-state.sh --selftest 2>/dev/null | tail -1)
fi
say "controller check: $R"
[ -n "$(pids_of ka-daemon)" ] && say "keep-alive: chroot process"
if ! echo "$R" | grep -q passed; then
  for p in $(pids_of 'nh-bt-attach\.py'); do kill -9 $p 2>/dev/null; done
  say "X Controller did not answer reliably; handed back to Android. Details: $LOG"
  android_bt_on
  exit 1
fi
say "BlueZ: $(K sh -c 'service bluetooth status' 2>/dev/null | head -1 | sed 's/^\[ *[^]]*\] *//')"
say "OK: Kali Bluetooth is running."
echo "-> 'bt-scan' (or 'nh-bt-scan.sh') scans nearby BLE + classic devices"
echo "-> 'bt-status' checks state; 'bt-off' restores Android Bluetooth"
echo "-> chroot tools (bluetoothctl, hcitool, btmgmt, ...) use hci0"
