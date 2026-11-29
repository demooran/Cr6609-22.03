#!/usr/bin/env bash
#
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After Update feeds)
#

# ==========================================
# 1. توحيد حزمة wpad-mesh-wolfssl و lldpd قبل ضبط الإعدادات
# ==========================================
./scripts/feeds update packages luci >/dev/null 2>&1 || true
./scripts/feeds install wpad-mesh-wolfssl lldpd luci-app-lldpd >/dev/null 2>&1 || true

if [ -f .config ]; then
    sed -i '/CONFIG_PACKAGE_wpad/d; /# CONFIG_PACKAGE_wpad/d; /CONFIG_PACKAGE_lldpd/d; /CONFIG_PACKAGE_luci-app-lldpd/d; /CONFIG_PACKAGE_libwolfssl/d; /CONFIG_PACKAGE_libustream-wolfssl/d' .config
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
CONFIG_PACKAGE_libwolfssl=y
CONFIG_PACKAGE_libustream-wolfssl=y
CONFIG_PACKAGE_wpad-mesh-wolfssl=y
CONFIG_PACKAGE_lldpd=y
CONFIG_PACKAGE_luci-app-lldpd=y
EOF
    make defconfig >/dev/null 2>&1 || true
    echo "✅ تم توحيد wpad-mesh-wolfssl و lldpd بنجاح."
fi

# ==========================================
# 2. تعيين اسم الجهاز (Hostname)
# ==========================================
if [ -f package/base-files/files/bin/config_generate ]; then
    sed -i 's/OpenWrt/PROMAX/g; s/ImmortalWrt/PROMAX/g' package/base-files/files/bin/config_generate
fi

# ==========================================
# 3. تفعيل الراديو افتراضياً في mac80211.sh
# ==========================================
WIFI_FILE="package/kernel/mac80211/files/lib/wifi/mac80211.sh"
if [ -f "$WIFI_FILE" ]; then
    sed -i 's/disabled=1/disabled=0/g' "$WIFI_FILE"
fi

# ==========================================
# 4. إعداد وضع Access Point والجسر br-lan بأمان مع الميكروتك و VLANs
# ==========================================
mkdir -p package/base-files/files/etc/uci-defaults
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
uci set network.lan.ipaddr='192.168.1.20'
uci set network.lan.netmask='255.255.255.0'
uci set network.lan.dns='8.8.8.8 1.1.1.1'
uci -q delete network.lan.gateway

uci -q set wireless.default_radio0.isolate='1'
uci -q set wireless.default_radio0.disassoc_low_ack='0'
uci -q set wireless.default_radio0.ssid='promax'
uci -q set wireless.default_radio0.encryption='none'

if uci -q get wireless.default_radio1 >/dev/null 2>&1; then
    uci -q set wireless.default_radio1.isolate='1'
    uci -q set wireless.default_radio1.disassoc_low_ack='0'
    uci -q set wireless.default_radio1.ssid='promax_5G'
    uci -q set wireless.default_radio1.encryption='none'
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

# ==========================================
# 5. ضبط الدولة والقدرة للواي فاي بشكل آمن بعد الإقلاع
# ==========================================
cat << 'EOF' > package/base-files/files/etc/uci-defaults/98-fix-wifi-country-power
#!/bin/sh
if uci -q get wireless.@wifi-device[0] >/dev/null 2>&1; then
    uci set wireless.@wifi-device[0].disabled='0'
    uci set wireless.@wifi-device[0].country='PA'
    uci set wireless.@wifi-device[0].txpower='27'
fi
if uci -q get wireless.@wifi-device[1] >/dev/null 2>&1; then
    uci set wireless.@wifi-device[1].disabled='0'
    uci set wireless.@wifi-device[1].country='PA'
    uci set wireless.@wifi-device[1].txpower='27'
fi
uci commit wireless
exit 0
EOF
chmod +x package/base-files/files/etc/uci-defaults/98-fix-wifi-country-power

# ==========================================
# 6. تعطيل الخدمات غير المطلوبة في وضع AP
# ==========================================
cat << 'EOF' > package/base-files/files/etc/uci-defaults/97-disable-router-services
#!/bin/sh
/etc/init.d/firewall disable 2>/dev/null || true
/etc/init.d/eoip disable 2>/dev/null || true
/etc/init.d/mwan3 disable 2>/dev/null || true
/etc/init.d/odhcpd disable 2>/dev/null || true
/etc/init.d/dnsmasq disable 2>/dev/null || true
exit 0
EOF
chmod +x package/base-files/files/etc/uci-defaults/97-disable-router-services

# ==========================================
# 7. ضبط مستودعات opkg على HTTP لنسخة 22.03.7
# ==========================================
cat << 'EOF' > package/base-files/files/etc/uci-defaults/96-fix-opkg-http
#!/bin/sh
if [ -f /etc/opkg/distfeeds.conf ]; then
    sed -i 's|https://|http://|g; s|/releases/22\.03-SNAPSHOT/|/releases/22.03.7/|g' /etc/opkg/distfeeds.conf
