#!/usr/bin/env bash
# Ingest a release from an app repo: download RPMs, GPG-sign them, rebuild the
# repository metadata, sign it, and refresh the web index.
#
# Required environment:
#   CHANNEL           dev | stable
#   APP_REPO          owner/name of the app repo
#   TAG               release tag to ingest
#   GPG_SIGNING_KEY   armored private signing key (ASCII)
set -euo pipefail

CHANNEL="${CHANNEL:?}"
APP_REPO="${APP_REPO:?}"
TAG="${TAG:?}"
GPG_SIGNING_KEY="${GPG_SIGNING_KEY:?}"

ARCH="aarch64"
DEST="${CHANNEL}/${ARCH}"

mkdir -p "$DEST"

# --- 1. Locate .rpm assets on the app's GitHub Release (authenticated API) ---
# Use `gh api` (GITHUB_TOKEN) so the request is authenticated; anonymous API
# calls from shared Actions IPs hit the 60/hr rate limit and return 403.
gh api "repos/${APP_REPO}/releases/tags/${TAG}" > /tmp/release.json

mapfile -t names < <(jq -r '.assets[] | select(.name | endswith(".rpm")) | .name' /tmp/release.json)
mapfile -t urls  < <(jq -r '.assets[] | select(.name | endswith(".rpm")) | .browser_download_url' /tmp/release.json)

if [ "${#names[@]}" -eq 0 ]; then
  echo "::error::No .rpm assets found on ${APP_REPO}@${TAG}"
  exit 1
fi

# --- 2. Download, replacing any previous build of the same package ---
# A package may ship as `noarch` or `aarch64` (and switch across releases), so
# prune every arch when a new build of the same name arrives.
for i in "${!names[@]}"; do
  name="${names[$i]}"
  # myapp-1.2.3-1.aarch64.rpm / myapp-1.2.3-1.noarch.rpm -> "myapp"
  pkg="$(printf '%s' "$name" | sed -E 's/-[0-9][^-]*-[^-]*\.[^.]+\.rpm$//')"
  rm -f "$DEST/${pkg}-"[0-9]*.*.rpm
  curl -fsSL -o "$DEST/$name" "${urls[$i]}"
  echo "Downloaded $name"
done

# --- 3. Import the signing key into an isolated keyring ---
GNUPGHOME="$(mktemp -d)"; chmod 700 "$GNUPGHOME"; export GNUPGHOME
printf '%s' "$GPG_SIGNING_KEY" | gpg --batch --import
KEY_ID="$(gpg --batch --with-colons --list-keys | awk -F: '$1=="pub"{print $5; exit}')"
[ -n "$KEY_ID" ] || { echo "::error::could not determine signing key ID"; exit 1; }

# --- 4. Sign each RPM (gpg resolves the signing subkey automatically) ---
# gpg wrapper: inject --batch --pinentry-mode loopback so signing is
# non-interactive, while rpm keeps its default signing command (with the
# correct placeholder macros for this rpm version).
cat > /tmp/gpg-wrap <<'EOF'
#!/bin/bash
exec /usr/bin/gpg --batch --pinentry-mode loopback "$@"
EOF
chmod +x /tmp/gpg-wrap

cat > "$HOME/.rpmmacros" <<EOF
%_gpg_name $KEY_ID
%_gpg_path $GNUPGHOME
%__gpg /tmp/gpg-wrap
EOF
for r in "$DEST"/*.rpm; do
  rpm --delsign "$r" 2>/dev/null || true
  rpm --addsign "$r"
done

# --- 5. Rebuild repository metadata and sign it ---
# Force gzip: createrepo_c >= 1.0 defaults to zstd, which older Sailfish
# libzypp may not read. gzip is universally supported.
rm -rf "$DEST/repodata"
createrepo_c --general-compress-type gz "$DEST"
gpg --batch --yes --armor --detach-sign -o "$DEST/repodata/repomd.xml.asc" "$DEST/repodata/repomd.xml"
gpg --batch --armor --export "$KEY_ID" > "$DEST/repodata/repomd.xml.key"

# --- 6. Refresh the web index for this directory ---
bash scripts/gen-index.sh "$DEST" "sailfishosapps / ${CHANNEL} / ${ARCH}"

echo "Ingested $(find "$DEST" -maxdepth 1 -name '*.rpm' | wc -l | tr -d ' ') RPM(s) into $DEST"
