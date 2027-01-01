#!/bin/sh
# nhbt-wrap: lazy auto-start wrapper for Kali Bluetooth CLI tools (raphael WCN3990).
# Installed at /usr/local/lib/nh-internal-bt/nhbt-wrap.sh and symlinked from /usr/local/sbin/<tool>.
#
# When no Bluetooth controller (/sys/class/bluetooth/hci*) is present in the kernel,
# this wrapper hands the internal WCN3990 controller from Android to Kali (via nh-bt-start.sh)
# before exec'ing the real tool. The controller stays attached across commands until the user
# runs 'bt-off' (or 'nh-bt-stop.sh' / NetHunter "BT: Stop").
#
# Opt out globally via 'bt-auto off' (/etc/nh_internal_bt/bt-auto = 0) or per-command via NH_BT_AUTO=0.

TOOL=${0##*/}
self=$(readlink -f "$0" 2>/dev/null)
[ -n "$self" ] || self=$0

# Locate the real binary (first executable matching TOOL in PATH that does not resolve to this script).
REAL=
oldifs=$IFS
IFS=:
for d in $PATH; do
  [ -n "$d" ] || continue
  cand="$d/$TOOL"
  [ -x "$cand" ] && [ ! -d "$cand" ] || continue
  [ "$(readlink -f "$cand" 2>/dev/null)" = "$self" ] && continue
  REAL=$cand
  break
done
IFS=$oldifs
if [ -z "$REAL" ]; then
  for d in /usr/bin /usr/sbin /bin /sbin; do
    cand="$d/$TOOL"
    if [ -x "$cand" ] && [ ! -d "$cand" ] && [ "$(readlink -f "$cand" 2>/dev/null)" != "$self" ]; then
      REAL=$cand
      break
    fi
  done
fi
[ -x "$REAL" ] || { echo "bt ($TOOL): real binary not found" >&2; exit 127; }

# Fast-path bypasses: recursion guard, non-root, explicit opt-out.
[ "$NH_BT_IN_WRAPPER" = 1 ] && exec "$REAL" "$@"
[ "$(id -u)" -eq 0 ] || exec "$REAL" "$@"
[ "$NH_BT_AUTO" = 0 ] && exec "$REAL" "$@"
[ "$(cat /etc/nh_internal_bt/bt-auto 2>/dev/null)" = 0 ] && exec "$REAL" "$@"

# If any Bluetooth adapter (internal hci0 or external USB BT dongle) is already attached, pass through.
hci_present() {
  for x in /sys/class/bluetooth/hci*; do
    [ -e "$x" ] && return 0
  done
  return 1
}
hci_present && exec "$REAL" "$@"

# Skip auto-start for pure help/version invocations and tools that only print usage with zero args.
if [ $# -eq 0 ]; then
  case "$TOOL" in
    bluetoothctl|btmgmt|hciconfig) ;;
    *) exec "$REAL" "$@" ;;
  esac
fi
case "$1" in
  help|version) exec "$REAL" "$@" ;;
esac
for a in "$@"; do
  case "$a" in
    -h|--help|--version|-V) exec "$REAL" "$@" ;;
    -v) [ "$TOOL" = bluetoothctl ] && exec "$REAL" "$@" ;;
  esac
done

android_exec() {
  cmd="export PATH=/system/bin:/system/xbin:/sbin:/vendor/bin; unset LD_PRELOAD; $1"
  if [ -x /usr/bin/nsenter ]; then
    nsenter -t 1 -m -- /system/bin/sh -c "$cmd"
  elif [ -d /proc/1/root/system/bin ]; then
    chroot /proc/1/root /system/bin/sh -c "$cmd"
  else
    return 127
  fi
}

LOCK=/run/nh_internal_bt/bt-start.lock
mkdir -p "${LOCK%/*}" 2>/dev/null

# Lock only around start so long-running interactive tools do not hold the lock.
rc=0
(
  if command -v flock >/dev/null 2>&1; then
    flock -x 9 || exit 1
  fi
  hci_present && exit 0
  echo "bt ($TOOL): starting internal WCN3990 Bluetooth for Kali (run 'bt-off' to restore Android BT)..." >&2
  android_exec 'if [ -f /data/adb/modules/nh_raphael_extras/nh-bt-start.sh ]; then S=/data/adb/modules/nh_raphael_extras/nh-bt-start.sh; else S=/data/local/tmp/nh-bt-start.sh; fi; [ -f "$S" ] && exec sh "$S" || { echo "X nh-bt-start.sh not found" >&2; exit 1; }' </dev/null >&2 9>&-
) 9>"$LOCK" || rc=$?

if [ "$rc" -ne 0 ] || ! hci_present; then
  echo "bt ($TOOL): failed to start internal Bluetooth (exit $rc). Run 'bt-on' for details." >&2
  exit "${rc:-1}"
fi

NH_BT_IN_WRAPPER=1 exec "$REAL" "$@"
