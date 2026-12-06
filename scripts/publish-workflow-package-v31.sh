#!/usr/bin/env bash
# Publish a specVersion 31 workflow package to the PUBLIC registry (Azure Blob
# Storage) from the folder the engine's check script wrote, and move its latest
# pointer. Published versions are immutable: nothing of a version is ever
# overwritten, and a version already published (as 31 or as 5–30) is refused.
#
# Usage:
#   ./scripts/publish-workflow-package-v31.sh <storage-account> <out-folder>
#
# <out-folder> is what `scripts/check-workflow-package-v31.cs -- <package> --write
# <out-folder> --version <tag>` in the engine wrote: the normalised source,
# resolve.json, lock.json, publish-report.json, dag.mmd, and publish.json (the
# stamp). The name and version are read from <out-folder>/manifest.json.
# Example:
#   ./scripts/publish-workflow-package-v31.sh consultpubcaeast "$RUNNER_TEMP/out"
#
# THE ORDER. The engine reads a 31 version's publish.json first, and a folder
# without one does not exist for any reader. So every other file goes first,
# then the licence, then the stamp, and only then the pointer: a publish that
# stops part-way leaves a folder nobody loads, never a stamp beside a missing
# file (registry-operations.md in the engine, "A 31 version's folder").
set -euo pipefail

CONTAINER="workflow-packages"

if [[ $# -ne 2 ]]; then
	grep '^#' "$0" | sed 's/^# \{0,1\}//' | sed -n '2,15p'
	exit 1
fi

ACCOUNT="$1"
OUT="${2%/}"

MANIFEST="$OUT/manifest.json"
STAMP="$OUT/publish.json"
[[ -f "$MANIFEST" ]] || { echo "error: $OUT must contain manifest.json" >&2; exit 1; }
[[ -f "$STAMP" ]] || {
	echo "error: $OUT holds no publish.json — the engine's check script did not finish writing it; nothing uploaded" >&2
	exit 1
}

NAME=$(python3 -c "import json,sys;print(json.load(open(sys.argv[1]))['name'])" "$MANIFEST")
VERSION=$(python3 -c "import json,sys;print(json.load(open(sys.argv[1]))['version'])" "$MANIFEST")
STAMP_SPEC=$(python3 -c "import json,sys;print(json.load(open(sys.argv[1])).get('specVersion'))" "$STAMP" 2>/dev/null || echo "unreadable")

if [[ "$STAMP_SPEC" != "31" ]]; then
	echo "error: $STAMP is not a specVersion 31 stamp (specVersion $STAMP_SPEC); nothing uploaded" >&2
	exit 1
fi

if [[ "$NAME" == acct-* ]]; then
	echo "error: '$NAME' is an account package; acct-* packages are published only by the app's registry writer (private registry)" >&2
	exit 1
fi

if ! [[ "$VERSION" =~ ^v[0-9]{4}\.(0[1-9]|1[0-2])\.[1-9][0-9]*$ ]]; then
	echo "error: version '$VERSION' is not vYYYY.MM.N (zero-padded month, counter >= 1)" >&2
	exit 1
fi

# login (Entra RBAC, needs Storage Blob Data Contributor) or key (queries account keys)
AUTH=(--account-name "$ACCOUNT" --auth-mode "${AZ_STORAGE_AUTH_MODE:-login}")

# A 31 version is published when it has a stamp; a 5–30 version when it has a
# manifest. Either way the version number is taken.
for BLOB in publish.json manifest.json; do
	if az storage blob exists "${AUTH[@]}" --container-name "$CONTAINER" \
		--name "$NAME/$VERSION/$BLOB" --query exists -o tsv | grep -q true; then
		echo "error: $NAME@$VERSION is already published ($BLOB exists); versions are immutable — bump the version" >&2
		exit 1
	fi
done

upload() {
	az storage blob upload "${AUTH[@]}" --container-name "$CONTAINER" \
		--file "$1" --name "$2" --overwrite false --output none
}

echo "Publishing $NAME@$VERSION (specVersion 31) ..."
# Every file but the stamp, paths kept, in a stable order.
while IFS= read -r -d '' f; do
	rel="${f#"$OUT"/}"
	[[ "$rel" == "publish.json" ]] && continue
	upload "$f" "$NAME/$VERSION/$rel"
done < <(find "$OUT" -type f -print0 | sort -z)

# The licence travels with the artifact, as at 5–30 (registry-layout.md § 2; #399).
echo "Uploading $NAME/$VERSION/LICENSE"
upload LICENSE "$NAME/$VERSION/LICENSE"

# The stamp last of the version's files: from here on the version exists.
echo "Uploading $NAME/$VERSION/publish.json"
upload "$STAMP" "$NAME/$VERSION/publish.json"

# The pointer is the one blob that is overwritten.
echo "Updating $NAME/latest.json -> $VERSION"
POINTER=$(mktemp)
printf '{"version": "%s"}\n' "$VERSION" > "$POINTER"
az storage blob upload "${AUTH[@]}" --container-name "$CONTAINER" \
	--file "$POINTER" --name "$NAME/latest.json" --overwrite --output none
rm -f "$POINTER"

echo "Published $NAME@$VERSION and updated latest pointer."
