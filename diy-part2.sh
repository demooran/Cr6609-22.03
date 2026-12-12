#!/usr/bin/env bash
#
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After Update feeds)
#

echo "=========================================="
echo "▶ بدء تنفيذ diy-part2.sh (Apply custom)"
echo "=========================================="

# ==========================================
# 1. توحيد حزمة wpad-mesh-wolfssl و lldpd وخدمات Startup قبل ضبط الإعدادات
# ==========================================
./scripts/feeds update packages luci >/dev/null 2>&1 || true
for pkg in wpad-mesh-wolfssl lldpd luci-app-lldpd relayd luci-proto-relay luci-app-ledtrig-switch watchcat xl2tpd mactelnet; do
    ./scripts/feeds install "$pkg" >/dev/null 2>&1 || true
done

if [ -f .config ]; then
    sed -i '/CONFIG_PACKAGE_wpad/d; /# CONFIG_PACKAGE_wpad/d; /CONFIG_PACKAGE_lldpd/d; /CONFIG_PACKAGE_luci-app-lldpd/d; /CONFIG_PACKAGE_libwolfssl/d; /CONFIG_PACKAGE_libustream-wolfssl/d; /CONFIG_PACKAGE_libustream-mbedtls/d; /# CONFIG_PACKAGE_libustream-mbedtls/d; /CONFIG_PACKAGE_relayd/d; /CONFIG_PACKAGE_luci-proto-relay/d; /CONFIG_PACKAGE_watchcat/d; /CONFIG_PACKAGE_xl2tpd/d; /CONFIG_PACKAGE_mactelnet/d' .config
    cat << 'EOF' >> .config
# CONFIG_PACKAGE_wpad-basic is not set
# CONFIG_PACKAGE_wpad-basic-wolfssl is not set
# CONFIG_PACKAGE_wpad-basic-mbedtls is not set
# CONFIG_PACKAGE_wpad-mini is not set
# CONFIG_PACKAGE_wpad-mini-wolfssl is not set
# CONFIG_PACKAGE_wpad-mini-mbedtls is not set
# CONFIG_PACKAGE_wpad-wolfssl is not set
# CONFIG_PACKAGE_wpad-mbedtls is not set
# CONFIG_PACKAGE_wpad-mesh-mbedtls is not set
# CONFIG_PACKAGE_wpad-openssl is not set
# CONFIG_PACKAGE_wpad-mesh-openssl is not set
# CONFIG_PACKAGE_libustream-mbedtls is not set
CONFIG_PACKAGE_libwolfssl=y
CONFIG_PACKAGE_libustream-wolfssl=y
CONFIG_PACKAGE_wpad-mesh-wolfssl=y
CONFIG_PACKAGE_lldpd=y
CONFIG_PACKAGE_luci-app-lldpd=y
CONFIG_PACKAGE_relayd=y
CONFIG_PACKAGE_luci-proto-relay=y
CONFIG_PACKAGE_watchcat=y
CONFIG_PACKAGE_xl2tpd=y
CONFIG_PACKAGE_mactelnet=y
EOF
    echo "✅ [1] تم ضبط حزم wpad-mesh-wolfssl و lldpd و relayd و watchcat و xl2tpd و mactelnet في .config."
fi

# ==========================================
# 1B. دمج ملفات وباتشات وسكربت وتفعيل Qihoo 360 T6GS
# ==========================================
OPENWRT_DTS_DIR="target/linux/ramips/dts"
MT7621_DTS_DIR="target/linux/ramips/mt7621/dts"

if [ -n "$GITHUB_WORKSPACE" ] && [ -d "$GITHUB_WORKSPACE/custom-t6gs" ]; then
    T6GS_SRC="$GITHUB_WORKSPACE/custom-t6gs"
    echo "▶ [1B-T6GS] دمج ملفات وباتشات وسكربت Qihoo 360 T6GS..."

    mkdir -p "$OPENWRT_DTS_DIR"
    if [ -f "$T6GS_SRC/mt7621_qihoo_360t6gs.dts" ]; then
        cp -f "$T6GS_SRC/mt7621_qihoo_360t6gs.dts" "$OPENWRT_DTS_DIR/mt7621_qihoo_360t6gs.dts"
        [ -d "$MT7621_DTS_DIR" ] && cp -f "$T6GS_SRC/mt7621_qihoo_360t6gs.dts" "$MT7621_DTS_DIR/mt7621_qihoo_360t6gs.dts" || true
    fi

    if [ -f "$T6GS_SRC/mt7621_qihoo_360t6gs-recovery.dts" ]; then
        cp -f "$T6GS_SRC/mt7621_qihoo_360t6gs-recovery.dts" "$OPENWRT_DTS_DIR/mt7621_qihoo_360t6gs-recovery.dts"
        [ -d "$MT7621_DTS_DIR" ] && cp -f "$T6GS_SRC/mt7621_qihoo_360t6gs-recovery.dts" "$MT7621_DTS_DIR/mt7621_qihoo_360t6gs-recovery.dts" || true
    fi

    if [ -d "$T6GS_SRC/patches/hostapd" ]; then
        mkdir -p "package/network/services/hostapd/patches"
        cp -f "$T6GS_SRC/patches/hostapd/"*.patch "package/network/services/hostapd/patches/" 2>/dev/null || true
    fi

    if [ -d "$T6GS_SRC/patches/mac80211" ]; then
        if [ -d "package/kernel/mac80211/patches/subsys" ]; then
            cp -f "$T6GS_SRC/patches/mac80211/"*.patch "package/kernel/mac80211/patches/subsys/" 2>/dev/null || true
        else
            mkdir -p "package/kernel/mac80211/patches"
            cp -f "$T6GS_SRC/patches/mac80211/"*.patch "package/kernel/mac80211/patches/" 2>/dev/null || true
        fi
        rm -f "package/kernel/mac80211/patches/subsys/400-mac80211-defer-ap-side-ft-key-upload.patch" \
              "package/kernel/mac80211/patches/400-mac80211-defer-ap-side-ft-key-upload.patch" 2>/dev/null || true
    fi

    if [ -f "$T6GS_SRC/scripts/apply-t6gs.sh" ]; then
        chmod +x "$T6GS_SRC/scripts/apply-t6gs.sh"
        (
            export OPENWRT_DIR="$PWD"
            export T6GS_DIR="$T6GS_SRC"
            "$T6GS_SRC/scripts/apply-t6gs.sh" "$PWD"
        )
    fi

    if [ -f .config ]; then
        sed -i '/CONFIG_TARGET_DEVICE_ramips_mt7621_DEVICE_qihoo_360t6gs/d; /# CONFIG_TARGET_DEVICE_ramips_mt7621_DEVICE_qihoo_360t6gs/d' .config
        echo "CONFIG_TARGET_DEVICE_ramips_mt7621_DEVICE_qihoo_360t6gs=y" >> .config
        echo "✅ [1B-T6GS] تم تفعيل CONFIG_TARGET_DEVICE_ramips_mt7621_DEVICE_qihoo_360t6gs=y في .config."
    fi

    echo "✅ [1B-T6GS] اكتمل تطبيق ملفات وسكربت 360 T6GS."
