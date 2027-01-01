#!/bin/sh
# nh-bt-cmd: Kali-side convenience commands (bt-on, bt-off, bt-scan, bt-status, bt-auto).
# Installed at /usr/local/lib/nh-internal-bt/nh-bt-cmd.sh and symlinked from /usr/local/bin/bt-*.

CMD=${0##*/}
LIB=/usr/local/lib/nh-internal-bt
AUTO_FILE=/etc/nh_internal_bt/bt-auto
LOCK=/run/nh_internal_bt/bt-start.lock

android_exec() {
  cmd="export PATH=/system/bin:/system/xbin:/sbin:/vendor/bin; unset LD_PRELOAD; $1"
  if [ -x /usr/bin/nsenter ]; then
    nsenter -t 1 -m -- /system/bin/sh -c "$cmd"
  elif [ -d /proc/1/root/system/bin ]; then
    chroot /proc/1/root /system/bin/sh -c "$cmd"
  else
    echo "X Cannot reach Android shell (nsenter/procfs unavailable)." >&2
    return 127
  fi
}

need_root() {
  [ "$(id -u)" -eq 0 ] || { echo "Run as root: sudo $CMD $*" >&2; exit 1; }
}

pick_script() {
  # $1 = filename
  echo "if [ -f /data/adb/modules/nh_raphael_extras/$1 ]; then S=/data/adb/modules/nh_raphael_extras/$1; else S=/data/local/tmp/$1; fi; [ -f \"\$S\" ] && exec sh \"\$S\" $2 || { echo \"X $1 not found\" >&2; exit 1; }"
}

hci_present() {
  for x in /sys/class/bluetooth/hci*; do
    [ -e "$x" ] && return 0
  done
  return 1
}

auto_state() { [ "$(cat "$AUTO_FILE" 2>/dev/null)" = 0 ] && echo off || echo on; }

case "$CMD" in
  bt-on)
    need_root "$@"
    mkdir -p "${LOCK%/*}" 2>/dev/null
    (
      command -v flock >/dev/null 2>&1 && flock -x 9
      android_exec "$(pick_script nh-bt-start.sh)" </dev/null 9>&-
    ) 9>"$LOCK"
    ;;
  bt-off)
    need_root "$@"
    android_exec "$(pick_script nh-bt-stop.sh)" </dev/null
    ;;
  bt-scan)
    need_root "$@"
    NO_START=0
    SECS=8
    for arg in "$@"; do
      case "$arg" in
        --no-start) NO_START=1 ;;
        -h|--help)
          echo "usage: bt-scan [seconds] [--no-start]"
          echo "Scans nearby BLE and Classic devices (default 8s per mode; auto-starts hci0 unless bt-auto is off)."
          exit 0
          ;;
        *[!0-9]*|"")
          echo "usage: bt-scan [seconds] [--no-start]" >&2
          exit 2
          ;;
        *) SECS="$arg" ;;
      esac
    done
    FLAG=
    if [ "$NO_START" = 1 ]; then
      FLAG="--no-start"
    elif [ "$NH_BT_AUTO" = 0 ] || [ "$(auto_state)" = off ]; then
      FLAG="--no-start"
    fi
    if [ -z "$FLAG" ] && ! hci_present; then
      mkdir -p "${LOCK%/*}" 2>/dev/null
      (
        command -v flock >/dev/null 2>&1 && flock -x 9
        hci_present && exit 0
        android_exec "$(pick_script nh-bt-start.sh)" </dev/null 9>&-
      ) 9>"$LOCK" || exit $?
    fi
    android_exec "$(pick_script nh-bt-scan.sh "$SECS $FLAG")" </dev/null
    ;;
  bt-status)
    sh "$LIB/nh-bt-state.sh"
    echo "auto-start: $(auto_state)"
    if [ "$(id -u)" -eq 0 ]; then
      ASTATE=$(android_exec 'dumpsys bluetooth_manager 2>/dev/null | grep -m1 -i "state:" | tr -s " "' </dev/null 2>/dev/null)
      [ -n "$ASTATE" ] && echo "Android BT:${ASTATE}"
    fi
    ;;
  bt-auto)
    need_root "$@"
    case "$1" in
      on|1)
        mkdir -p "${AUTO_FILE%/*}" && echo 1 > "$AUTO_FILE"
        ;;
      off|0)
        mkdir -p "${AUTO_FILE%/*}" && echo 0 > "$AUTO_FILE"
        ;;
      status)
        echo "BT auto-start: $(auto_state)"
        exit 0
        ;;
      "")
        mkdir -p "${AUTO_FILE%/*}"
        if [ "$(auto_state)" = off ]; then echo 1 > "$AUTO_FILE"; else echo 0 > "$AUTO_FILE"; fi
        ;;
      *)
        echo "usage: bt-auto [on|off|status]" >&2
        exit 2
        ;;
    esac
    echo "BT auto-start: $(auto_state)"
    echo "on  = Kali BT tools (bluetoothctl, btmgmt, hciconfig, ...) and bt-scan auto-start internal WCN3990 hci0"
    echo "off = never auto-start; run 'bt-on' manually (useful with external USB BT adapters)"
    ;;
  *)
    echo "unknown command: $CMD (expected bt-on, bt-off, bt-scan, bt-status, bt-auto)" >&2
    exit 127
    ;;
esac
