#!/bin/bash
# Run one scheduled TradingAgents job and report it to healthchecks.io.
#
# Usage (from a launchd plist):
#   run_job.sh <check-name> <command> [args...]
#
# <check-name> picks the ping URL from ~/.config/tradingagents/healthchecks.env:
#   HC_URL_weekly=https://hc-ping.com/<uuid>
#   HC_URL_friday_refresh=https://hc-ping.com/<uuid>
# The file is not in the repo; the URLs are private. With no URL set the job
# still runs, it just isn't reported.
#
# Pings: /start before the run, then /<exit code> after it. healthchecks.io
# alerts (Discord #alerts) when a run fails, runs too long, or never starts,
# so a job that launchd can't even launch (e.g. the ~/Documents privacy block)
# is still caught.
set -u

name="${1:?usage: run_job.sh <check-name> <command> [args...]}"
shift

repo="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$repo" || exit 78

env_file="${TRADINGAGENTS_HC_ENV:-$HOME/.config/tradingagents/healthchecks.env}"
# shellcheck disable=SC1090
[ -r "$env_file" ] && . "$env_file"
var="HC_URL_${name//-/_}"
url="${!var:-}"

ping() {
    [ -n "$url" ] || return 0
    curl -fsS -m 10 --retry 3 -o /dev/null "$url/$1" || echo "[run_job] ping $1 failed" >&2
}

echo "[run_job] $(date '+%Y-%m-%d %H:%M:%S %Z') start $name in $repo"
ping start
"$@"
rc=$?
echo "[run_job] $(date '+%Y-%m-%d %H:%M:%S %Z') end $name exit=$rc"
ping "$rc"
exit "$rc"