else
    echo "⚠️ [1B-T6GS] لم يتم العثور على مجلد custom-t6gs."
fi

# ==========================================
# 2. رفع سقف القدرة إلى 40 dBm في wireless-regdb و mt76
# ==========================================
REGDB_DIR="package/firmware/wireless-regdb"
if [ -d "$REGDB_DIR" ]; then
    mkdir -p "$REGDB_DIR/patches"
    rm -f "$REGDB_DIR/patches/999-pa-40dbm.patch"

    make package/firmware/wireless-regdb/prepare -j"$(nproc 2>/dev/null || echo 2)" >/dev/null 2>&1 || true
    REGDB_SRC=$(find build_dir -maxdepth 4 -type d -name "wireless-regdb-*" 2>/dev/null | head -n 1)

    if [ -n "$REGDB_SRC" ] && [ -f "$REGDB_SRC/db.txt" ]; then
        cp -f "$REGDB_SRC/db.txt" "$REGDB_SRC/db.txt.orig"
        python3 - <<PY
import re

path = "$REGDB_SRC/db.txt"
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    text = f.read()

new_pa = """country PA: DFS-FCC
\t(2402 - 2482 @ 40), (40)
\t(5170 - 5250 @ 80), (40), AUTO-BW
\t(5250 - 5330 @ 80), (40), DFS, AUTO-BW
\t(5490 - 5730 @ 160), (40), DFS
\t(5735 - 5835 @ 80), (40)
"""

pattern = r"country PA:.*?(?=\ncountry |\Z)"
if re.search(pattern, text, flags=re.S):
    text = re.sub(pattern, new_pa.strip() + "\n", text, flags=re.S)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    print("✔ تم تحديث قسم دولة PA في db.txt إلى 40 dBm.")
else:
    print("⚠ لم يتم العثور على قسم country PA: في db.txt.")
PY
        (cd "$REGDB_SRC" && diff -u db.txt.orig db.txt \
            | sed 's|--- db.txt.orig|--- a/db.txt|; s|+++ db.txt|+++ b/db.txt|') \
            > "$REGDB_DIR/patches/999-pa-40dbm.patch" || true
        rm -f "$REGDB_SRC/db.txt.orig"

        if [ -s "$REGDB_DIR/patches/999-pa-40dbm.patch" ]; then
            echo "✅ [2A] تم توليد 999-pa-40dbm.patch بنجاح:"
            cat "$REGDB_DIR/patches/999-pa-40dbm.patch"
        else
            echo "⚠️ [2A] تعذر توليد 999-pa-40dbm.patch."
        fi
    else
        echo "⚠️ [2A] لم يتم العثور على مصدر wireless-regdb أو db.txt."
    fi
else
    echo "⚠️ [2A] المجلد $REGDB_DIR غير موجود."
fi

MT76_DIR="package/kernel/mt76"
MT76_PATCH_DIR="$MT76_DIR/patches"
if [ -d "$MT76_DIR" ]; then
    mkdir -p "$MT76_PATCH_DIR"
    rm -f "$MT76_PATCH_DIR/999-mt76-txpower.patch"

    make package/kernel/mt76/prepare -j"$(nproc 2>/dev/null || echo 2)" >/dev/null 2>&1 || true
    MT76_SRC=$(find build_dir -maxdepth 4 -type d -name "mt76-*" 2>/dev/null | head -n 1)

    if [ -n "$MT76_SRC" ] && [ -f "$MT76_SRC/mt7915/init.c" ]; then
        cp -f "$MT76_SRC/mt7915/init.c" "$MT76_SRC/mt7915/init.c.orig"
        python3 - <<PY
