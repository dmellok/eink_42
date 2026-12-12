#!/usr/bin/env bash
# Read-only information dump from an Avalue EPD-42S/EPD-42T over ADB.
#
# Usage:  scripts/collect-device-info.sh [-s <adb-serial>] [--pull-framework]
#
# Writes into device-dumps/<serial>-<timestamp>/ (git-ignored: it contains MAC
# addresses and other identifiers). Changes nothing on the device: every command
# only reads. --pull-framework also copies framework.jar and Avalue's demo APKs
# so you can decompile the View.invalidate(int mode) patch locally.
set -euo pipefail

ADB=(adb)
PULL_FRAMEWORK=0
while [ $# -gt 0 ]; do
  case "$1" in
    -s) ADB=(adb -s "$2"); shift 2 ;;
    --pull-framework) PULL_FRAMEWORK=1; shift ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

command -v adb >/dev/null || { echo "adb not found (macOS: brew install android-platform-tools)" >&2; exit 1; }
"${ADB[@]}" get-state >/dev/null 2>&1 || { echo "no device: check 'adb devices' and accept the RSA prompt on screen" >&2; exit 1; }

SERIAL=$("${ADB[@]}" get-serialno | tr -cd '[:alnum:]._-')
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/device-dumps/${SERIAL}-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"
echo "Writing to $OUT"

# run <name> <shell command...>: run a read-only command on the device and save its output
run() {
  local name="$1"; shift
  "${ADB[@]}" shell "$*" < /dev/null > "$OUT/$name.txt" 2>&1 || true
  printf '  %-28s %6s lines\n' "$name" "$(wc -l < "$OUT/$name.txt" | tr -d ' ')"
}

echo "== system"
run version            'cat /proc/version'
run cmdline            'cat /proc/cmdline'
run getprop            'getprop'
run id                 'id'
run uptime             'cat /proc/uptime; uptime'
run cpuinfo            'cat /proc/cpuinfo'
run meminfo            'cat /proc/meminfo'
run heap               'getprop dalvik.vm.heapsize; getprop dalvik.vm.heapgrowthlimit; getprop dalvik.vm.heapstartsize'

echo "== storage / waveform"
run partitions         'cat /proc/partitions'
run mounts             'cat /proc/mounts'
run df                 'df'
run waveform_ls        'ls -la /lib/firmware/imx/epdc/ /lib/firmware/imx/epdc/waveform/'
run wfver              'cat /lib/firmware/imx/epdc/waveform/wfver.txt'

echo "== display"
run wm                 'wm size; wm density'
run fb                 'cat /sys/class/graphics/fb0/name /sys/class/graphics/fb0/virtual_size /sys/class/graphics/fb0/bits_per_pixel /sys/class/graphics/fb0/rotate 2>/dev/null'
run dumpsys_display    'dumpsys display | head -80'

echo "== network / wifi"
run net_ifaces         'ls -la /sys/class/net/; netcfg'
run ip_addr            'ip addr; ip rule; ip route show table all | head -60'
run dns                'getprop net.dns1; getprop net.dns2; getprop dhcp.eth0.ipaddress; getprop dhcp.eth0.dns1; getprop wifi.interface'
run pci                'for d in /sys/bus/pci/devices/*; do echo "$d $(cat $d/vendor) $(cat $d/device)"; done'
run modules            'lsmod; ls -la /system/lib/modules/'
run dmesg_net          'dmesg | grep -iE "rtw|rtl|8822|wlan|bcmdhd|pcie|eth0|fec" | tail -200'
run dumpsys_wifi       'dumpsys wifi | head -120'
run dumpsys_conn       'dumpsys connectivity | head -120'
run dhcpcd_conf        'cat /system/etc/dhcpcd/dhcpcd.conf'
run boot_hooks         'ls -la /system/bin/install-recovery.sh /system/etc/check_wifi_mac.sh 2>&1; cat /system/etc/check_wifi_mac.sh'

echo "== epdc / kernel log"
run dmesg_epdc         'dmesg | grep -iE "epdc|mxc_epdc|waveform|pxp" | tail -100'
run dmesg_full         'dmesg'

echo "== packages / input"
run packages           'pm list packages -f'
run disabled_packages  'pm list packages -d'
run input              'getevent -lp 2>/dev/null | head -120'
run bluetooth          'dumpsys bluetooth_manager 2>/dev/null | head -60'

if [ "$PULL_FRAMEWORK" = 1 ]; then
  echo "== pulling framework.jar and Avalue demo APKs (read-only copy)"
  mkdir -p "$OUT/framework" "$OUT/apks"
  "${ADB[@]}" pull /system/framework/framework.jar "$OUT/framework/" >/dev/null || true
  for pkg in com.example.fastpageturn com.example.Highlight com.example.concurrent com.example.myanimation; do
    path=$("${ADB[@]}" shell pm path "$pkg" 2>/dev/null | tr -d '\r' | sed -n 's/^package://p' | head -1)
    [ -n "$path" ] && "${ADB[@]}" pull "$path" "$OUT/apks/$pkg.apk" >/dev/null && echo "  pulled $pkg"
  done
fi

echo
echo "Quick summary:"
echo "  kernel : $(tr -d '\r' < "$OUT/version.txt")"
echo "  build  : $(grep -m1 'ro.build.display.id' "$OUT/getprop.txt" | tr -d '\r')"
echo "  wfver  : $(tr -d '\r' < "$OUT/wfver.txt" | head -1)"
echo "  ifaces : $(tr -d '\r' < "$OUT/net_ifaces.txt" | grep -oE '(eth|wlan|p2p)[0-9]+' | sort -u | tr '\n' ' ')"
echo "  pci    : $(tr -d '\r' < "$OUT/pci.txt" | awk '{print $2":"$3}' | tr '\n' ' ')   (10ec:b822 = RTL8822BE)"
echo
echo "Compare the kernel line with docs/08-firmware-analysis.md, and wfver with docs/07 before reflashing anything."
