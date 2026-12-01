#!/usr/bin/env bash
# Offline checks with a stub `agy`. No network, no model quota.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
export AGY_BRIDGE_STATE="$T/state" PATH="$T/bin:$PATH" STUB="$T/stub"
mkdir -p "$T/bin" "$STUB" "$T/repo"

cat >"$T/bin/agy" <<'S'
#!/usr/bin/env bash
printf '%s\n' "$@" >"$STUB/args"
cat >"$STUB/stdin"
res() { printf '{"event":"result","result":%s}\n' "$1"; }
case "${STUB_MODE:-ok}" in
  decorated) res '{"status":"SUCCESS","response":"## ISSUES FOUND\n- x"}' ;;
  ok) res '{"conversation_id":"c1","status":"SUCCESS","response":"APPROVED\n"}' ;;
  issues) res '{"conversation_id":"c1","status":"SUCCESS","response":"ISSUES FOUND\n- x"}' ;;
  denied) res '{"status":"SUCCESS","response":"","denied_actions":[{"action":"command"}]}' ;;
  empty) res '{"status":"SUCCESS","response":" \n"}' ;;
  error) res '{"status":"ERROR","error":"boom"}'; exit 1 ;;
  garbage) echo "not json" ;;
  slow) sleep 60 & echo $! >"$STUB/child"; wait ;;
  stubborn) bash -c 'trap "" TERM; sleep 60' & echo $! >"$STUB/child"; wait ;;
  respawn) bash -c 'trap "sleep 60 & echo \$! >\"$STUB/late\"; exit 0" TERM; sleep 60 & wait' & echo $! >"$STUB/child"; wait ;;