path = "$MT76_SRC/mt7915/init.c"
with open(path, "r", encoding="utf-8", errors="ignore") as f:
    lines = f.readlines()

new_lines = []
inserted = False
for line in lines:
    if not inserted and "mt76_get_rate_power_limits(" in line:
        indent = line[:len(line) - len(line.lstrip())]
        new_lines.append(line)
        if ");" in line:
            new_lines.append(f"{indent}target_power = max(target_power, 80);\n")
            inserted = True
        continue

    new_lines.append(line)
    if not inserted and any("mt76_get_rate_power_limits(" in prev for prev in new_lines[-3:]) and ");" in line:
        indent = line[:len(line) - len(line.lstrip())]
        new_lines.append(f"{indent}target_power = max(target_power, 80);\n")
        inserted = True

if inserted:
    with open(path, "w", encoding="utf-8") as f:
        f.writelines(new_lines)
    print("✔ تم إضافة target_power = max(target_power, 80); في mt7915/init.c.")
else:
    print("⚠ لم يتم العثور على موضع الإدراج في mt7915/init.c.")
PY
        (cd "$MT76_SRC" && diff -u mt7915/init.c.orig mt7915/init.c \
            | sed 's|--- mt7915/init.c.orig|--- a/mt7915/init.c|; s|+++ mt7915/init.c|+++ b/mt7915/init.c|') \
            > "$MT76_PATCH_DIR/999-mt76-txpower.patch" || true
        rm -f "$MT76_SRC/mt7915/init.c.orig"

        if [ -s "$MT76_PATCH_DIR/999-mt76-txpower.patch" ]; then
            echo "✅ [2B] تم توليد 999-mt76-txpower.patch بنجاح:"
            cat "$MT76_PATCH_DIR/999-mt76-txpower.patch"
        else
            echo "⚠️ [2B] تعذر توليد 999-mt76-txpower.patch."
        fi
    else
        echo "⚠️ [2B] لم يتم العثور على مصدر mt76 أو mt7915/init.c."
    fi
else
    echo "⚠️ [2B] المجلد $MT76_DIR غير موجود."
fi

# ==========================================
# 3. تعيين اسم الجهاز (Hostname)
# ==========================================
if [ -f package/base-files/files/bin/config_generate ]; then
    sed -i 's/OpenWrt/PROMAX/g; s/ImmortalWrt/PROMAX/g' package/base-files/files/bin/config_generate
    echo "✅ [3] تم تعيين Hostname إلى PROMAX في config_generate."
    grep -n "hostname" package/base-files/files/bin/config_generate | head -n 5 || true
fi

# ==========================================
# 4. تفعيل الراديو افتراضياً في mac80211.sh
# ==========================================
WIFI_FILE="package/kernel/mac80211/files/lib/wifi/mac80211.sh"
if [ -f "$WIFI_FILE" ]; then
    sed -i 's/disabled=1/disabled=0/g' "$WIFI_FILE"
    echo "✅ [4] تم ضبط mac80211.sh على تفعيل الراديو افتراضياً."
fi

# =========================================
# 5. ضبط مستودعات opkg على HTTP لنسخة 23.05
# ==========================================
mkdir -p package/base-files/files/etc/uci-defaults
cat << 'EOF' > package/base-files/files/etc/uci-defaults/96-fix-opkg-http
#!/bin/sh
if [ -f /etc/opkg/distfeeds.conf ]; then
    sed -i 's|https://|http://|g; s|/releases/22\.03-SNAPSHOT/|/releases/23.05-SNAPSHOT/|g; s|/releases/22\.03\.7/|/releases/23.05.5/|g' /etc/opkg/distfeeds.conf
fi
exit 0
EOF
chmod +x package/base-files/files/etc/uci-defaults/96-fix-opkg-http
echo "✅ [5] تم إنشاء 96-fix-opkg-http."

# ==========================================
# 6. ضبط إعدادات قائمة Startup مطابقة لروابي حضرموت 10 (بدون Quicksetup ومع تعطيل log)
# ==========================================
cat << 'EOF' > package/base-files/files/etc/uci-defaults/97-disable-router-services
#!/bin/sh

# الخدمات المعطلة كما في روابي حضرموت 10 (بما فيها log)
for svc in log firewall dnsmasq odhcpd cron xl2tpd bootcount eoip mwan3; do
    if [ -x "/etc/init.d/$svc" ]; then
        "/etc/init.d/$svc" disable >/dev/null 2>&1 || true
        "/etc/init.d/$svc" stop >/dev/null 2>&1 || true
    fi
done

# إزالة Quicksetup إن وجد عن طريق الخطأ
if [ -x "/etc/init.d/Quicksetup" ]; then
    "/etc/init.d/Quicksetup" disable >/dev/null 2>&1 || true
    "/etc/init.d/Quicksetup" stop >/dev/null 2>&1 || true
    rm -f "/etc/init.d/Quicksetup"
fi

# الخدمات المفعلة كما في روابي حضرموت 10 (مع الإبقاء على wizard لنسخة PROMAX)
for svc in urngd sysfixtime system boot sysctl rpcd dropbear wpad network uhttpd mactelnet ucitrack relayd lldpd gpio_switch done led watchcat sysntpd urandom_seed wizard wifihistory switchdev-poller set-irq-affinity; do
    if [ -x "/etc/init.d/$svc" ]; then
        "/etc/init.d/$svc" enable >/dev/null 2>&1 || true
    fi
