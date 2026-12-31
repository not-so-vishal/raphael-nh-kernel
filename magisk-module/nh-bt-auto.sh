#!/system/bin/sh
# nh-bt-auto (raphael): toggle lazy auto-start for Kali Bluetooth wrappers.
#   nh-bt-auto.sh          toggle on <-> off
#   nh-bt-auto.sh on       enable lazy auto-start (default)
#   nh-bt-auto.sh off      disable lazy auto-start (pass straight through to real tools)
#   nh-bt-auto.sh status   print current setting without changing it
# The state is kept in /etc/nh_internal_bt/bt-auto inside the Kali chroot.
CH=/data/local/nhsystem/kali-arm64
F=$CH/etc/nh_internal_bt/bt-auto
[ -d "$CH/usr" ] || { echo "Kali chroot not found: $CH"; exit 1; }

cur() { [ "$(cat "$F" 2>/dev/null)" = 0 ] && echo off || echo on; }

case "$1" in
  on|1)
    mkdir -p "${F%/*}" && echo 1 > "$F"
    state=on
    ;;
  off|0)
    mkdir -p "${F%/*}" && echo 0 > "$F"
    state=off
    ;;
  status)
    echo "BT auto-start: $(cur)"
    exit 0
    ;;
  "")
    mkdir -p "${F%/*}"
    if [ "$(cur)" = off ]; then
      echo 1 > "$F"; state=on
    else
      echo 0 > "$F"; state=off
    fi
    ;;
  *)
    echo "usage: bt-auto [on|off|status]" >&2
    exit 2
    ;;
esac

echo "BT auto-start: $state"
echo "on  = Kali BT tools (bluetoothctl, btmgmt, hciconfig, ...) and bt-scan auto-start internal WCN3990 hci0"
echo "off = never auto-start; run 'bt-on' manually (useful with external USB BT adapters)"
