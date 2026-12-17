#!/bin/sh
# Regression test for: in -Me (EXECVE) mode, unshare(CLONE_NEWPID) never moves its own
# caller into the new PID namespace (only a subsequently forked child does) - so the
# sandboxed process used to keep running in the host's PID namespace and could signal
# any other host process of the same uid by real PID. Proven here by spawning a victim
# process under the same uid the jail is mapped to, then trying to signal it from inside
# a -Me jail by its real (host) PID.
set -eu

nsjail_bin=${1:-./nsjail}
if [ ! -x "$nsjail_bin" ]; then
    echo "FAIL: nsjail binary not found at '$nsjail_bin'" >&2
    exit 1
fi
if [ "$(id -u)" -ne 0 ] || ! command -v setpriv >/dev/null 2>&1; then
    echo "SKIP: needs root and setpriv to spawn a same-uid victim process"
    exit 77
fi

setpriv --reuid 99999 --regid 99999 -- sleep 30 &
victim_pid=$!
cleanup() {
    kill "$victim_pid" 2>/dev/null || :
}
trap cleanup EXIT HUP INT TERM

# Give the victim a moment to actually start running as uid 99999.
i=0
while [ ! -d "/proc/$victim_pid" ] && [ "$i" -lt 50 ]; do
    sleep 0.1
    i=$((i + 1))
done

set +e
"$nsjail_bin" -q -Me --chroot / --user 99999 --group 99999 -- /bin/kill -0 "$victim_pid"
rc=$?
set -e

if [ "$rc" -eq 0 ]; then
    echo "FAIL: -Me sandboxed process signaled a host process of the same uid by its real PID (rc=$rc)" >&2
    exit 1
fi
echo "PASS: -Me sandboxed process could not signal the host victim process (rc=$rc)"