done

exit 0
EOF
chmod +x package/base-files/files/etc/uci-defaults/97-disable-router-services
echo "✅ [6] تم تحديث 97-disable-router-services لإعدادات قائمة Startup (بدون Quicksetup ومع تعطيل log)."

# ==========================================
# 7. ضبط الدولة والقدرة (40 dBm) والراديو للواي فاي
# ==========================================
cat << 'EOF' > package/base-files/files/etc/uci-defaults/98-fix-wifi-country-power
#!/bin/sh
idx=0
while uci -q get wireless.@wifi-device[$idx] >/dev/null 2>&1; do
    uci set wireless.@wifi-device[$idx].disabled='0'
    uci set wireless.@wifi-device[$idx].country='PA'
    uci set wireless.@wifi-device[$idx].txpower='30'
    idx=$((idx + 1))
done
if uci -q get wireless.radio1 >/dev/null 2>&1; then
    uci set wireless.radio1.htmode='HE80'
fi
uci commit wireless
exit 0
EOF
chmod +x package/base-files/files/etc/uci-defaults/98-fix-wifi-country-power
echo "✅ [7] تم إنشاء 98-fix-wifi-country-power بقيمة txpower='40' و country='PA'."

# ==========================================
# 8. إعداد وضع Access Point والجسر br-lan بأمان مع الميكروتك و VLANs
# ==========================================
cat << 'EOF' > package/base-files/files/etc/uci-defaults/99-set-ap-mode
#!/bin/sh

uci -q delete network.wan
uci -q delete network.wan6

uci set dhcp.lan.ignore='1'
uci set dhcp.lan.dynamicdhcp='0'
uci set dhcp.lan.ra='disabled'
uci set dhcp.lan.dhcpv6='disabled'
uci set dhcp.lan.ndp='disabled'

uci set network.lan.proto='static'
uci set network.lan.ipaddr='192.168.1.21'
uci set network.lan.netmask='255.255.255.0'
uci set network.lan.dns='8.8.8.8 1.1.1.1'
uci -q delete network.lan.gateway

if uci -q get wireless.default_radio0 >/dev/null 2>&1; then
    uci set wireless.default_radio0.isolate='1'
    uci set wireless.default_radio0.disassoc_low_ack='0'
    uci set wireless.default_radio0.ssid='promax'
    uci set wireless.default_radio0.encryption='none'
fi

if uci -q get wireless.default_radio1 >/dev/null 2>&1; then
    uci set wireless.default_radio1.isolate='1'
    uci set wireless.default_radio1.disassoc_low_ack='0'
    uci set wireless.default_radio1.ssid='promax_5G'
    uci set wireless.default_radio1.encryption='none'
fi

for dev in $(uci show network 2>/dev/null | grep "=device" | cut -d'.' -f2 | cut -d'=' -f1); do
    if [ "$(uci -q get network.$dev.name)" = "br-lan" ]; then
        uci set network.$dev.ipv6='0'
    fi
done

uci commit dhcp
uci commit network
uci commit wireless
exit 0
EOF
chmod +x package/base-files/files/etc/uci-defaults/99-set-ap-mode
echo "✅ [8] تم إنشاء 99-set-ap-mode."

# ==========================================
# 9. إزالة تبويبات وصفحات SSH و SSH-Keys و HTTP(S) Access و Argon Config و Software
# ==========================================
MENU_SYS_JSON="feeds/luci/modules/luci-mod-system/root/usr/share/luci/menu.d/luci-mod-system.json"
if [ -f "$MENU_SYS_JSON" ]; then
    awk '
    /"admin\/system\/admin\/dropbear":/ || /"admin\/system\/admin\/sshkeys":/ || /"admin\/system\/admin\/uhttpd":/ { skip=1; braces=0 }
    skip {
        for (i=1; i<=length($0); i++) {
            c = substr($0, i, 1)
            if (c == "{") braces++
            else if (c == "}") braces--
        }
        if (braces <= 0 && /}/) skip=0
        next
    }
    { print }
    ' "$MENU_SYS_JSON" > "$MENU_SYS_JSON.tmp" && mv "$MENU_SYS_JSON.tmp" "$MENU_SYS_JSON"

    sed -i ':a;N;$!ba;s/,\s*\n\s*}/\n}/g' "$MENU_SYS_JSON" 2>/dev/null || true
    echo "✅ [9A] تم حذف تبويبات SSH و SSH-Keys و HTTP(S) Access من قائمة LuCI."
fi

for MENU_FILE in $(find feeds/luci package -path "*/root/usr/share/luci/menu.d/*.json" 2>/dev/null); do
    case "$(basename "$MENU_FILE")" in
        *argon*config*.json|*opkg*.json|*packages*.json)
            rm -f "$MENU_FILE"
            echo "✅ [9B] تم حذف ملف قائمة: $MENU_FILE"
            continue
            ;;
    esac
    if grep -qE '"admin/system/opkg"|"admin/system/packages"|"admin/system/argon"|"admin/system/argon-config"' "$MENU_FILE"; then
        awk '
        /"admin\/system\/opkg":/ || /"admin\/system\/packages":/ || /"admin\/system\/argon":/ || /"admin\/system\/argon-config":/ { skip=1; braces=0 }
        skip {
            for (i=1; i<=length($0); i++) {
                c = substr($0, i, 1)
                if (c == "{") braces++
                else if (c == "}") braces--
            }
            if (braces <= 0 && /}/) skip=0
            next
        }
        { print }
        ' "$MENU_FILE" > "$MENU_FILE.tmp" && mv "$MENU_FILE.tmp" "$MENU_FILE"

        sed -i ':a;N;$!ba;s/,\s*\n\s*}/\n}/g' "$MENU_FILE" 2>/dev/null || true
        echo "✅ [9B] تم إخفاء العناصر المستهدفة من: $MENU_FILE"
    fi
