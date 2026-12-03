#!/usr/bin/env bash
# Copyright (c) 2026 an
# SPDX-License-Identifier: GPL-3.0-only
# Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).
#
# One-command cast to a Ninebot 5-inch dash — no IPA, no Xcode.
# Same pipeline as the iOS app: render -> H.264 -> KCP/UDP -> dash.
#
#   Tools/cast.sh 192.168.1.1                 # EVA cockpit, 30 fps
#   Tools/cast.sh 192.168.1.1 warp            # any registered theme id
#   Tools/cast.sh 192.168.1.1 evacockpit 25
#
# EVA knobs (env or extra args):
#   EVA_WARP_THRESHOLD=45  EVA_CRITICAL_THRESHOLD=100  EVA_IMPACT_FLASH=on|off
#   Tools/cast.sh 192.168.1.1 evacockpit 30 --eva-critical 90 --eva-warp 40

set -euo pipefail

IP="${1:-}"
THEME="${2:-evacockpit}"
FPS="${3:-30}"
shift $(( $# > 3 ? 3 : $# )) || true
EXTRA=("$@")

usage() {
  cat <<'EOF'
usage: Tools/cast.sh <dash-ip> [theme] [fps] [--eva-* flags]

  <dash-ip>   the instrument's IP on the same Wi-Fi / hotspot, e.g. 192.168.1.1
  theme       registered theme id (default: evacockpit)
  fps         target frame rate (default: 30)

EVA tuning flags (optional):
  --eva-warp <kmh>        warp tunnel start speed        (default 45)
  --eva-critical <kmh>    emergency suite trigger speed  (default 100)
  --eva-impact <on|off>   2-frame manga impact flash     (default on)

Notes:
  * The dash must be on the same network as this Mac.
  * The preview console keeps running at http://127.0.0.1:9888 while casting,
    so you can watch the exact frames being sent.
  * If your Mac uses an HTTP proxy, add 127.0.0.1 to the proxy bypass list.
EOF
}

if [[ -z "$IP" || "$IP" == "-h" || "$IP" == "--help" ]]; then
  usage
  [[ -z "$IP" ]] && exit 1 || exit 0
fi

if ! [[ "$IP" =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$ ]]; then
  echo "error: '$IP' is not an IPv4 address" >&2
  usage
  exit 1
fi

IFS='.' read -r _o1 _o2 _o3 _o4 <<< "$IP"
if (( 10#${_o1} > 255 || 10#${_o2} > 255 || 10#${_o3} > 255 || 10#${_o4} > 255 )); then
  echo "error: '$IP' has an octet above 255" >&2
  exit 1
fi

if ! [[ "$FPS" =~ ^[0-9]+$ ]]; then
  echo "error: fps must be an integer" >&2
  exit 1
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

BIN="$ROOT/.build/debug/NinebotDashPreview"
if [[ ! -x "$BIN" ]]; then
  echo "[cast] building NinebotDashPreview…"
  swift build >/dev/null
fi

if [[ ! -x "$BIN" ]]; then
  echo "error: build failed, run 'swift build' to see why" >&2
  exit 1
fi

LOCAL_IP="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo '未检测到')"

cat <<EOF
[cast] Mac 本地 IP : $LOCAL_IP
[cast] 仪表目标 IP : $IP
[cast] 主题 / 帧率  : $THEME / $FPS fps
[cast] 本地预览台  : http://127.0.0.1:9888  （浏览器可直接看，注意代理绕过）
[cast] 按 Ctrl-C 停止推流
EOF

exec "$BIN" --theme "$THEME" --fps "$FPS" --target "$IP" --port 9888 "${EXTRA[@]}"
