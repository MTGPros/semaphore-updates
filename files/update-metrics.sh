#!/bin/sh
# Count pending package updates and write them where Alloy can read them.
set -u
export LC_ALL=C PATH=/usr/sbin:/usr/bin:/sbin:/bin
out="${METRICS_DIR:-/var/lib/update-metrics}/updates.prom"

# Record when the package lists were last refreshed, so stale data is noticed.
stamp="${out%/*}/last-refresh"
if apt-get update -qq >/dev/null 2>&1; then date +%s > "$stamp"; fi
last=$(cat "$stamp" 2>/dev/null || echo 0)

# Same rules as the update playbook: never removes installed packages.
plan=$(apt-get -s -o Debug::NoLocking=1 upgrade --with-new-pkgs 2>/dev/null) || exit 1
total=$(printf '%s\n' "$plan" | grep -c '^Inst ')
security=$(printf '%s\n' "$plan" | grep '^Inst ' | grep -ci -- '-security')
reboot=0; [ -e /var/run/reboot-required ] && reboot=1

tmp=$(mktemp "$out.XXXXXX") || exit 1
cat > "$tmp" <<EOF
# TYPE apt_updates_pending gauge
apt_updates_pending $total
# TYPE apt_security_updates_pending gauge
apt_security_updates_pending $security
# TYPE apt_reboot_required gauge
apt_reboot_required $reboot
# TYPE apt_last_refresh_timestamp_seconds gauge
apt_last_refresh_timestamp_seconds $last
EOF
chmod 644 "$tmp"
mv "$tmp" "$out"