esac
S
chmod +x "$T/bin/agy"
A() { bash "$HERE/scripts/agy.sh" "$@"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
has() { grep -qF -- "$2" "$1" || fail "$1 lacks: $2"; }
lacks() { ! grep -qF -- "$2" "$1" || fail "$1 must not contain: $2"; }

cd "$T/repo"
git init -q
git config user.email t@example.invalid && git config user.name t
echo base >code.txt && echo base >.env && git add -f code.txt .env && git commit -qm base
echo CHANGED >code.txt
echo SECRET-TRACKED >.env
echo UNTRACKED >new.txt
mkdir sub && echo SECRET-UNTRACKED >sub/server.pem
mkdir secrets && echo SECRET-IN-DIR >secrets/production.json
for k in id_ecdsa id_dsa .git-credentials; do echo SECRET-KEY >"sub/$k"; done

# review: plan mode, diff on stdin, secrets left out, untracked files included
A review </dev/null >"$T/out" || fail "review exit"
has "$T/out" "Status: done"
has "$STUB/args" plan
has "$STUB/stdin" CHANGED
has "$STUB/stdin" UNTRACKED
lacks "$STUB/stdin" SECRET-
[ -z "$(find "$AGY_BRIDGE_STATE" -name prompt)" ] || fail "prompt file left behind"

A review --mode auto </dev/null 2>/dev/null && fail "review accepted --mode"
A rescue --mode yolo <<<"x" 2>/dev/null && fail "rescue accepted a bad mode"
A rescue </dev/null 2>/dev/null && fail "rescue ran without a task"
A review --base nope </dev/null 2>/dev/null && fail "unknown base accepted"
AGY_BRIDGE_MAX_DIFF=abc A review </dev/null 2>/dev/null && fail "bad diff limit accepted"
# a broken or missing realpath must never turn into deleting a file outside the inbox
printf '#!/bin/sh\nexit 1\n' >"$T/bin/realpath" && chmod +x "$T/bin/realpath"
mkdir -p "$T/outside" && echo KEEP >"$T/outside/k.txt"
A inbox >/dev/null && A rescue --text-file "$T/outside/k.txt" >/dev/null 2>&1 || true
[ -e "$T/outside/k.txt" ] || fail "removed a file outside the inbox when realpath fails"
rm -f "$T/bin/realpath"
box="$(A inbox)"
echo DOT >"$box/dot.txt" && A rescue --text-file "$box/./dot.txt" >/dev/null && [ ! -e "$box/dot.txt" ] || fail "dotted inbox path not cleaned"
[ "$(stat -c %a "$box")" = 700 ] || fail "inbox is not private"
echo FROM-FILE >"$box/task.txt" && A rescue --text-file "$box/task.txt" >/dev/null
has "$STUB/stdin" FROM-FILE
[ ! -e "$box/task.txt" ] || fail "inbox file left behind"
echo KEEP >"$T/keep.txt" && A rescue --text-file "$box/../../keep.txt" >/dev/null 2>&1 || true
echo KEEP >"$T/keep.txt" && A rescue --text-file "$T/keep.txt" >/dev/null && [ -e "$T/keep.txt" ] || fail "removed a file outside the inbox"
A result ../../etc 2>/dev/null && fail "path traversal accepted"
mkdir "$T/victim"
A _worker ../../victim 2>/dev/null && fail "worker accepted a path"
[ ! -e "$T/victim/pid" ] || fail "worker wrote outside the job directory"

# task text reaches agy as data; default mode is accept-edits
# shellcheck disable=SC2016
A rescue <<<'fix "$(touch pwned)" `id`' >/dev/null
[ ! -e pwned ] || fail "task text was executed"
has "$STUB/stdin" 'touch pwned'
has "$STUB/args" accept-edits

# failures are never reported as done
for pair in denied:denied empty:error error:error garbage:error; do
  if STUB_MODE="${pair%:*}" A rescue <<<"x" >"$T/out"; then fail "${pair%:*} exited 0"; fi
  has "$T/out" "Status: ${pair#*:}"
done

# background job finishes, and cancel stops the whole process group
id="$(A rescue --background <<<"x")"
for _ in $(seq 50); do A status "$id" | grep -q "Status: done" && break; sleep 0.1; done
A status "$id" >"$T/out" && has "$T/out" "Status: done"
id="$(STUB_MODE=slow A rescue --background <<<"x")"
for _ in $(seq 50); do [ -s "$STUB/child" ] && break; sleep 0.1; done
child="$(cat "$STUB/child")"
A cancel "$id" >/dev/null
sleep 0.5
! kill -0 "$child" 2>/dev/null || fail "cancel left a child process running"
A status "$id" >"$T/out" && has "$T/out" "Status: cancelled"

rm -f "$STUB/child" "$STUB/late"
id="$(STUB_MODE=respawn A rescue --background <<<"x")"
for _ in $(seq 50); do [ -s "$STUB/child" ] && break; sleep 0.1; done
sleep 0.3
A cancel "$id" >/dev/null || fail "cancel failed with a late child"
[ -s "$STUB/late" ] || fail "late child never started"
! kill -0 "$(cat "$STUB/late")" 2>/dev/null || fail "cancel missed a process started during shutdown"

# a child that ignores SIGTERM is killed, and a foreground job can be cancelled too
rm -f "$STUB/child"
(STUB_MODE=stubborn A rescue <<<"x" >"$T/fg" 2>&1 || true) &
for _ in $(seq 50); do [ -s "$STUB/child" ] && break; sleep 0.1; done
child="$(cat "$STUB/child")"
id="$(A status | grep '\[running\]' | head -n1 | cut -d' ' -f1)"
A cancel "$id" >/dev/null || fail "could not cancel a foreground job"
wait
! kill -0 "$child" 2>/dev/null || fail "cancel left a stubborn child running"
A status "$id" >"$T/out" && has "$T/out" "Status: cancelled"

echo hidden >locked.txt && chmod 000 locked.txt
if [ ! -r locked.txt ]; then
  rm -f "$STUB/stdin"
  A review </dev/null >/dev/null 2>&1 && fail "review passed with an unreadable file"
  [ ! -e "$STUB/stdin" ] || fail "partial diff was sent"
fi
rm -f locked.txt
git init -q "$T/dep" && echo one >"$T/dep/.env" && git -C "$T/dep" add -f .env
git -C "$T/dep" -c user.name=t -c user.email=t@example.invalid commit -qm one
git -c protocol.file.allow=always submodule --quiet add "$T/dep" dep && git commit -qm submodule dep .gitmodules
echo SECRET-SUBMODULE >dep/.env && git -C dep -c user.name=t -c user.email=t@example.invalid commit -qam two
git config diff.submodule diff
A review </dev/null >/dev/null && lacks "$STUB/stdin" SECRET-
# review gate: off by default, blocks only on ISSUES FOUND, never loops
G() { printf '{"stop_hook_active":%s,"cwd":"%s"}' "${1:-false}" "$T/repo" | (cd / && A gate); }
mkdir "$T/nojq"
for b in bash dirname basename; do ln -s "$(command -v $b)" "$T/nojq/$b"; done
PATH="$T/nojq" A gate <<<'{}' || fail "disabled gate needs jq"
rm -f "$STUB/stdin"
STUB_MODE=issues G >/dev/null 2>&1 || fail "disabled gate blocked"
[ ! -e "$STUB/stdin" ] || fail "disabled gate called agy"
A setup --enable-review-gate >/dev/null
rc=0; STUB_MODE=issues G >/dev/null 2>"$T/gate" || rc=$?
[ "$rc" = 2 ] || fail "gate did not block on issues (rc=$rc)"
has "$T/gate" "ISSUES FOUND"
G >"$T/out" || fail "gate blocked an approval"
lacks "$T/out" systemMessage
for m in denied error empty; do
  STUB_MODE=$m G >"$T/out" || fail "gate blocked on $m"
  has "$T/out" "not reviewed"
done
rm -f "$STUB/stdin"
STUB_MODE=issues G true >/dev/null 2>&1 || fail "gate looped"
[ ! -e "$STUB/stdin" ] || fail "looping gate called agy"
rc=0; STUB_MODE=decorated G >/dev/null 2>"$T/gate" || rc=$?
[ "$rc" = 2 ] || fail "gate passed a decorated verdict"
has "$T/gate" "ISSUES FOUND"
AGY_BRIDGE_MAX_DIFF=5 G >"$T/out" || fail "gate blocked a truncated approval"
has "$T/out" "truncated"
rm -f "$STUB/child"
printf '{"cwd":"%s"}' "$T/repo" >"$T/hook.json"
STUB_MODE=slow bash "$HERE/scripts/agy.sh" gate <"$T/hook.json" >/dev/null 2>&1 &
hook=$!
for _ in $(seq 50); do [ -s "$STUB/child" ] && break; sleep 0.1; done
child="$(cat "$STUB/child")"
kill -TERM "$hook" && wait "$hook" || true
! kill -0 "$child" 2>/dev/null || fail "terminated gate left the review running"
A setup --disable-review-gate >/dev/null
git add -A && git commit -qm snapshot
A setup --enable-review-gate >/dev/null
printf '{"cwd":"%s"}' "$T/repo" | A gate >"$T/out" && has "$T/out" "Nothing uncommitted"
A setup --disable-review-gate >/dev/null
rm -f "$STUB/stdin"
A review </dev/null >"$T/out" && has "$T/out" "Nothing to review."
[ ! -e "$STUB/stdin" ] || fail "agy called with nothing to review"
echo "all checks passed"
