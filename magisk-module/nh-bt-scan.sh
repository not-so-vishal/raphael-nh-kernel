#!/system/bin/sh
# nh-bt-scan (raphael): list nearby Bluetooth devices (BLE and classic).
# Auto-starts internal WCN3990 hci0 if no controller is up (unless --no-start or bt-auto off).
CH=/data/local/nhsystem/kali-arm64
LIB=usr/local/lib/nh-internal-bt
MOD=/data/adb/modules/nh_raphael_extras
[ -d $MOD ] && SRC=$MOD || SRC=/data/local/tmp

SECS=8
NO_START=0
for arg in "$@"; do
  case "$arg" in
    --no-start) NO_START=1 ;;
    -h|--help)
      echo "usage: nh-bt-scan.sh [seconds] [--no-start]"
      exit 0
      ;;
    *[!0-9]*|"") ;;
    *) SECS="$arg" ;;
  esac
done

hci_present() {
  for x in /sys/class/bluetooth/hci*; do
    [ -e "$x" ] && return 0
  done
  return 1
}

echo "=== Bluetooth scan ==="
AUTO_STARTED=0
if ! hci_present; then
  BT_AUTO=$(cat $CH/etc/nh_internal_bt/bt-auto 2>/dev/null)
  if [ "$NO_START" = 1 ] || [ "$NH_BT_AUTO" = 0 ] || [ "$BT_AUTO" = 0 ]; then
    echo "X Kali Bluetooth is not running."
    echo "-> Run 'bt-on' (or press 'BT: Start Internal') first"
    exit 1
  fi
  echo "-> Starting internal WCN3990 Bluetooth for Kali..."
  sh $SRC/nh-bt-start.sh || exit $?
  AUTO_STARTED=1
fi
if [ ! -f $CH/$LIB/nh-bt-scan-inner.sh ] && [ -f $SRC/nh-bt-scan-inner.sh ]; then
  mkdir -p $CH/$LIB
  cp $SRC/nh-bt-scan-inner.sh $CH/$LIB/ && chmod 755 $CH/$LIB/nh-bt-scan-inner.sh
fi
BB=/data/data/com.offsec.nethunter/scripts/bin/busybox_nh
[ -x "$BB" ] || BB=$(command -v busybox_nh 2>/dev/null)
for m in proc sys; do
  if ! grep -q " $CH/$m " /proc/mounts 2>/dev/null; then
    mount --bind /$m $CH/$m 2>/dev/null
  fi
  [ -x "$BB" ] && "$BB" mount --make-rprivate $CH/$m 2>/dev/null || true
done
chroot $CH /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin HOME=/root sh /$LIB/nh-bt-scan-inner.sh "$SECS"
rc=$?
[ "$AUTO_STARTED" = 1 ] && echo "-> Kali Bluetooth stays on; run 'bt-off' when done to restore Android BT"
exit $rc
