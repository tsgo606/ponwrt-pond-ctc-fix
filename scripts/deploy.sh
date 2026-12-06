#!/bin/sh
# Deploy a patched airoha-pond on the ONU. Copy this script and the binary
# into the same directory, then run: sh deploy.sh
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$HERE/airoha-pond"
[ -f "$SRC" ] || { echo "put the airoha-pond binary next to this script"; exit 1; }

TS="$(date +%Y%m%d-%H%M)"
BAK="/root/airoha-pond.bak.$TS"
cp /usr/sbin/airoha-pond "$BAK"
/etc/init.d/airoha-pond stop || true
cp "$SRC" /usr/sbin/airoha-pond
chmod 755 /usr/sbin/airoha-pond
/etc/init.d/airoha-pond start

echo "deployed. rollback with:"
echo "  cp $BAK /usr/sbin/airoha-pond && /etc/init.d/airoha-pond restart"
