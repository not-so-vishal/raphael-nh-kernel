#!/system/bin/sh
ui_print "- Installing RockzzZ v1 — NetHunter Raphael Extras"
ui_print "  * Internal WCN3990 Bluetooth helpers (crbtfw21/crnv21)"
ui_print "  * Lazy BT wrappers + bt-on / bt-off / bt-scan / bt-status / bt-auto"
ui_print "  * airmon-ng / wifite Android Wi-Fi wrappers"
ui_print "  * Safe USB Arsenal HID (g2) + Python3 HID fixes"
set_perm_recursive "$MODPATH" 0 0 0755 0755
for b in hid-keyboard bt-on bt-off bt-scan bt-status bt-auto; do
  [ -f "$MODPATH/system/bin/$b" ] && set_perm "$MODPATH/system/bin/$b" 0 0 0755
done