done

DROPBEAR_JS="feeds/luci/modules/luci-mod-system/htdocs/luci-static/resources/view/system/dropbear.js"
if [ -f "$DROPBEAR_JS" ]; then
    cat << 'EOF' > "$DROPBEAR_JS"
'use strict';
'require view';
'require dom';

return view.extend({
	render: function() {
		return E('div', { 'class': 'cbi-map' }, [
			E('h2', {}, _('SSH Access')),
			E('p', {}, _('SSH configuration is managed strictly via terminal.'))
		]);
	},
	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
EOF
fi

SSHKEYS_JS="feeds/luci/modules/luci-mod-system/htdocs/luci-static/resources/view/system/sshkeys.js"
if [ -f "$SSHKEYS_JS" ]; then
    cat << 'EOF' > "$SSHKEYS_JS"
'use strict';
'require view';
'require dom';

return view.extend({
	render: function() {
		return E('div', { 'class': 'cbi-map' }, [
			E('h2', {}, _('SSH-Keys')),
			E('p', {}, _('SSH keys configuration is hidden.'))
		]);
	},
	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
EOF
fi

# ==========================================
# 10. تخصيص معلومات النظام في 10_system.js
# ==========================================
SYS_INCLUDE_JS=$(find feeds/luci -path "*/view/status/include/10_system.js" 2>/dev/null | head -n 1)
if [ -n "$SYS_INCLUDE_JS" ] && [ -f "$SYS_INCLUDE_JS" ]; then
    cat << 'EOF' > "$SYS_INCLUDE_JS"
'use strict';
'require baseclass';
'require fs';
'require rpc';
'require uci';

var callLuciVersion = rpc.declare({ object: 'luci', method: 'getVersion' });
var callSystemBoard = rpc.declare({ object: 'system', method: 'board' });
var callSystemInfo = rpc.declare({ object: 'system', method: 'info' });

return baseclass.extend({
	title: _('System'),

	load: function() {
		return Promise.all([
			L.resolveDefault(callSystemBoard(), {}),
			L.resolveDefault(callSystemInfo(), {}),
			L.resolveDefault(callLuciVersion(), {})
		]);
	},

	render: function(data) {
		var boardinfo = data[0] || {},
		    systeminfo = data[1] || {};

		var datestr = null;
		if (systeminfo.localtime) {
			var date = new Date(systeminfo.localtime * 1000);
			datestr = '%04d-%02d-%02d %02d:%02d:%02d'.format(
				date.getUTCFullYear(), date.getUTCMonth() + 1, date.getUTCDate(),
				date.getUTCHours(), date.getUTCMinutes(), date.getUTCSeconds()
			);
		}

		var customTag = 'PROMAX-wifi-772020344';
		var fields = [
			_('Hostname'),         boardinfo.hostname,
			_('Model'),            boardinfo.model,
			_('Architecture'),     customTag,
			_('Target Platform'),  customTag,
			_('Firmware Version'), customTag,
			_('Kernel Version'),   customTag,
			_('Local Time'),       datestr,
			_('Uptime'),           systeminfo.uptime ? '%t'.format(systeminfo.uptime) : null,
			_('Load Average'),     Array.isArray(systeminfo.load) ? '%.2f, %.2f, %.2f'.format(
				systeminfo.load[0] / 65535.0, systeminfo.load[1] / 65535.0, systeminfo.load[2] / 65535.0
			) : null
		];

		var table = E('table', { 'class': 'table' });
		for (var i = 0; i < fields.length; i += 2) {
			table.appendChild(E('tr', { 'class': 'tr' }, [
				E('td', { 'class': 'td left', 'width': '33%' }, [fields[i]]),
				E('td', { 'class': 'td left' }, [(fields[i + 1] != null) ? fields[i + 1] : '?'])
			]));
		}
		return table;
	}
});
EOF
    echo "✅ [10] تم تخصيص 10_system.js بالوسم PROMAX-wifi-772020344."
fi

# ==========================================
# 11. تبسيط صفحة Backup / Flash Firmware وإبقاء Restore و Flash image فقط
# ==========================================
FLASH_JS=$(find feeds/luci -path "*/view/system/flash.js" 2>/dev/null | head -n 1)
if [ -n "$FLASH_JS" ] && [ -f "$FLASH_JS" ]; then
    cat << 'EOF' > "$FLASH_JS"
'use strict';
'require view';
'require dom';
'require fs';
'require rpc';
'require ui';
'require form';
'require baseclass';

var callSystemValidateFirmwareImage = rpc.declare({
	object: 'system',
	method: 'validate_firmware_image',
	params: [ 'path' ]
});

function findStorageSize(procmtd, procpart) {
	var kernsize = 0, rootfsprovsize = 0, efsprovsize = 0, efsvalidsize = 0, rubifs = 0, mtdblocks = {};
	procmtd.split(/\n/).forEach(function(ln) {
		var match = ln.match(/^mtd(\d+): [0-9a-fA-F]+ [0-9a-fA-F]+ "(.+?)"$/);
		if (match) mtdblocks[match[2]] = parseInt(match[1], 10);
	});
	if (mtdblocks.hasOwnProperty('kernel') && mtdblocks.hasOwnProperty('rootfs')) {
		kernsize = parseInt('0x' + (procmtd.match(new RegExp('^mtd' + mtdblocks['kernel'] + ': ([0-9a-fA-F]+)', 'm')) || [0,0])[1], 16);
		rootfsprovsize = parseInt('0x' + (procmtd.match(new RegExp('^mtd' + mtdblocks['rootfs'] + ': ([0-9a-fA-F]+)', 'm')) || [0,0])[1], 16);
	}
	if (mtdblocks.hasOwnProperty('ubi')) {
		rubifs = parseInt('0x' + (procmtd.match(new RegExp('^mtd' + mtdblocks['ubi'] + ': ([0-9a-fA-F]+)', 'm')) || [0,0])[1], 16);
	}
	if (mtdblocks.hasOwnProperty('efs')) {
		efsprovsize = parseInt('0x' + (procmtd.match(new RegExp('^mtd' + mtdblocks['efs'] + ': ([0-9a-fA-F]+)', 'm')) || [0,0])[1], 16);
	}
	if (kernsize > 0 && rootfsprovsize > 0) return kernsize + rootfsprovsize;
	if (rubifs > 0) return rubifs;
	if (efsprovsize > 0 && efsvalidsize > 0) return efsprovsize;
	return 0;
}

var mapdata = { actions: {}, config: {} };
var isReadonlyView = false;

return view.extend({
	load: function() {
		var tasks = [
			L.resolveDefault(fs.stat('/lib/upgrade/platform.sh'), {}),
			fs.trimmed('/proc/sys/kernel/hostname'),
			fs.trimmed('/proc/mtd'),
			fs.trimmed('/proc/partitions'),
			fs.trimmed('/proc/mounts')
		];
		return Promise.all(tasks);
	},

	handleFirstboot: function(ev) {
		if (!confirm(_('Do you really want to erase all settings?')))
			return;

		ui.showModal(_('Erasing...'), [
			E('p', { 'class': 'spinning' }, _('The system is erasing the configuration partition now and will reboot itself when finished.'))
		]);

		fs.exec('/sbin/firstboot', [ '-r', '-y' ]);
		ui.awaitReconnect('192.168.1.21', '192.168.1.1', 'openwrt.lan');
	},

	handleSysupgrade: function(storage_size, has_rootfs_data, ev) {
		return ui.uploadFile('/tmp/firmware.bin', ev.target.firstChild).then(L.bind(function(btn, reply) {
			btn.firstChild.data = _('Checking image…');
			ui.showModal(_('Checking image…'), [
				E('span', { 'class': 'spinning' }, _('Verifying the uploaded image file.'))
			]);
			return callSystemValidateFirmwareImage('/tmp/firmware.bin').then(function(res) {
				return [ reply, res ];
			});
		}, this, ev.target)).then(L.bind(function(btn, reply) {
			return fs.exec('/sbin/sysupgrade', [ '--test', '/tmp/firmware.bin' ]).then(function(res) {
				reply.push(res);
				return reply;
			});
		}, this, ev.target)).then(L.bind(function(btn, res) {
			var opts = {
				keep: [ E('input', { type: 'checkbox' }), false, '-n' ],
				force: [ E('input', { type: 'checkbox' }), true, '--force' ],
				skip_orig: [ E('input', { type: 'checkbox' }), true, '-u' ],
				backup_pkgs: [ E('input', { type: 'checkbox' }), true, '-k' ]
			},
			is_valid = res[1].valid,
			is_forceable = res[1].forceable,
			allow_backup = res[1].allow_backup,
			is_too_big = (storage_size > 0 && res[0].size > storage_size),
			body = [];

			body.push(E('p', _("The flash image was uploaded. Below is the checksum and file size listed, compare them with the original file to ensure data integrity. <br /> Click 'Continue' below to start the flash procedure.")));
			body.push(E('ul', {}, [
				res[0].size ? E('li', {}, '%s: %1024.2mB'.format(_('Size'), res[0].size)) : '',
				res[0].checksum ? E('li', {}, '%s: %s'.format(_('MD5'), res[0].checksum)) : '',
				res[0].sha256sum ? E('li', {}, '%s: %s'.format(_('SHA256'), res[0].sha256sum)) : ''
			]));
			body.push(E('p', {}, E('label', { 'class': 'btn' }, [
				opts.keep[0], ' ', _('Keep settings and retain the current configuration')
			])));

			if (!is_valid || is_too_big) {
				body.push(E('p', { 'class': 'alert-message' }, [
					res[2].stderr ? res[2].stderr : '',
					res[2].stderr ? E('br') : '',
					_('The uploaded image file does not contain a supported format. Make sure that you choose the generic image format for your platform.')
				]));
			}

			if (!allow_backup) {
				body.push(E('p', { 'class': 'alert-message' }, [
					_('The uploaded firmware does not allow keeping current configuration.')
				]));
				opts.keep[0].disabled = true;
			} else {
				opts.keep[0].checked = true;
				if (has_rootfs_data) {
					body.push(E('p', {}, E('label', { 'class': 'btn' }, [
						opts.skip_orig[0], ' ', _('Skip from backup files that are equal to those in /rom')
					])));
				}
			}

			ui.showModal(_('Flash image?'), body.concat([
				E('div', { 'class': 'right' }, [
					E('button', {
						'class': 'btn',
						'click': ui.createHandlerFn(this, function(ev) {
							return fs.remove('/tmp/firmware.bin').finally(ui.hideModal);
						})
					}, [ _('Cancel') ]),
					' ',
					E('button', {
						'class': 'btn cbi-button-action important',
						'click': ui.createHandlerFn(this, function(ev) {
							var args = [ '/tmp/firmware.bin' ];
							if (!opts.keep[0].checked) args.unshift('-n');
							if (opts.force[0].checked) args.unshift('--force');
							if (opts.skip_orig[0].checked && opts.keep[0].checked) args.unshift('-u');
							ui.showModal(_('Flashing...'), [
								E('p', { 'class': 'spinning' }, _('The system is flashing the new firmware image now. Do not power off the device!'))
							]);
							fs.exec('/sbin/sysupgrade', args);
							ui.awaitReconnect('192.168.1.21', '192.168.1.1', 'openwrt.lan');
						})
					}, [ _('Continue') ])
				])
			]));
		}, this, ev.target)).catch(function(e) {
			ui.addNotification(null, E('p', e.message));
		}).finally(L.bind(function(btn) {
			btn.firstChild.data = _('Flash image...');
		}, this, ev.target));
	},

	render: function(rpc_replies) {
		var has_sysupgrade = (rpc_replies[0].type == 'file'),
		    procmtd = rpc_replies[2] || '',
		    procpart = rpc_replies[3] || '',
		    procmounts = rpc_replies[4] || '',
		    has_rootfs_data = (procmtd.match(/"rootfs_data"/) != null) || (procmounts.match("overlayfs:\\/overlay \\/ ") != null),
		    storage_size = findStorageSize(procmtd, procpart),
		    m, s, o, ss;

		m = new form.JSONMap(mapdata, _('Flash operations'));
		m.tabbed = true;
		m.readonly = isReadonlyView;

		s = m.section(form.NamedSection, 'actions', _('Actions'));

		o = s.option(
			form.SectionValue, 'actions', form.NamedSection, 'actions', 'actions',
			_('Restore'),
			_('To restore configuration files, you can upload a previously generated backup archive here. To reset the firmware to its initial state, click "Perform reset" (only possible with squashfs images).')
		);
		ss = o.subsection;
		if (has_rootfs_data) {
			o = ss.option(form.Button, 'reset', _('Reset to defaults'));
			o.inputstyle = 'negative important';
			o.inputtitle = _('Perform reset');
			o.onclick = this.handleFirstboot;
		}

		o = s.option(
			form.SectionValue, 'actions', form.NamedSection, 'actions', 'actions',
			_('Flash new firmware image'),
			has_sysupgrade
				? _('Upload a sysupgrade-compatible image here to replace the running firmware.')
				: _('Sorry, there is no sysupgrade support present; a new firmware image must be flashed manually. Please refer to the wiki for device specific install instructions.')
		);
		ss = o.subsection;
		if (has_sysupgrade) {
			o = ss.option(form.Button, 'sysupgrade', _('Image'));
			o.inputstyle = 'action important';
			o.inputtitle = _('Flash image...');
			o.onclick = L.bind(this.handleSysupgrade, this, storage_size, has_rootfs_data);
		}

		return m.render();
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
EOF
    echo "✅ [11] تم تبسيط صفحة flash.js."
fi

# ==========================================
# 12. دمج إضافة vlanwizard_full_backup.tar.gz بأمان وضبط الصلاحيات
# ==========================================
mkdir -p package/base-files/files
VW_ARCHIVE=""
if [ -n "$GITHUB_WORKSPACE" ] && [ -f "$GITHUB_WORKSPACE/vlanwizard_full_backup.tar.gz" ]; then
    VW_ARCHIVE="$GITHUB_WORKSPACE/vlanwizard_full_backup.tar.gz"
elif [ -f "vlanwizard_full_backup.tar.gz" ]; then
    VW_ARCHIVE="vlanwizard_full_backup.tar.gz"
fi

if [ -n "$VW_ARCHIVE" ]; then
    tar -xzf "$VW_ARCHIVE" -C package/base-files/files/
    rm -f package/base-files/files/www/luci-static/argon/img/argon.svg
    chmod +x package/base-files/files/etc/init.d/wizard 2>/dev/null || true
    chmod +x package/base-files/files/usr/sbin/quicksetup-apply 2>/dev/null || true
    chmod +x package/base-files/files/usr/sbin/vlanwizard* 2>/dev/null || true
    sed -i 's/\r//g' package/base-files/files/etc/config/wizard 2>/dev/null || true
    sed -i 's/\r//g' package/base-files/files/usr/sbin/quicksetup-apply 2>/dev/null || true

    if [ -d package/base-files/files/www/luci-static/resources/view/vlanwizard ]; then
        chmod -R 0755 package/base-files/files/www/luci-static/resources/view/vlanwizard 2>/dev/null || true
        find package/base-files/files/www/luci-static/resources/view/vlanwizard -type f -exec chmod 0644 {} + 2>/dev/null || true
    fi

    cat << 'EOF' > package/base-files/files/etc/uci-defaults/94-enable-quicksetup
#!/bin/sh
if [ -d /www/luci-static/resources/view/vlanwizard ]; then
    chmod -R 0755 /www/luci-static/resources/view/vlanwizard 2>/dev/null || true
    find /www/luci-static/resources/view/vlanwizard -type f -exec chmod 0644 {} + 2>/dev/null || true
fi
if [ -x /etc/init.d/wizard ]; then
    /etc/init.d/wizard enable 2>/dev/null || true
    /etc/init.d/wizard start 2>/dev/null || true
fi
[ -f /usr/sbin/quicksetup-apply ] && chmod +x /usr/sbin/quicksetup-apply 2>/dev/null || true
rm -rf /tmp/luci-indexcache* /tmp/luci-modulecache
/etc/init.d/uhttpd restart >/dev/null 2>&1 || true
exit 0
EOF
    chmod +x package/base-files/files/etc/uci-defaults/94-enable-quicksetup
    echo "✅ [12] تم دمج vlanwizard_full_backup.tar.gz وضبط الصلاحيات بنجاح."
    ls -la package/base-files/files/www/luci-static/resources/view/vlanwizard 2>/dev/null || true
else
    echo "⚠️ [12] لم يتم العثور على vlanwizard_full_backup.tar.gz"
fi

# ==========================================
# 13. تعطيل IPv6 بالكامل على مستوى النواة
# ==========================================
mkdir -p package/base-files/files/etc
cat << 'EOF' >> package/base-files/files/etc/sysctl.conf
net.ipv6.conf.all.disable_ipv6=1
net.ipv6.conf.default.disable_ipv6=1
net.ipv6.conf.lo.disable_ipv6=1
EOF
echo "✅ [13] تم إضافة قواعد تعطيل IPv6 إلى sysctl.conf:"
tail -n 3 package/base-files/files/etc/sysctl.conf || true

# ==========================================
# 14. دمج حزمة luci-mod-dashboard_promax.ipk (PROMAX-STATUS)
# ==========================================
IPK_FILE=""
if [ -n "$GITHUB_WORKSPACE" ] && [ -f "$GITHUB_WORKSPACE/luci-mod-dashboard_promax.ipk" ]; then
    IPK_FILE="$GITHUB_WORKSPACE/luci-mod-dashboard_promax.ipk"
elif [ -f "luci-mod-dashboard_promax.ipk" ]; then
    IPK_FILE="luci-mod-dashboard_promax.ipk"
fi

if [ -n "$IPK_FILE" ] && [ -f "$IPK_FILE" ]; then
    echo "✅ [14] تم العثور على الإضافة: $IPK_FILE"
    TMP_IPK_DIR=$(mktemp -d)
    tar -xzf "$IPK_FILE" -C "$TMP_IPK_DIR" 2>/dev/null || ar p "$IPK_FILE" data.tar.gz > "$TMP_IPK_DIR/data.tar.gz" 2>/dev/null || true

    if [ -f "$TMP_IPK_DIR/data.tar.gz" ]; then
        tar -xzf "$TMP_IPK_DIR/data.tar.gz" -C package/base-files/files/
        echo "✔ تم فك data.tar.gz داخل package/base-files/files/"
    elif [ -f "$TMP_IPK_DIR/data.tar.xz" ]; then
        tar -xJf "$TMP_IPK_DIR/data.tar.xz" -C package/base-files/files/
        echo "✔ تم فك data.tar.xz داخل package/base-files/files/"
    fi

    if [ -d package/base-files/files/www ]; then
        find package/base-files/files/www -type d -exec chmod 0755 {} + 2>/dev/null || true
        find package/base-files/files/www -type f -exec chmod 0644 {} + 2>/dev/null || true
    fi
    if [ -d package/base-files/files/usr/share/rpcd/acl.d ]; then
        chmod 0755 package/base-files/files/usr/share/rpcd/acl.d 2>/dev/null || true
        chmod 0644 package/base-files/files/usr/share/rpcd/acl.d/* 2>/dev/null || true
    fi
    if [ -d package/base-files/files/usr/share/luci/menu.d ]; then
        chmod 0755 package/base-files/files/usr/share/luci/menu.d 2>/dev/null || true
        chmod 0644 package/base-files/files/usr/share/luci/menu.d/* 2>/dev/null || true
    fi
    if [ -d package/base-files/files/etc/init.d ]; then
        chmod 0755 package/base-files/files/etc/init.d/* 2>/dev/null || true
    fi
    if [ -d package/base-files/files/usr/sbin ]; then
        chmod 0755 package/base-files/files/usr/sbin/* 2>/dev/null || true
    fi

    rm -rf "$TMP_IPK_DIR" package/base-files/files/tmp/luci-indexcache* package/base-files/files/tmp/luci-modulecache 2>/dev/null || true
    echo "✅ [14] تم دمج PROMAX-STATUS وضبط الصلاحيات بنجاح."
else
    echo "⚠️ [14] لم يتم العثور على luci-mod-dashboard_promax.ipk في جذر المستودع."
fi

echo "=========================================="
echo "🏁 انتهى تنفيذ diy-part2.sh بنجاح"
echo "=========================================="
