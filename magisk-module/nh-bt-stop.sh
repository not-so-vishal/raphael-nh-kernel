#!/system/bin/sh
# nh-bt-stop (raphael): give the internal WCN3990 Bluetooth controller back to Android.
LOG=/data/local/tmp/nh-bt-stop.log
HAL=vendor.bluetooth-1-0-qti
T0=$(date +%s)
unset LD_PRELOAD

say() { echo "[$(( $(date +%s) - T0 ))s] $*"; echo "$(date +%H:%M:%S) $*" >> $LOG; }
pids_of() {
  for p in $(pgrep -f "$1" 2>/dev/null); do
    [ "$p" = "$$" ] || [ "$p" = "$PPID" ] && continue
    echo "$p"
  done
}
hci_present() { [ -e /sys/class/bluetooth/hci0 ] && echo 1 || echo 0; }
bt_state() { dumpsys bluetooth_manager 2>/dev/null | grep -m1 -i "state" | tr -s ' \n' ' '; }

echo "=== Kali Bluetooth (raphael): stop ===" | tee $LOG
for pat in "nh-bt-attach\.py" "ka-daemon\.sh" "bt-dos\.sh"; do
  for p in $(pids_of $pat); do kill -9 $p 2>/dev/null; done
done
n=0
while [ $n -lt 24 ] && [ "$(hci_present)" = 1 ]; do sleep 0.25; n=$((n+1)); done
KA=/sys/module/hci_uart/parameters/keepalive
[ -w $KA ] && echo 0 > $KA
if nsenter -t 1 -m -- true 2>/dev/null; then
  nsenter -t 1 -m -- mountpoint -q /vendor/firmware && nsenter -t 1 -m -- umount /vendor/firmware 2>/dev/null
else
  mountpoint -q /vendor/firmware && umount /vendor/firmware 2>/dev/null
fi
say "[1/2] Kali Bluetooth stopped"

say "[2/2] Restoring Android Bluetooth..."
settings put secure bluetooth_on 1 </dev/null >/dev/null 2>&1
[ "$(getprop init.svc.$HAL)" = running ] || start $HAL
svc bluetooth enable </dev/null >/dev/null 2>&1
n=0
while [ $n -lt 120 ]; do
  S=$(bt_state)
  echo "$S" | grep -q -i -E "state: on|enabled: true|is on" && break
  [ $((n % 16)) -eq 15 ] && svc bluetooth enable </dev/null >/dev/null 2>&1
  sleep 0.25
  n=$((n+1))
done
say "Android Bluetooth: ${S:-state unknown}"
if [ $n -lt 120 ]; then
  say "OK: Android Bluetooth is on again."
else
  say "X Android Bluetooth did not come up automatically. Toggle Bluetooth in Settings."
  exit 1
fi
