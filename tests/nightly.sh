#!/usr/bin/env bash
# Replay the Nightly step with a local origin and a simulated GitHub outage.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sed '1,/^        run: |$/d; s/^          //' .github/workflows/nightly.yml > "$tmp/nightly"
cd "$tmp"
export PATH="$tmp:$PATH" GIT_ALLOW_PROTOCOL=file
git init -qb main
git config user.name test
git config user.email test@example.org
git init -q --bare origin.git
git remote add origin "$tmp/origin.git"
mkdir -p packages/demo-nightly-bin scripts
echo pkgver=1 > packages/demo-nightly-bin/PKGBUILD
cat > scripts/bump-demo-nightly-bin <<'SH'
#!/bin/sh
echo pkgver=2 > packages/demo-nightly-bin/PKGBUILD
SH
cat > gh <<'SH'
#!/usr/bin/env bash
case "$*" in
  'pr list --state all '*) cat response ;;
  'pr list --state open '*) ;;
  'pr create '*) echo create >> calls; exit 1 ;;
  'pr merge '*) echo "$*" >> calls ;;
  *) exit 2 ;;
esac
SH
chmod +x gh scripts/bump-demo-nightly-bin
git add packages scripts
git commit -qm base
echo '{}' > response
if bash -e nightly; then exit 1; fi
sha=$(git rev-parse origin/update/demo-nightly-bin-2)
git switch -q main
if bash -e nightly; then exit 1; fi
[[ $(grep -cx create calls) == 2 ]]
echo '{"state":"OPEN","url":"example","autoMergeRequest":null}' > response
bash -e nightly
grep -qx "pr merge example --match-head-commit $sha --auto --squash" calls
echo '{"state":"OPEN","url":"example","autoMergeRequest":{}}' > response
bash -e nightly
echo '{"state":"CLOSED"}' > response
bash -e nightly
[[ $(wc -l < calls) == 3 ]]
