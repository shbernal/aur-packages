#!/usr/bin/env bash
set -euo pipefail

check="$PWD/scripts/check-conventions"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
git init -q
mkdir -p packages/a .github
touch packages/a/PKGBUILD .github/nvchecker-cmd

reject() {
  local error=$1 output
  shift
  if output=$("$check" "$@" 2>&1) || [[ $output != *"$error"* ]]; then
    echo "Expected '$error', got '$output'" >&2
    exit 1
  fi
}

config=packages/a/.nvchecker.toml
echo '[a' > "$config"
reject '.nvchecker.toml'
printf '%s\n' '[a]' 'source = "cmd"' 'cmd = "exit 1"' > "$config"
reject 'nvchecker-cmd'
echo a > .github/nvchecker-cmd
"$check"
touch packages/a/.SRCINFO
git add packages/a/.SRCINFO
reject 'Publish generates .SRCINFO'

cat > old <<'EOF'
pkgver = 1.0
pkgrel = 2
source = git+https://example.org/a#tag=v1
sha256sums = SKIP
EOF
reject 'increment pkgrel' a old old
sed 's/pkgrel = 2/pkgrel = 3/' old > current
"$check" a current old
sed 's/1\.0/2.0/' old > current
reject 'reset pkgrel' a current old
sed -i 's/pkgrel = 2/pkgrel = 1/' current
"$check" a current old
sed 's/#tag=v1//' old > current
reject 'pin' a current
sed 's/git+//' old > current
reject 'real checksum' a current
reject 'provides' a-bin old

cat > nightly <<'EOF'
pkgver = 1.0
provides = a=1.0
conflicts = a
source_aarch64 = a-1.0.txz::https://example.org/latest
source_aarch64 = a-1.0.txz.sig::https://example.org/latest.sig
sha256sums_aarch64 = SKIP
sha256sums_aarch64 = SKIP
EOF
"$check" a-nightly-bin nightly
sed 's/a-1\.0/a/g' nightly > current
reject 'include pkgver' a-nightly-bin current
sed 's/a-1\.0.txz.sig/other.sig/' nightly > current
reject 'missing signature' a-nightly-bin current
