#!/bin/sh
# Capture launcher errors and collect read-only evidence during the first 15 minutes.
# Install as /data/campus-login/run.sh and invoke this wrapper from cron.
set -u
umask 077
BASE_DIR="${BASE_DIR:-/data/campus-login}"
RUNTIME_LOG="$BASE_DIR/runtime.log"
mkdir -p "$BASE_DIR" || exit 1
if [ -f "$RUNTIME_LOG" ]; then
  size=$(wc -c < "$RUNTIME_LOG")
  [ "$size" -le 262144 ] || mv -f "$RUNTIME_LOG" "$RUNTIME_LOG.1"
fi
exec >> "$RUNTIME_LOG" 2>&1

stamp() { printf '[%s] %s\n' "$(date '+%F %T')" "$*"; }
UPTIME_SECONDS=$(cut -d. -f1 /proc/uptime 2>/dev/null || echo 0)
BOOT_ID=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null || echo unknown)
stamp "runner_start uptime=${UPTIME_SECONDS}s boot_id=$BOOT_ID"

diagnostics() (
  # The config is sourced only in this subshell; credentials are never printed.
  . "$BASE_DIR/config" || exit 1
  stamp "boot_network: IPv4 addresses and routes"
  ip -4 addr show 2>&1
  ip -4 route 2>&1
  STATUS_URL=$(printf '%s\n' "$PORTAL_PAGE" | sed -n 's@^\(https\?://[^/]*\).*@\1/@p')
  if [ -n "$STATUS_URL" ]; then
    rm -f /tmp/campus-diag-status.html /tmp/campus-diag-status.err
    STATUS_CODE=$(curl -m 3 -sS -w '%{http_code}' -o /tmp/campus-diag-status.html "$STATUS_URL" 2>/tmp/campus-diag-status.err)
    STATUS_RC=$?
    STATUS_MARKER=$(grep -o 'Dr.COMWebLoginID_[0-9]*\.htm' /tmp/campus-diag-status.html 2>/dev/null | head -1)
    STATUS_ERR=$(head -1 /tmp/campus-diag-status.err 2>/dev/null)
    stamp "portal_status: curl_exit=$STATUS_RC http=$STATUS_CODE marker=${STATUS_MARKER:-unknown} err=${STATUS_ERR:-none}"
  fi
  HTTPS_CODE=$(curl -m 3 -sS -w '%{http_code}' -o /dev/null https://www.baidu.com 2>/tmp/campus-diag-https.err)
  HTTPS_RC=$?
  HTTPS_ERR=$(head -1 /tmp/campus-diag-https.err 2>/dev/null)
  stamp "independent_https: curl_exit=$HTTPS_RC http=$HTTPS_CODE err=${HTTPS_ERR:-none}"
  stamp "diagnostics_end (observations only; login decisions use the original script)"
)

if [ "${1:-}" = --diagnostics-only ]; then
  diagnostics
  exit "$?"
fi
if [ "$UPTIME_SECONDS" -lt 900 ]; then
  diagnostics
fi
"$BASE_DIR/login.sh"
RESULT=$?
stamp "runner_exit=$RESULT uptime=$(cut -d. -f1 /proc/uptime 2>/dev/null || echo unknown)s"
exit "$RESULT"
