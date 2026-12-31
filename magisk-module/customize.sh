#!/system/bin/sh
ui_print "- Installing NetHunter Raphael Extras v1.0"
ui_print "  * Internal WCN3990 Bluetooth helpers (crbtfw21/crnv21)"
ui_print "  * airmon-ng / wifite Android Wi-Fi wrappers"
ui_print "  * Safe USB Arsenal HID (g2) + Python3 HID fixes"
set_perm_recursive "$MODPATH" 0 0 0755 0755
set_perm "$MODPATH/system/bin/hid-keyboard" 0 0 0755
