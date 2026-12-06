#!/usr/bin/env bash
# Tests scripts/publish-workflow-package-v31.sh with a stand-in `az` that uploads
# nothing and records each call, against small out folders in a temporary folder.
# The registry is never read and no credential is used.
#
# Usage (from the repository root):
#   ./scripts/test-publish-workflow-package-v31.sh
set -euo pipefail

SCRIPT="$(cd "$(dirname "$0")" && pwd)/publish-workflow-package-v31.sh"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/bin"
cat >"$WORK/bin/az" <<'AZ'
#!/usr/bin/env bash
# The stand-in: `blob exists` answers true for a blob named in $FAKE_EXISTING
# (space-separated); an upload records its blob name, and whether it carried
# --overwrite false. Any other call fails the run.
args=("$@"); name=""; overwrite="none"
for ((i = 0; i < ${#args[@]}; i++)); do
	case "${args[i]}" in
		--name) name="${args[i + 1]}" ;;
		--overwrite)
			if [[ "${args[i + 1]:-}" == "false" || "${args[i + 1]:-}" == "true" ]]; then
				overwrite="${args[i + 1]}"
			else
				overwrite="true"
			fi ;;
	esac
done
[[ " $* " == *" --auth-mode login "* ]] || { echo "az call without --auth-mode login: $*" >&2; exit 9; }
case "$1 $2 $3" in
	"storage blob exists")
		if [[ " ${FAKE_EXISTING:-} " == *" $name "* ]]; then echo true; else echo false; fi ;;
	"storage blob upload") echo "upload $name overwrite=$overwrite" >>"$FAKE_LOG" ;;
	*) echo "unexpected az call: $*" >&2; exit 9 ;;
esac
AZ
chmod +x "$WORK/bin/az"

failures=0
fail() { echo "FAIL: $1"; failures=$((failures + 1)); }
pass() { echo "ok   $1"; }

# An out folder as the engine's check script writes it, in $1/out, beside a
# LICENSE in $1. $2 is the name, $3 the version.
fixture() {
	mkdir -p "$1/out/nodes" "$1/out/tests"
	echo "licence" >"$1/LICENSE"
	printf '{"name": "%s", "version": "%s", "specVersion": 31, "inputs": {}}\n' "$2" "$3" >"$1/out/manifest.json"
	echo "# node" >"$1/out/nodes/draft.md"
	echo "{}" >"$1/out/tests/smoke.json"
	echo "{}" >"$1/out/resolve.json"
	echo "{}" >"$1/out/lock.json"
	echo "{}" >"$1/out/publish-report.json"
	echo "flowchart TD" >"$1/out/dag.mmd"
	echo '{"lockHash":"sha256:00","resolveHash":"sha256:11","specVersion":31}' >"$1/out/publish.json"
}

# Runs the script in $1 against $1/out and leaves the log in $1/log; returns its exit code.
run() {
	: >"$1/log"
	(cd "$1" && PATH="$WORK/bin:$PATH" FAKE_LOG="$1/log" FAKE_EXISTING="${FAKE_EXISTING:-}" \
		bash "$SCRIPT" testaccount "$1/out" >/dev/null 2>"$1/err")
}

# Expects a refusal in $1 that uploaded nothing, and whose stderr matches $3.
refused() {
	local dir="$1" label="$2" pattern="$3"
	if run "$dir"; then
		fail "$label: the script succeeded"
	elif [[ -s "$dir/log" ]]; then
		fail "$label: refused after uploading: $(tr '\n' ' ' <"$dir/log")"
	elif ! grep -q "$pattern" "$dir/err"; then
		fail "$label: refused, but not with '$pattern': $(cat "$dir/err")"
	else
		pass "$label: refused, and nothing uploaded"
	fi
}

# 1. A good out folder: every file, then the licence, then the stamp, then the pointer.
A="$WORK/good"
fixture "$A" "test/smoke" "v2026.12.4"
if run "$A"; then
	P="upload test/smoke/v2026.12.4"
	for f in manifest.json nodes/draft.md tests/smoke.json resolve.json lock.json publish-report.json dag.mmd LICENSE publish.json; do
		grep -qx "$P/$f overwrite=false" "$A/log" || fail "good: $f was not uploaded once with --overwrite false"
	done
	[[ "$(wc -l <"$A/log")" -eq 10 ]] && pass "good: ten uploads (eight files, the licence, the pointer)" \
		|| fail "good: expected 10 uploads, got $(wc -l <"$A/log"): $(tr '\n' ' ' <"$A/log")"
	[[ "$(sed -n 8p "$A/log")" == "$P/LICENSE overwrite=false" ]] && pass "good: the licence follows the files" \
		|| fail "good: the licence is not eighth"
	[[ "$(tail -n 2 "$A/log" | head -n 1)" == "$P/publish.json overwrite=false" ]] \
		&& pass "good: the stamp is uploaded after every other file" || fail "good: publish.json is not second to last"
	[[ "$(tail -n 1 "$A/log")" == "upload test/smoke/latest.json overwrite=true" ]] && pass "good: latest.json moves last" \
		|| fail "good: latest.json is not last, or not overwritten"
	[[ "$(grep -vc 'overwrite=false$' "$A/log")" -eq 1 ]] \
		&& pass "good: only the pointer is sent without --overwrite false" \
		|| fail "good: an upload other than the pointer lacks --overwrite false"
else
	fail "good: the script failed: $(cat "$A/err")"
fi

# 2. An account package is the app's to publish, never this script's.
B="$WORK/acct"
fixture "$B" "acct-0123456789ab/breast" "v2026.12.4"
refused "$B" "acct name" "account package"

# 3. A version that is not vYYYY.MM.N.
C="$WORK/badversion"
fixture "$C" "test/smoke" "v2026.13.1"
refused "$C" "bad version" "is not vYYYY.MM.N"

# 4. An out folder with no stamp: the engine script did not finish.
D="$WORK/nostamp"
fixture "$D" "test/smoke" "v2026.12.4"
rm "$D/out/publish.json"
refused "$D" "no stamp" "publish.json"

# 5. A stamp that is not a 31 stamp.
E="$WORK/stamp30"
fixture "$E" "test/smoke" "v2026.12.4"
echo '{"specVersion":30}' >"$E/out/publish.json"
refused "$E" "not a 31 stamp" "specVersion 31"

# 6. Already published as 31 (a stamp in the registry).
F="$WORK/published31"
fixture "$F" "test/smoke" "v2026.12.4"
FAKE_EXISTING="test/smoke/v2026.12.4/publish.json" refused "$F" "published (stamp)" "already published"

# 7. Already published as 5–30 (a manifest in the registry, no stamp).
G="$WORK/published30"
fixture "$G" "test/smoke" "v2026.12.4"
FAKE_EXISTING="test/smoke/v2026.12.4/manifest.json" refused "$G" "published (manifest)" "already published"

# 8. An out folder with no manifest.json.
H="$WORK/nomanifest"
fixture "$H" "test/smoke" "v2026.12.4"
rm "$H/out/manifest.json"
refused "$H" "no manifest" "manifest.json"

if ((failures)); then echo "$failures failure(s)"; exit 1; fi
echo "all passed"
