#!/usr/bin/env bash
# Tests for bin/as-root with stubbed pkexec / osascript / uname. Never runs anything as root.
# Run: bash tests/as-root.test.sh
# shellcheck disable=SC2015,SC2016  # pass||fail one-liners are intended; $(...) is meant literally
set -u
here=$(cd "$(dirname "$0")" && pwd)
AS_ROOT="$here/../plugins/secret-prompt/bin/as-root"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
stubs="$tmp/stubs"; mkdir -p "$stubs"
fails=0
pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; fails=$((fails+1)); }

# Stubs record their argv one per line (NUL-free args only) and exit with $STUB_RC.
for s in pkexec osascript; do
  cat > "$stubs/$s" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$@" > "$tmp/$s.args"
exit \${STUB_RC:-0}
EOF
done
cat > "$stubs/uname" <<'EOF'
#!/usr/bin/env bash
echo "${STUB_OS:-Linux}"
EOF
chmod +x "$stubs"/*

run() { env "$@" PATH="$stubs:$PATH" "$AS_ROOT" "${ARGS[@]}" > "$tmp/out" 2>&1; echo $? > "$tmp/rc"; }
rc() { cat "$tmp/rc"; }

# [GREEN] plain call: pkexec gets --disable-internal-agent --keep-cwd <abs path> <args>
ARGS=(id -u); rm -f "$tmp/pkexec.args"; run DISPLAY=:0
expected=$(printf '%s\n' --disable-internal-agent --keep-cwd "$(command -v id)" -u)
[ "$(rc)" = 0 ] && [ "$(cat "$tmp/pkexec.args")" = "$expected" ] && pass "linux argv" || fail "linux argv: $(cat "$tmp/out")"

# [EDGE] nasty args pass through byte-identical
nasty=('a b' "it's" '"q"' '$(touch /tmp/pwned)' 'x;y' '*' '')
ARGS=(echo "${nasty[@]}"); run DISPLAY=:0
expected=$(printf '%s\n' --disable-internal-agent --keep-cwd "$(command -v echo)" "${nasty[@]}")
[ "$(cat "$tmp/pkexec.args")" = "$expected" ] && pass "linux nasty args literal" || fail "linux nasty args"

# [RED] no display: pkexec never called
ARGS=(id); rm -f "$tmp/pkexec.args"; run -u DISPLAY -u WAYLAND_DISPLAY
[ "$(rc)" = 3 ] && [ ! -e "$tmp/pkexec.args" ] && grep -q "no desktop session" "$tmp/out" && pass "no display" || fail "no display: rc=$(rc)"

# [EDGE] cancel (126) -> clear message
ARGS=(id); run DISPLAY=:0 STUB_RC=126
[ "$(rc)" = 126 ] && grep -q cancelled "$tmp/out" && pass "cancel 126" || fail "cancel 126"

# [RED] no agent (127) -> hint
ARGS=(id); run DISPLAY=:0 STUB_RC=127
[ "$(rc)" = 127 ] && grep -q "authentication agent" "$tmp/out" && pass "no agent 127" || fail "no agent 127"

# [EDGE] command's own exit code passes through
ARGS=(id); run DISPLAY=:0 STUB_RC=4
[ "$(rc)" = 4 ] && pass "exit code passthrough" || fail "exit code passthrough: rc=$(rc)"

# [RED] unknown command
ARGS=(no-such-cmd-xyz); run DISPLAY=:0
[ "$(rc)" = 127 ] && grep -q "command not found" "$tmp/out" && pass "unknown command" || fail "unknown command"

# [EDGE] macOS path: osascript gets the args as separate argv items (no string building in bash)
ARGS=(echo "${nasty[@]}"); run STUB_OS=Darwin
expected=$(printf '%s\n' - "$(command -v echo)" "${nasty[@]}")
[ "$(cat "$tmp/osascript.args")" = "$expected" ] && pass "mac argv literal" || fail "mac argv: $(cat "$tmp/osascript.args")"

# [RED] unsupported OS
ARGS=(id); run STUB_OS=FreeBSD
[ "$(rc)" = 3 ] && pass "unsupported os" || fail "unsupported os"

[ "$fails" = 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