fi
exit 0
EOF
chmod +x package/base-files/files/etc/uci-defaults/96-fix-opkg-http

# ==========================================
# 8. تفعيل ثيم Argon ودمج الخلفية و argon.svg داخل حزمة الثيم
# ==========================================
if [ -f .config ] && ! grep -q "^CONFIG_PACKAGE_luci-theme-argon=y" .config; then
    echo "CONFIG_PACKAGE_luci-theme-argon=y" >> .config
fi

mkdir -p package/base-files/files/www/luci-static/argon/background/
if [ -n "$GITHUB_WORKSPACE" ] && [ -f "$GITHUB_WORKSPACE/bg.jpg" ]; then
    cp -f "$GITHUB_WORKSPACE/bg.jpg" package/base-files/files/www/luci-static/argon/background/bg.jpg
    echo "✅ تم نسخ خلفية الثيم bg.jpg."
fi

if [ -n "$GITHUB_WORKSPACE" ] && [ -f "$GITHUB_WORKSPACE/argon.svg" ]; then
    for SVG_TARGET in $(find feeds package -path "*luci-theme-argon*" -name "argon.svg" 2>/dev/null); do
        cp -f "$GITHUB_WORKSPACE/argon.svg" "$SVG_TARGET"
    done
    for IMG_DIR in $(find feeds package -type d -path "*luci-theme-argon*img*" 2>/dev/null); do
        cp -f "$GITHUB_WORKSPACE/argon.svg" "$IMG_DIR/argon.svg"
    done
    rm -f package/base-files/files/www/luci-static/argon/img/argon.svg
    echo "✅ تم تحديث argon.svg داخل حزمة الثيم مباشرة."
fi

sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile 2>/dev/null || true
sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/modules/luci-base/Makefile 2>/dev/null || true

cat << 'EOF' > package/base-files/files/etc/uci-defaults/95-argon-theme
#!/bin/sh
if [ -d /www/luci-static/argon ]; then
    uci set luci.main.mediaurlbase='/luci-static/argon'
    uci -q set argon.@global[0].bing_background='0'
    uci -q set argon.@global[0].mode='normal'
    uci commit luci
    uci -q commit argon
    rm -rf /tmp/luci-*
fi
exit 0
EOF
chmod +x package/base-files/files/etc/uci-defaults/95-argon-theme

# ==========================================
# 9. تخصيص الفوتر (Footer) لثيم Argon ومنع تراكبه مع أزرار Save / Apply
# ==========================================
for FOOTER_FILE in $(find feeds package -path "*argon*" \( -name "footer.htm" -o -name "footer.ut" -o -name "footer_login.ut" \) 2>/dev/null); do
    case "$(basename "$FOOTER_FILE")" in
        footer_login.ut)
            cat << 'EOF' > "$FOOTER_FILE"
<footer class="login-footer">
        <div class="container">
                <div class="row">
                        <div class="col-lg-12 text-center">
                                <span style="color: #5e72e4; font-weight: 500;">Ahosam-wifi-770528863</span>
                        </div>
                </div>
        </div>
</footer>
{% include('themes/' + theme + '/page_scripts', { is_login: true }) %}
</body>
</html>
EOF
            ;;
        footer.ut)
            cat << 'EOF' > "$FOOTER_FILE"
</div>
<footer class="mobile-hide" style="position: static !important; clear: both !important; text-wrap: auto; margin-top: 24px; padding-bottom: 12px; z-index: 1 !important;">
	<div class="footer-content" style="display: flex; flex-wrap: wrap; gap: 0.5em; justify-content: end;">
		<span style="color: #5e72e4; font-weight: 500;">Ahosam-wifi-770528863</span>
	</div>
</footer>
<style>
.cbi-page-actions {
	position: relative !important;
	z-index: 50 !important;
	margin-bottom: 24px !important;
}
footer, .footer, #footer, .argon-footer {
	position: static !important;
	z-index: 1 !important;
	clear: both !important;
}
</style>
</main>
</div>
</div>
</body>
</html>
EOF
            ;;
        footer.htm)
            cat << 'EOF' > "$FOOTER_FILE"
<%#
 Argon theme footer
-%>
</div>
<footer class="mobile-hide" style="position: static !important; clear: both !important; text-wrap: auto; margin-top: 24px; padding-bottom: 12px; z-index: 1 !important;">
	<div class="footer-content" style="display: flex; flex-wrap: wrap; gap: 0.5em; justify-content: end;">
		<span style="color: #5e72e4; font-weight: 500;">Ahosam-wifi-770528863</span>
	</div>
