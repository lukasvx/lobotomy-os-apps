#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 5 ]; then
    echo "Usage: $0 <developer> <name> <version> <kind> <binary_path>" >&2
    exit 1
fi

DEVELOPER="$1"
NAME="$2"
RAW_VERSION="$3"
KIND="$4"
BINARY_PATH="$5"

VERSION="${RAW_VERSION#v}"
TAG="v${VERSION}"
IDENTIFIER="${DEVELOPER}.${NAME}"

if [[ ! "$DEVELOPER" =~ ^[A-Za-z0-9_][A-Za-z0-9_-]*$ ]] || [[ ! "$NAME" =~ ^[A-Za-z0-9_][A-Za-z0-9_-]*$ ]]; then
    echo "Error: developer and name must be ASCII alphanumeric with '-' or '_', not starting with '-'." >&2
    exit 1
fi

if [ "$KIND" != "gui" ] && [ "$KIND" != "cli" ]; then
    echo "Error: kind must be 'gui' or 'cli' (got '$KIND')." >&2
    exit 1
fi

if [ ! -f "$BINARY_PATH" ]; then
    echo "Error: binary '$BINARY_PATH' not found." >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

REPO_SLUG="$(gh repo view --json nameWithOwner -q .nameWithOwner)"
SHA256="$(sha256sum "$BINARY_PATH" | awk '{print $1}')"
URL="https://github.com/${REPO_SLUG}/releases/download/${TAG}/${NAME}"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
ASSET_FILE="${TMP_DIR}/${NAME}"
cp "$BINARY_PATH" "$ASSET_FILE"
chmod 0755 "$ASSET_FILE"

if gh release view "$TAG" >/dev/null 2>&1; then
    gh release upload "$TAG" "$ASSET_FILE" --clobber
else
    gh release create "$TAG" "$ASSET_FILE" --title "$TAG" --notes "Release ${TAG}"
fi

INDEX_FILE="${SCRIPT_DIR}/index.tsv"
TMP_INDEX="${TMP_DIR}/index.tsv"
HEADER="identifier	name	developer	version	kind	sha256	url"
NEW_ROW="${IDENTIFIER}	${NAME}	${DEVELOPER}	${VERSION}	${KIND}	${SHA256}	${URL}"

{
    printf '%s\n' "$HEADER"
    {
        if [ -f "$INDEX_FILE" ]; then
            tail -n +2 "$INDEX_FILE" | awk -F '\t' -v id="$IDENTIFIER" 'NF > 0 && $1 != id'
        fi
        printf '%s\n' "$NEW_ROW"
    } | LC_ALL=C sort -t $'\t' -k1,1
} > "$TMP_INDEX"

mv "$TMP_INDEX" "$INDEX_FILE"

git add index.tsv
git commit -m "Publish ${IDENTIFIER} ${VERSION}"
git push origin main

echo "Published ${IDENTIFIER} (${VERSION}, ${KIND}): ${URL}"
