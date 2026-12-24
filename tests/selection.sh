#!/usr/bin/env bash
set -euo pipefail
root=$PWD
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
git init -qb main
git config user.name CI
git config user.email ci@example.org
mkdir scripts
cp "$root"/scripts/{changed,ci}-packages scripts/
mkdir -p packages/{example,other-git,wlpipes}
touch packages/{example,other-git,wlpipes}/PKGBUILD
git add .
git commit -qm base
git switch -qc topic
echo change > packages/example/PKGBUILD
git commit -qam topic
git switch -q main
echo change > packages/other-git/PKGBUILD
git commit -qam other
git merge -q --no-edit topic
[[ $(scripts/ci-packages HEAD^1) == '["example"]' ]]
[[ $(scripts/ci-packages '' vcs) == '["other-git"]' ]]
[[ $(scripts/ci-packages 0000) == '["example","other-git","wlpipes"]' ]]
if scripts/ci-packages missing-revision >/dev/null 2>&1; then exit 1; fi
git rm -qr packages/example
git commit -qm deletion
[[ $(scripts/ci-packages HEAD^) == '[]' ]]
mkdir .github
printf '%s\n' '# Verify offline' wlpipes > .github/offline-builds
touch scripts/check-package
git add .
git commit -qm tooling
[[ $(scripts/ci-packages HEAD^) == '["wlpipes"]' ]]
touch packages/wlpipes/.nvchecker.toml
echo change >> packages/other-git/PKGBUILD
git add .
git commit -qm mixed
[[ $(scripts/changed-packages HEAD^ HEAD publish) == other-git ]]
[[ $(scripts/ci-packages HEAD^) == '["other-git","wlpipes"]' ]]