</footer>
<style>
.cbi-page-actions {
	position: relative !important;
	z-index: 50 !important;
	margin-bottom: 24px !important;
}
footer, .footer, #footer, .argon-footer {
	position: static !important;
	z-index: 1 !important;
	clear: both !important;
}
</style>
</main>
</div>
</div>
</body>
</html>
EOF
            ;;
    esac
    echo "✅ تم تخصيص الفوتر في: $FOOTER_FILE"
done

# ==========================================
# 10. إزالة تبويبات وصفحات SSH و SSH-Keys و HTTP(S) Access و Argon Config و Software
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
    echo "✅ تم حذف تبويبات SSH و SSH-Keys و HTTP(S) Access من قائمة LuCI."
fi

for MENU_FILE in $(find feeds/luci package -path "*/root/usr/share/luci/menu.d/*.json" 2>/dev/null); do
    case "$(basename "$MENU_FILE")" in
        *argon*config*.json|*opkg*.json|*packages*.json)
            rm -f "$MENU_FILE"
            echo "✅ تم حذف ملف قائمة: $MENU_FILE"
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
        echo "✅ تم إخفاء العناصر المستهدفة من: $MENU_FILE"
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
# 11. تخصيص معلومات النظام في 10_system.js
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

		var customTag = 'Ahosam-wifi-770528863';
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
fi

# ==========================================
# 12. تبسيط صفحة Backup / Flash Firmware وإبقاء Restore و Flash image فقط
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
fi

# ==========================================
# 13. دمج إضافة quicksetup_backup.tar.gz بأمان
# ==========================================
mkdir -p package/base-files/files
if [ -n "$GITHUB_WORKSPACE" ] && [ -f "$GITHUB_WORKSPACE/quicksetup_backup.tar.gz" ]; then
    tar -xzf "$GITHUB_WORKSPACE/quicksetup_backup.tar.gz" -C package/base-files/files/
    rm -f package/base-files/files/www/luci-static/argon/img/argon.svg
    chmod +x package/base-files/files/etc/init.d/wizard 2>/dev/null || true
    chmod +x package/base-files/files/usr/sbin/quicksetup-apply 2>/dev/null || true
    sed -i 's/\r//g' package/base-files/files/usr/sbin/quicksetup-apply 2>/dev/null || true

    cat << 'EOF' > package/base-files/files/etc/uci-defaults/94-enable-quicksetup
#!/bin/sh
if [ -x /etc/init.d/wizard ]; then
    /etc/init.d/wizard enable 2>/dev/null || true
    /etc/init.d/wizard start 2>/dev/null || true
fi
[ -f /usr/sbin/quicksetup-apply ] && chmod +x /usr/sbin/quicksetup-apply 2>/dev/null || true
rm -rf /tmp/luci-indexcache /tmp/luci-modulecache
exit 0
EOF
    chmod +x package/base-files/files/etc/uci-defaults/94-enable-quicksetup
    echo "✅ تم دمج quicksetup_backup.tar.gz بنجاح."
fi

# ==========================================
# 14. إضاءة LEDs بعد الإقلاع بأمان (دون تعديل ملفات DTS)
# ==========================================
mkdir -p package/base-files/files/usr/bin
cat << 'EOF' > package/base-files/files/usr/bin/promax-led-boot.sh
#!/bin/sh

LED_Y1="yellow:sys"
LED_Y2="yellow:net"
LED_B1="blue:sys"
LED_B2="blue:net"

set_brightness() {
    local led="$1"
    local val="$2"
    [ -d "/sys/class/leds/$led" ] || return 0
    if [ -f "/sys/class/leds/$led/trigger" ] && [ "$val" = "0" ]; then
        echo "none" > "/sys/class/leds/$led/trigger" 2>/dev/null || true
    fi
    if [ -f "/sys/class/leds/$led/brightness" ]; then
        echo "$val" > "/sys/class/leds/$led/brightness" 2>/dev/null || true
    fi
}

(
    sleep 3
    set_brightness "$LED_Y2" 0
    set_brightness "$LED_Y1" 0
    if [ -d "/sys/class/leds/$LED_B1" ]; then
        if [ -f "/sys/class/leds/$LED_B1/trigger" ]; then
            echo "default-on" > "/sys/class/leds/$LED_B1/trigger" 2>/dev/null || true
        fi
        MAX_B1=$(cat "/sys/class/leds/$LED_B1/max_brightness" 2>/dev/null || echo 255)
        set_brightness "$LED_B1" "$MAX_B1"
    fi
    set_brightness "$LED_B2" 0
) >/dev/null 2>&1 &
exit 0
EOF
chmod +x package/base-files/files/usr/bin/promax-led-boot.sh

if [ -f package/base-files/files/etc/rc.local ]; then
    if ! grep -q "promax-led-boot.sh" package/base-files/files/etc/rc.local; then
        sed -i '/exit 0/i /usr/bin/promax-led-boot.sh' package/base-files/files/etc/rc.local
    fi
fi
